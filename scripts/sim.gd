class_name Sim extends RefCounted
## The rules of the game: movement, shooting, damage, winning and losing.
## Nothing here draws or plays sound. view.gd draws this, and main.gd listens to the signals below.

signal sound(sound_name: String)
signal hinted(hint: Dictionary)
signal player_hurt
signal lost(blame: String)
signal won

const W := 360.0        ## the play area is always 360 units wide; its height depends on the phone
const HEALTH := 3       ## the most hits a plane can ever take
const MAX_GUN := 4
const BALLOON_RANGE := 165.0   ## how close you must be to burn a guarded balloon, and how far its guns reach
const BOMBER_HP := 11
const SHIP_HP := 3
const DROP_AHEAD := 70.0       ## supplies land this far in front of the plane
const FRIENDLY_LIMIT := 3       ## bursts into your own side that end the mission
const TORPEDO_SPEED := 150.0
const DROP_REACH := 46.0       ## how near a group a parcel must land to count

const GUARD_RANGE := 125.0     ## how close attackers must get to a roaming formation before they shoot
const BOMB_AHEAD := 120.0      ## a bomb lands this far in front of the plane
const TAP := 0.25              ## a press shorter than this fires rockets, a longer one aims a bomb
const ROCKET_WAIT := 0.9
const BOMB_WAIT := 2.2

## The difficulty levels. Easy is the game as it was first balanced.
##   pace   how often enemies shoot      tough     how many hits enemies take
##   drops  chance that a beaten enemy leaves a crate or repair
##   repair passing a checkpoint repairs the plane
const LEVELS: Array[Dictionary] = [
	{"name": "Easy", "pace": 1.0, "tough": 1.0, "drops": 1.0, "repair": true},
	{"name": "Medium", "pace": 1.15, "tough": 1.15, "drops": 0.5, "repair": false},
	{"name": "Hard", "pace": 1.3, "tough": 1.3, "drops": 0.25, "repair": false},
]

## Feel settings. The sliders on the pause screen change these while you play.
const DEFAULTS := {"handling": 1.25, "fire": 9.0, "shots": 1.0, "tough": 1.0}


class Player:
	var x := W / 2
	var y := 0.0
	var last_x := NAN
	var bank := 0.0
	var hp := HEALTH
	var gun := 1
	var safe := 1.5     ## seconds left during which nothing can hurt the plane
	var cool := 0.0
	var muzzle := 0.0
	var low := 0.0      ## 0 at normal height, 1 at treetop height
	var rear_cool := 0.0
	var ammo := 0
	var steady := 0.0   ## how well a torpedo run is lined up, 0 to 1
	var steady_x := 0.0
	var aim := 0.0      ## where the turrets point: 0 is ahead, clockwise
	var hold := 0.0     ## how long the extra button has been held
	var rocket_wait := 0.0
	var bomb_wait := 0.0
	var rearm := 0.0    ## progress of a landing, 0 to 1

class Foe:
	var type := ""
	var move := ""
	var i := 0
	var hp := 1
	var max_hp := 1
	var r := 0.0
	var ground := false
	var age := 0.0
	var x := 0.0
	var y := -34.0
	var x0 := 0.0
	var ang := PI
	var cool := 0.0
	var flash := 0.0
	var wait := 0.0     ## a diving scout's pause before it drops
	var look := 0.0
	var dx := 0.0
	var dy := 0.0
	var volleys := 0
	var squad: Squad
	var guarded := false   ## a balloon ringed by ground guns
	var heat := 0.0        ## how angry those guns are, 0 to 1
	var near := false      ## the player is inside a guarded balloon's ring
	var at_bombers := false
	var paired := false
	var gone := false

class Shot:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var by := ""
	var at_bombers := false
	var gone := false

class Shell:
	var x := 0.0
	var y := 0.0
	var by := "flak"
	var on_ground := false   ## a falling bomb, which moves with the ground
	var left := 1.25
	var full := 1.25
	var r := 42.0
	var gone := false

class Drop:
	var x := 0.0
	var y := 0.0
	var age := 0.0
	var kind := ""
	var gone := false

class Squad:
	var x := 0.0
	var y := 0.0
	var free := false
	var age := 0.0
	var foe: Foe
	var wreck := false
	var gone := false

## A cut-off group of soldiers waiting for supplies
class Pocket:
	var x := 0.0
	var y := -50.0
	var seen := false
	var shown := 0.0
	var age := 0.0
	var fed := false
	var gone := false

class Parcel:
	var x := 0.0
	var y := 0.0
	var fall := 1.0     ## seconds until it lands
	var landed := false
	var gone := false

class Wingman:
	var x := W / 2 + 46.0
	var y := 0.0
	var bank := 0.0
	var side := 1.0
	var cool := 0.0
	var target: Foe

## A friendly ship that dive bombers go after
class Ship:
	var x := 0.0
	var y := -110.0
	var hp := SHIP_HP
	var flash := 0.0
	var gone := false

## A grass strip where the plane can rearm
class Strip:
	var x := 0.0
	var y := -170.0
	var used := false

class Carrier:
	var x := 0.0
	var y := -140.0
	var x0 := 0.0
	var age := 0.0
	var cool := 2.5
	var turning := 0.0   ## seconds since a good run made it turn away
	var way := 1.0
	var gone := false

class Torpedo:
	var x := 0.0
	var y := 0.0
	var gone := false

## Something with no rules of its own that is only there to be seen or aimed at:
## "river" under a bridge, "friend" for a friendly plane passing by, or "range" for bombing practice
class Extra:
	var kind := ""
	var pic := ""
	var x := 0.0
	var y := 0.0
	var age := 0.0
	var leave := 0.0    ## when a friend turns away
	var way := 0.0      ## which way it turns: -1 left, 1 right, 0 straight on ahead
	var size := 1.0
	var foe: Foe        ## the bridge over a river
	var wind := 0.0     ## sideways drift of a practice bomb, in units per second
	var fall := 0.0     ## seconds a practice bomb takes to land
	var fed := false    ## a practice bomb landed on target
	var gone := false

## A rocket, or a bomb on its way down
class Load:
	var kind := ""
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var left := 0.0
	var full := 1.0
	var mark: Extra     ## the range a practice bomb was meant for
	var gone := false

class Bomber:
	var x := 0.0
	var y := 0.0
	var x0 := 0.0
	var back := 0.0     ## distance up from the bottom of the screen
	var hp := BOMBER_HP
	var cool := 0.0
	var flash := 0.0
	var gone := false

class Fx:
	var kind := ""
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var r := 6.0
	var age := 0.0
	var life := 0.5
	var text := ""
	var big := false


var mission: Mission
var tune := DEFAULTS.duplicate()
var level := LEVELS[0]  ## the difficulty being flown
var height := 640.0
var calm := false       ## true when the phone asks for less motion: no shaking or freezing
var steer := Vector2.ZERO
var action := false     ## the extra button is being held
var tries := 0          ## how many times in a row the player was shot down
var hurt_by := {}

var p: Player
var time := 0.0
var scroll := 0.0
var score := 0
var freed := 0
var hits := 0
var checkpoint := 0
var saved := {}
var foes: Array[Foe] = []
var shots: Array[Shot] = []
var fire: Array[Shot] = []
var shells: Array[Shell] = []
var drops: Array[Drop] = []
var squads: Array[Squad] = []
var fx: Array[Fx] = []
var pockets: Array[Pocket] = []
var parcels: Array[Parcel] = []
var bombers: Array[Bomber] = []
var ships: Array[Ship] = []
var strips: Array[Strip] = []
var torpedoes: Array[Torpedo] = []
var extras: Array[Extra] = []
var loads: Array[Load] = []
var targets := 0        ## bridges and strongpoints destroyed
var on_target := 0      ## practice bombs that landed on target
var practice: Extra     ## the practice range coming up
var still := false      ## the quiet part of a mission: nothing to do but fly
var stick := Vector2.ZERO   ## how the aiming stick is pushed
var center := Vector2.ZERO  ## the middle of a roaming formation
var carrier: Carrier
var wingman: Wingman
var ships_safe := 0     ## ships that got through
var runs := 0           ## good torpedo runs
var friendly := 0       ## bursts that hit your own side
var friendly_wait := 0.0
var strip_wait := 0.0
var failed := ""        ## why the mission failed, if it wasn't the plane being shot down
var balloons := 0       ## guarded balloons burned
var supplied := 0       ## groups that got their supplies
var wasted := 0         ## parcels that reached nobody
var passes := 0         ## extra passes needed at balloons
var ground_speed := 0.0
var elapsed := 0.0      ## like time, but it keeps running while a gate holds the mission
var detour := 0.0       ## extra ground covered while a gate held the mission
var gate := {}          ## the wave that must be dealt with before the mission goes on
var gate_target: RefCounted
var gate_wait := 0.0
var queue: Array[Dictionary] = []
var owed := {}          ## fractions of a hit point still to be handed out, by type of enemy
var next_wave := 0
var next_hint := 0
var shake := 0.0
var freeze := 0.0
var won_for := 0.0      ## seconds since the ace went down, 0 while the fight is on
var dead_for := 0.0     ## seconds since the player was shot down, 0 while flying


func _init(m: Mission) -> void:
	mission = m
	reset()


## Start from the beginning, forgetting earlier attempts.
func start_over() -> void:
	tries = 0
	hurt_by = {}
	reset()


## Try again from the last checkpoint. Hits still count toward the medal.
func retry() -> void:
	var keep := saved.duplicate()
	keep.hits = hits
	hurt_by = {}
	reset(checkpoint, keep)


func reset(cp := 0, keep := {}) -> void:
	checkpoint = cp
	time = mission.checkpoints[cp]
	elapsed = time
	detour = keep.get("detour", 0.0)
	scroll = time * mission.scroll + detour
	balloons = keep.get("balloons", 0)
	supplied = keep.get("supplied", 0)
	wasted = keep.get("wasted", 0)
	passes = keep.get("passes", 0)
	ships_safe = keep.get("ships_safe", 0)
	runs = keep.get("runs", 0)
	targets = keep.get("targets", 0)
	on_target = keep.get("on_target", 0)
	practice = null
	still = false
	stick = Vector2.ZERO
	center = Vector2(W / 2, height * 0.5)
	friendly = keep.get("friendly", 0)
	failed = ""
	carrier = null
	strip_wait = 0.0
	score = keep.get("score", 0)
	freed = keep.get("freed", 0)
	hits = keep.get("hits", 0)
	p = Player.new()
	p.y = height * mission.start_y
	p.gun = keep.get("gun", 1)
	p.ammo = mission.ammo
	for list: Array in [foes, shots, fire, shells, drops, squads, fx, queue, pockets, parcels, bombers, ships, strips, torpedoes, extras, loads]:
		list.clear()
	shake = 0.0
	freeze = 0.0
	won_for = 0.0
	dead_for = 0.0
	action = false
	gate = {}
	gate_target = null
	owed = {}
	wingman = null
	if mission.wingman:
		wingman = Wingman.new()
		wingman.y = p.y + 26.0
	var fleet: Array = keep.get("bombers", mission.formation.map(func(_at: Vector2) -> int: return 1) if mission.bombers else [])
	for i in fleet.size():
		var b := Bomber.new()
		b.x0 = 180.0 + mission.formation[i].x
		b.back = mission.formation[i].y
		b.x = b.x0
		b.y = height - b.back
		b.gone = fleet[i] == 0
		bombers.append(b)
	next_wave = mission.waves.filter(func(w: Dictionary) -> bool: return w.t < time).size()
	next_hint = mission.hints.filter(func(h: Dictionary) -> bool: return h.t < time).size()
	_save()


func _save() -> void:
	saved = {"score": score, "freed": freed, "hits": hits, "gun": p.gun, "detour": detour, "balloons": balloons,
		"supplied": supplied, "wasted": wasted, "passes": passes, "ships_safe": ships_safe,
		"runs": runs, "friendly": friendly, "targets": targets, "on_target": on_target, "bombers": bombers.map(func(b: Bomber) -> int: return 0 if b.gone else 1)}


## Move the plane by a finger's movement on the screen.
func drag(by: Vector2) -> void:
	if dead_for > 0.0:
		return
	var k: float = tune.handling * mission.handling
	_place(p.x + by.x * k, p.y + by.y * k)


func _place(x: float, y: float) -> void:
	p.x = clampf(x, 18.0, W - 18.0)
	p.y = clampf(y, 70.0, height - 34.0)


## The extra button was pressed or let go. What it does depends on the plane.
func press(down: bool) -> void:
	if dead_for > 0.0 or won_for > 0.0 or still:
		action = false
		return
	if down and not action:
		p.hold = 0.0
	if mission.ordnance and action and not down:
		if p.hold < TAP:
			_fire_rockets()
		else:
			_drop_bomb()
	if mission.bombsight and down and not action:
		_drop_practice()
	if mission.torpedoes and action and not down:
		if p.steady >= 1.0 and carrier and carrier.turning == 0.0:
			_launch()
		else:
			_say(p.x, p.y - 40.0, "Hold until the lines meet" if carrier else "Wait for a carrier", -10, 1.0, true)
	if mission.supplies:
		if action and not down:
			if p.low > 0.6:
				_drop_parcel()
			else:
				_say(p.x, p.y - 40.0, "Hold longer to fly low", -10, 1.0, true)
	action = down and mission.action != ""


## Point the turrets. The stick works in any direction, and the guns keep firing that way when it is let go.
func aim(way: Vector2) -> void:
	stick = way
	if way != Vector2.ZERO:
		p.aim = way.angle() + PI / 2.0


## Send the wingman after the enemy at this spot. Returns false if there is none.
func order(x: float, y: float) -> bool:
	if wingman == null or dead_for > 0.0 or won_for > 0.0:
		return false
	var best: Foe = null
	var reach := 46.0
	for f in foes:
		var d := Vector2(f.x - x, f.y - y).length()
		if not f.gone and f.y > -10.0 and d < reach + f.r * 0.5:
			reach = d - f.r * 0.5
			best = f
	if best == null:
		return false
	wingman.target = best
	sound.emit("order")
	return true


## How far along the mission's own goal is: [done, total]
func progress() -> Array[int]:
	match mission.goal:
		"balloons":
			return [balloons, mission.count("balloon")]
		"supplies":
			return [supplied, mission.count("pocket")]
		"ships":
			return [ships_safe, mission.count("ship")]
		"runs":
			return [runs, mission.count("carrier")]
		"bombers":
			return [bombers.filter(func(b: Bomber) -> bool: return not b.gone).size(), mission.formation.size()]
		"targets":
			return [targets, mission.count("bunker") + mission.count("bridge")]
		"drops":
			return [on_target, mission.count("range")]
	return [freed, mission.count("nest")]


# ---- One tick of the game (1/60 second)

func step(dt: float) -> void:
	if freeze > 0.0:
		freeze -= dt
		return
	elapsed += dt
	ground_speed = mission.scroll * (1.0 - (0.65 if p.rearm > 0.0 else 0.45) * p.low)
	scroll += ground_speed * dt
	if gate.is_empty():
		time += dt
	detour = scroll - time * mission.scroll
	shake *= 0.88
	p.safe -= dt
	_checkpoints()
	while next_wave < mission.waves.size() and mission.waves[next_wave].t <= time:
		var w := mission.waves[next_wave]
		next_wave += 1
		if w.type == "end":
			won_for = 0.01
			fire.clear()
			continue
		if w.type == "still":
			still = true
			action = false
			continue
		for i: int in w.get("n", 1):
			queue.append({"at": elapsed + w.get("gap", 0.0) * i, "i": i, "wave": w})
	var due := queue.filter(func(q: Dictionary) -> bool: return q.at <= elapsed)
	queue = queue.filter(func(q: Dictionary) -> bool: return q.at > elapsed)
	for q: Dictionary in due:
		_make(q.wave, q.i)
	if next_hint < mission.hints.size() and time >= mission.hints[next_hint].t:
		next_hint += 1
		hinted.emit(mission.hints[next_hint - 1])

	_step_gate(dt)
	if dead_for == 0.0:
		_fly(dt)
	if wingman:
		_step_wingman(dt)
	_step_bombers(dt)
	_step_supplies(dt)
	_step_ships(dt)
	_step_strips(dt)
	_step_carrier(dt)
	_step_extras(dt)
	_step_loads(dt)
	_step_foes(dt)
	_step_shots(dt)
	_step_fire(dt)
	_step_shells(dt)
	_step_drops(dt)
	for s in squads:
		s.y += ground_speed * dt
		if s.free:
			s.age += dt
			s.y -= minf(1.0, s.age * 2.0) * 88.0 * dt
	for e in fx:
		e.age += dt
		e.x += e.vx * dt
		e.y += e.vy * dt
	_tidy()

	if dead_for > 0.0:
		dead_for += dt
		if dead_for > 1.3:
			tries += 1
			lost.emit(_worst())
	if won_for > 0.0:
		won_for += dt
		if won_for > 2.6:
			won.emit()


func _checkpoints() -> void:
	for i in mission.checkpoints.size():
		if i > checkpoint and time >= mission.checkpoints[i] and dead_for == 0.0:
			checkpoint = i
			if level.repair:
				p.hp = HEALTH
			_save()
			_say(W / 2, height * 0.3, "Checkpoint, plane repaired" if level.repair else "Checkpoint", 0.0, 1.6, true)


func _fly(dt: float) -> void:
	var before := p.x
	if steer != Vector2.ZERO:
		var speed: float = (0.71 if steer.x != 0.0 and steer.y != 0.0 else 1.0) * 190.0 * tune.handling * mission.handling * dt
		_place(p.x + signf(steer.x) * speed, p.y + signf(steer.y) * speed)
	if is_nan(p.last_x):
		p.last_x = before
	p.bank += (clampf((p.x - p.last_x) / dt / 260.0, -1.0, 1.0) - p.bank) * minf(1.0, dt * 10.0)
	p.last_x = p.x
	p.cool -= dt
	if p.cool <= 0.0 and _may_fire():
		p.ammo -= 1 if mission.ammo else 0
		if mission.ammo and p.ammo == 0:
			_say(p.x, p.y - 40.0, "Out of ammunition. Land to rearm", -8, 2.2, true)
		p.cool = 1.0 / tune.fire
		p.muzzle = 0.05
		sound.emit("gun")
		_shoot(-4, 0)
		_shoot(4, 0)
		if p.gun > 1:
			_shoot(-7, -0.1)
			_shoot(7, 0.1)
		if p.gun > 2:
			_shoot(-10, -0.21)
			_shoot(10, 0.21)
		if p.gun > 3:
			_shoot(-14, 0)
			_shoot(14, 0)
	p.muzzle -= dt
	p.low = move_toward(p.low, 1.0 if action and (mission.supplies or mission.ammo) else 0.0, dt * 2.5)
	if mission.torpedoes:
		_line_up(before, dt)
	if mission.rear_gunner:
		_rear_gun(dt)
	if mission.ordnance:
		p.rocket_wait -= dt
		p.bomb_wait -= dt
		if action:
			p.hold += dt
	if p.hp <= 1 and randf() < 0.3:
		_puff(p.x, p.y, "smoke", 0, 70, 5, 0.6)


func _may_fire() -> bool:
	if won_for > 0.0 or mission.quiet or (mission.hold_fire and not action):
		return false
	if mission.ammo == 0:
		return true
	if p.ammo <= 0 or p.low > 0.3:
		return false
	for f in foes:
		if not f.gone and f.y > -12.0 and f.y < p.y - 20.0 and absf(f.x - p.x) < f.r + 12.0:
			return true
	return false


func _shoot(x: float, a: float) -> void:
	var s := Shot.new()
	a += p.aim
	var from := Vector2(x, -24.0).rotated(p.aim)
	s.x = p.x + from.x
	s.y = p.y + from.y
	s.vx = sin(a) * 520.0
	s.vy = -cos(a) * 520.0
	shots.append(s)


## The DH-4's second crewman shoots at enemies beside and behind the plane.
func _rear_gun(dt: float) -> void:
	p.rear_cool -= dt
	if p.rear_cool > 0.0 or won_for > 0.0:
		return
	for f in foes:
		if not f.gone and not f.ground and f.y > p.y - 70.0 and _near(f.x, f.y, p.x, p.y, 200.0):
			var a := atan2(f.y - p.y - 14.0, f.x - p.x)
			var s := Shot.new()
			s.x = p.x
			s.y = p.y + 14.0
			s.vx = cos(a) * 440.0
			s.vy = sin(a) * 440.0
			shots.append(s)
			p.rear_cool = 0.16
			return


func _step_foes(dt: float) -> void:
	for f in foes:
		_move(f, dt)
		if not f.ground and dead_for == 0.0 and _near(f.x, f.y, p.x, p.y, f.r + 5.0):
			_hurt("ram")
			if f.type in ["scout", "diver"] and p.safe > 1.5 and not f.gone:
				_kill(f)


func _step_shots(dt: float) -> void:
	for b in shots:
		b.x += b.vx * dt
		b.y += b.vy * dt
		for f in foes:
			if f.gone or f.y <= -12.0:
				continue
			var hit: bool
			if f.type == "balloon":
				hit = absf(f.x - b.x) < 27.0 and absf(f.y - b.y) < 54.0
			elif f.type == "destroyer":
				hit = absf(f.x - b.x) < 17.0 and absf(f.y - b.y) < 70.0
			else:
				hit = _near(f.x, f.y, b.x, b.y, f.r + 3.0)
			if hit:
				b.gone = true
				if f.guarded and not f.near:   # fire bullets only work up close
					_puff(b.x, b.y, "smoke", 0, 30, 3, 0.2)
					break
				if Enemies.KIND[f.type].get("armor", 0) > 0:   # bullets bounce off
					_puff(b.x, b.y, "spark", (randf() - 0.5) * 160.0, 90, 6, 0.15)
					break
				f.hp -= 1
				f.flash = 0.05
				sound.emit("hit")
				_puff(b.x, b.y, "spark", (randf() - 0.5) * 120.0, 60, 6, 0.15)
				if f.hp <= 0:
					_kill(f)
				break
		if mission.careful and not b.gone:
			_check_friendly(b)


func _step_fire(dt: float) -> void:
	for b in fire:
		b.x += b.vx * dt
		b.y += b.vy * dt
		if _near(b.x, b.y, p.x, p.y, 11.0):
			if p.safe <= 0.0:
				b.gone = true
			_hurt(b.by)
		elif b.at_bombers:
			for a in bombers:
				if not a.gone and _near(b.x, b.y, a.x, a.y, 20.0):
					b.gone = true
					_hit_bomber(a, 1)
					break


func _step_shells(dt: float) -> void:
	for s in shells:
		s.left -= dt
		if s.on_ground:
			s.y += ground_speed * dt
		if s.left <= 0.0:
			s.gone = true
			_boom(s.x, s.y, 1.3)
			if _near(s.x, s.y, p.x, p.y, s.r):
				_hurt(s.by)
			for a in ships:
				if s.on_ground and a.hp > 0 and absf(a.x - s.x) < 40.0 and absf(a.y - s.y) < 100.0:
					_hit_ship(a)
			for a in bombers:
				if not a.gone and _near(s.x, s.y, a.x, a.y, s.r):
					_hit_bomber(a, 3)


func _step_drops(dt: float) -> void:
	for d in drops:
		d.age += dt
		d.y += 62.0 * dt
		if dead_for == 0.0 and _near(d.x, d.y, p.x, p.y, 32.0):
			d.gone = true
			sound.emit("good")
			if d.kind == "crate":
				p.gun = mini(MAX_GUN, p.gun + 1)
			else:
				p.hp = mini(HEALTH, p.hp + 1)
			_say(d.x, d.y, "Wider fire" if d.kind == "crate" else "Repaired", -25, 1.0, true)


## A burst that strikes your own side. Several bullets close together count once.
func _check_friendly(b: Shot) -> void:
	for s in squads:
		if s.wreck or s.free or s.y < -10.0 or not _near(b.x, b.y, s.x, s.y + 5.0, 24.0):
			continue
		b.gone = true
		if friendly_wait <= elapsed and dead_for == 0.0 and won_for == 0.0:
			friendly_wait = elapsed + 0.7
			friendly += 1
			sound.emit("hurt")
			player_hurt.emit()
			_say(s.x, s.y - 26.0, "Those are our Marines! %d of %d" % [friendly, FRIENDLY_LIMIT], -12, 1.6, true)
			if friendly >= FRIENDLY_LIMIT:
				_fail("Your guns hit the Marines' own line. Let go of FIRE whenever they are in front of you.")
		return


func _fail(why: String) -> void:
	if dead_for == 0.0 and won_for == 0.0:
		failed = why
		dead_for = 0.01


func _step_ships(dt: float) -> void:
	for a in ships:
		a.y += ground_speed * dt
		a.flash = maxf(0.0, a.flash - dt)
		if a.hp < SHIP_HP and randf() < (0.5 if a.hp <= 0 else 0.15):
			_puff(a.x + (randf() - 0.5) * 20.0, a.y + (randf() - 0.5) * 60.0, "smoke", 8, 20, 7, 0.9)
		if a.y > height + 100.0:
			a.gone = true
			if a.hp > 0:
				ships_safe += 1
				score += 1000
				_say(a.x, height - 50.0, "Ship safe +1000", -20, 1.4, true)
	ships = ships.filter(func(a: Ship) -> bool: return not a.gone)


func _hit_ship(a: Ship) -> void:
	a.hp -= 1
	a.flash = 0.1
	if a.hp == 0:
		_say(a.x, a.y - 20.0, "Ship on fire", -14, 1.6, true)


## Hold LAND over a grass strip to touch down, rearm and patch up the plane.
func _step_strips(dt: float) -> void:
	if mission.ammo == 0:
		return
	var over: Strip = null
	for s in strips:
		s.y += ground_speed * dt
		if not s.used and absf(p.x - s.x) < 40.0 and absf(p.y - s.y) < 155.0:
			over = s
	strips = strips.filter(func(s: Strip) -> bool: return s.y < height + 180.0)
	if over and p.low > 0.9 and dead_for == 0.0:
		p.rearm += dt / 1.1
		if p.rearm >= 1.0:
			over.used = true
			p.ammo = mission.ammo
			p.hp = mini(HEALTH, p.hp + 1)
			sound.emit("good")
			_say(p.x, p.y - 40.0, "Rearmed and repaired", -20, 1.5, true)
	if over == null or over.used or p.low < 0.5:
		p.rearm = 0.0
	# Never leave a pilot with empty guns and nowhere to land
	if p.ammo <= 0 and strips.all(func(s: Strip) -> bool: return s.used or s.y > p.y):
		strip_wait += dt
		if strip_wait > 2.0:
			strip_wait = 0.0
			_make({"type": "strip", "x": 84.0}, 0)


## A torpedo run is lined up by holding the button and not moving sideways. Moving up and down is fine.
func _line_up(before: float, dt: float) -> void:
	if not action or carrier == null or carrier.turning > 0.0 or carrier.y < 0.0:
		p.steady = 0.0
	elif absf(p.x - before) / dt < 45.0 and absf(p.x - p.steady_x) < 7.0:
		p.steady = minf(1.0, p.steady + dt / 1.8)
	else:
		p.steady = maxf(0.0, p.steady - 0.25)
		p.steady_x = p.x


func _launch() -> void:
	var t := Torpedo.new()
	t.x = p.x
	t.y = p.y - 20.0
	torpedoes.append(t)
	p.steady = 0.0
	sound.emit("drop")


func _step_carrier(dt: float) -> void:
	for t in torpedoes:
		t.y -= TORPEDO_SPEED * dt
		if randf() < 0.6:
			_puff(t.x + (randf() - 0.5) * 4.0, t.y + 18.0, "foam", 0, ground_speed, 3, 0.9)
		if carrier and carrier.turning == 0.0 and t.y < carrier.y + 118.0:
			t.gone = true
			if absf(t.x - carrier.x) < 36.0:
				carrier.turning = 0.01
				carrier.way = 1.0 if t.x < carrier.x else -1.0
				runs += 1
				score += 2000
				sound.emit("good")
				_say(carrier.x, carrier.y + 60.0, "She has to turn away! +2000", -14, 1.9, true)
			else:
				wasted += 1
				_say(t.x, t.y, "Wide. Aim ahead of her", -10, 1.6, true)
	torpedoes = torpedoes.filter(func(t: Torpedo) -> bool: return not t.gone and t.y > -30.0)
	var c := carrier
	if c == null:
		return
	c.age += dt
	if c.turning > 0.0:
		c.turning += dt
		c.x += c.way * minf(1.0, c.turning) * 95.0 * dt
		c.y -= 14.0 * dt
		if c.x < -160.0 or c.x > W + 160.0:
			c.gone = true
			carrier = null
		return
	c.y += (height * 0.17 - c.y) * minf(1.0, dt * 0.9)
	c.x = c.x0 + sin(c.age * 0.42) * 74.0
	c.cool -= dt * mission.pace * level.pace
	if c.cool <= 0.0 and dead_for == 0.0:
		c.cool = 1.25
		var gun := Foe.new()   # the guns fire from different places along the deck
		gun.type = "carrier"
		gun.x = c.x + (32.0 if randf() < 0.5 else -32.0)
		gun.y = c.y + randf_range(-60.0, 100.0)
		for spread: float in [-0.17, 0.17]:
			_aim(gun, spread, 118.0)


## The wingman flies beside you until you name a target, then hunts it until it is gone.
func _step_wingman(dt: float) -> void:
	var g := wingman
	if g.target and (g.target.gone or g.target.y > height - 60.0 or not foes.has(g.target)):
		g.target = null
	if p.x < 70.0:
		g.side = 1.0
	elif p.x > W - 70.0:
		g.side = -1.0
	var to := Vector2(p.x + g.side * 48.0, p.y + 26.0)
	if g.target:
		to = Vector2(g.target.x, clampf(g.target.y + 120.0, 110.0, height - 60.0))
	var before := g.x
	var go := (Vector2(to.x - g.x, to.y - g.y) * 6.0).limit_length(330.0)
	g.x = clampf(g.x + go.x * dt, 18.0, W - 18.0)
	g.y += go.y * dt
	g.bank += (clampf((g.x - before) / dt / 260.0, -1.0, 1.0) - g.bank) * minf(1.0, dt * 10.0)
	g.cool -= dt
	if g.target and g.cool <= 0.0 and absf(g.target.x - g.x) < 16.0 and g.target.y < g.y - 30.0:
		g.cool = 0.12
		for side: float in [-4.0, 4.0]:
			var s := Shot.new()
			s.x = g.x + side
			s.y = g.y - 24.0
			s.vy = -520.0
			shots.append(s)


func _step_bombers(dt: float) -> void:
	if mission.roam:
		center = Vector2(180.0 + 62.0 * sin(elapsed * 0.23), height * 0.52 + 46.0 * sin(elapsed * 0.31) - won_for * won_for * 70.0)
	for i in bombers.size():
		var b := bombers[i]
		b.flash = maxf(0.0, b.flash - dt)
		if mission.gunners and not b.gone:
			_defend(b, dt)
		b.x = b.x0 + sin(elapsed * 0.5 + i) * 7.0
		b.y = height - b.back + sin(elapsed * 0.7 + i * 2.0) * 4.0 - won_for * won_for * 70.0
		if mission.roam:
			b.x = center.x + mission.formation[i].x
			b.y = center.y + mission.formation[i].y
		if not b.gone and b.hp <= 3 and randf() < 0.25:
			_puff(b.x + 14.0, b.y, "smoke", 0, 60, 5, 0.6)


func _hit_bomber(b: Bomber, damage: int) -> void:
	if won_for > 0.0 or dead_for > 0.0:
		return
	b.hp -= damage
	b.flash = 0.08
	sound.emit("hit")
	if b.hp <= 0:
		b.gone = true
		_boom(b.x, b.y, 2.0)
		_say(b.x, b.y - 20.0, "Bomber lost", -16, 1.5, true)
		if bombers.all(func(a: Bomber) -> bool: return a.gone):
			_fail(mission.bombers_lost)


## The gunners aboard a friendly bomber shoot at the nearest enemy, but not very fast.
func _defend(b: Bomber, dt: float) -> void:
	b.cool -= dt
	if b.cool > 0.0 or won_for > 0.0:
		return
	for f in foes:
		if not f.gone and not f.ground and _near(f.x, f.y, b.x, b.y, 135.0):
			b.cool = 0.55
			var way := Vector2(f.x - b.x, f.y - b.y).normalized()
			var s := Shot.new()
			s.x = b.x
			s.y = b.y
			s.vx = way.x * 440.0
			s.vy = way.y * 440.0
			shots.append(s)
			return


# ---- Rockets, bombs and bombing practice

func _fire_rockets() -> void:
	if p.rocket_wait > 0.0:
		return
	p.rocket_wait = ROCKET_WAIT
	sound.emit("drop")
	for side: float in [-13.0, 13.0]:
		var o := Load.new()
		o.kind = "rocket"
		o.x = p.x + side
		o.y = p.y - 12.0
		loads.append(o)


func _drop_bomb() -> void:
	if p.bomb_wait > 0.0:
		_say(p.x, p.y - 40.0, "Next bomb isn't ready", -10, 0.8, true)
		return
	p.bomb_wait = BOMB_WAIT
	sound.emit("drop")
	var o := Load.new()
	o.kind = "bomb"
	o.x = p.x
	o.y = p.y - BOMB_AHEAD
	o.left = 0.6
	o.full = 0.6
	loads.append(o)


func _drop_practice() -> void:
	if practice == null or practice.fed or not loads.is_empty():
		return
	var o := Load.new()
	o.kind = "practice"
	o.x = p.x
	o.y = p.y
	o.vx = practice.wind
	o.mark = practice
	o.left = practice.fall
	o.full = practice.fall
	loads.append(o)
	sound.emit("drop")


func _step_loads(dt: float) -> void:
	for o in loads:
		o.left -= dt
		match o.kind:
			"rocket":
				o.y -= 400.0 * dt
				if randf() < 0.7:
					_puff(o.x, o.y + 14.0, "smoke", 0, 60, 3, 0.35)
				for f in foes:
					if not f.gone and f.y > -12.0 and _near(f.x, f.y, o.x, o.y, f.r + 8.0):
						o.gone = true
						_boom(o.x, o.y, 0.8)
						_blast(o.x, o.y, 34.0, 10, 1)
						break
			"bomb":
				o.y += ground_speed * dt
				if o.left <= 0.0:
					o.gone = true
					_boom(o.x, o.y, 2.0)
					_blast(o.x, o.y, 46.0, 65, 2)
			"practice":
				o.x += o.vx * dt
				if o.left <= 0.0:
					o.gone = true
					_score_practice(o)
	loads = loads.filter(func(o: Load) -> bool: return not o.gone and o.y > -30.0)


## An explosion hurts everything it touches, unless the armor is too thick for it.
func _blast(x: float, y: float, reach: float, damage: int, power: int) -> void:
	for f in foes:
		if f.gone or (f.ground == false and power == 2) or not _near(f.x, f.y, x, y, reach + f.r * 0.6):
			continue
		if Enemies.KIND[f.type].get("armor", 0) > power:
			_say(f.x, f.y - 30.0, "Only a bomb will do it", -14, 1.0, true)
			continue
		f.hp -= damage
		f.flash = 0.1
		if f.hp <= 0:
			_kill(f)


func _score_practice(o: Load) -> void:
	_puff(o.x, o.y, "ring", 0, ground_speed, 26, 0.5)
	for i in 8:
		_puff(o.x, o.y, "foam", (randf() - 0.5) * 70.0, ground_speed + (randf() - 0.5) * 50.0, 5, 0.9)
	var off := Vector2(o.x - o.mark.x, o.y - o.mark.y)
	if off.length() < 30.0:
		o.mark.fed = true
		on_target += 1
		sound.emit("good")
		_say(o.mark.x, o.mark.y - 34.0, "On target", -14, 1.5, true)
	elif absf(off.x) > absf(off.y):
		_say(o.x, o.y - 14.0, "Too far left" if off.x < 0.0 else "Too far right", -14, 1.5, true)
	else:
		_say(o.x, o.y - 14.0, "Too late" if off.y < 0.0 else "Too early", -14, 1.5, true)


func _step_extras(dt: float) -> void:
	for e in extras:
		e.age += dt
		if e.kind == "friend":
			if e.age > e.leave:
				e.x += e.way * minf(1.0, e.age - e.leave) * 120.0 * dt
				e.y -= (30.0 if e.way else 34.0) * dt
		else:
			e.y += ground_speed * dt
	extras = extras.filter(func(e: Extra) -> bool: return not e.gone and e.y > -200.0 and e.y < height + 120.0 and e.x > -120.0 and e.x < W + 120.0)
	# Bombs are aimed at the nearest range that can still be hit from here
	practice = null
	for e in extras:
		if e.kind == "range" and not e.fed and e.y < p.y - ground_speed * e.fall + 60.0 and (practice == null or e.y > practice.y):
			practice = e


## The Normandy road, which the painted ground, the trucks and the bridges all follow
func road(y: float) -> float:
	return 180.0 + 26.0 * sin((scroll + height - y) / 1920.0 * TAU)


func _step_supplies(dt: float) -> void:
	for k in pockets:
		k.age += dt
		k.y += ground_speed * dt
		if not k.seen and dead_for == 0.0 and _near(k.x, k.y, p.x, p.y, 190.0):
			k.seen = true
			_say(k.x, k.y - 40.0, "Found them", -14, 1.2, true)
		if k.seen:
			k.shown = minf(1.0, k.shown + dt * 3.0)
	for c in parcels:
		c.y += ground_speed * dt
		if c.landed:
			continue
		c.fall -= dt
		if c.fall <= 0.0:
			c.landed = true
			_land(c)


func _drop_parcel() -> void:
	var c := Parcel.new()
	c.x = p.x
	c.y = p.y - DROP_AHEAD
	parcels.append(c)
	sound.emit("drop")


func _land(c: Parcel) -> void:
	for k in pockets:
		var miss := Vector2(k.x - c.x, k.y - c.y).length()
		if miss < DROP_REACH and not k.fed:
			k.fed = true
			k.seen = true
			supplied += 1
			var spot_on := miss < 18.0
			score += 1500 if spot_on else 1000
			sound.emit("good")
			_say(k.x, k.y - 30.0, "Right on target +1500" if spot_on else "Supplies delivered +1000", -16, 1.5, true)
			return
	wasted += 1
	_say(c.x, c.y - 14.0, "Missed", -14, 1.0, true)


# ---- Gates: something the mission waits for

func _step_gate(dt: float) -> void:
	if gate.is_empty() or dead_for > 0.0:
		return
	if gate.type == "carrier":   # it stays until a torpedo run makes it turn away
		if carrier == null:
			gate = {}
		return
	if gate_target and not gate_target.gone:
		if gate_target.y < height + 40.0:
			if gate.type in ["pocket", "range"] and gate_target.fed:
				gate = {}
			return
		gate_target.gone = true
	elif gate_target and gate.type in ["balloon", "bridge"]:   # it was destroyed
		gate = {}
		return
	if (gate.type == "pocket" and supplied >= mission.supplies_needed) or (gate.type == "range" and on_target >= mission.supplies_needed):
		gate = {}
		return
	# It slipped past, so circle round for another try
	if gate_target:
		gate_wait = 1.5
		if gate_target is Foe:
			gate.hp = gate_target.hp
		gate_target = null
		passes += 1
		_say(W / 2, height * 0.3, "Circling round for another pass", 0, 1.6, true)
	gate_wait -= dt
	if gate_wait <= 0.0:
		_make(gate, 0)


## Forget everything that is finished or has left the screen.
func _tidy() -> void:
	var live := func(o: Variant) -> bool:
		return not o.gone and o.y < height + 80.0 and o.y > -160.0 and o.x > -120.0 and o.x < W + 120.0
	foes = foes.filter(live)
	shots = shots.filter(live)
	fire = fire.filter(live)
	shells = shells.filter(live)
	drops = drops.filter(live)
	squads = squads.filter(live)
	pockets = pockets.filter(live)
	parcels = parcels.filter(live)
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)


# ---- Enemies

func _make(w: Dictionary, i: int) -> void:
	if w.get("gate", false):
		gate = w.duplicate()
	if w.type == "pocket":
		var k := Pocket.new()
		k.x = w.x
		pockets.append(k)
		if w.get("gate", false):
			gate_target = k
		return
	if w.type in ["friend", "range"]:
		var e := Extra.new()
		e.kind = w.type
		e.pic = w.get("pic", "range")
		e.x = w.x
		e.y = height * w.y if w.has("y") else -90.0
		e.leave = w.get("leave", 0.0)
		e.way = w.get("way", 0.0)
		e.size = w.get("size", 1.0)
		e.wind = w.get("wind", 0.0)
		e.fall = w.get("fall", 0.0)
		extras.append(e)
		if w.get("gate", false):
			gate_target = e
		return
	if w.type == "burst":   # heavy guns far below, whose shells burst among the planes
		var s := Shell.new()
		var mark: Bomber = bombers[randi() % bombers.size()] if w.get("at_bombers", false) and not bombers.is_empty() else null
		s.x = clampf((mark.x if mark and not mark.gone else p.x) + randf_range(-60.0, 60.0), 20.0, W - 20.0)
		s.y = clampf((mark.y if mark and not mark.gone else p.y) + randf_range(-60.0, 60.0), 60.0, height - 30.0)
		s.left = 1.5
		s.full = 1.5
		shells.append(s)
		sound.emit("warn")
		return
	if w.type == "ship":
		var a := Ship.new()
		a.x = w.x
		ships.append(a)
		return
	if w.type == "strip":
		if strips.any(func(o: Strip) -> bool: return o.y < 200.0):
			return   # one is already coming in
		var s := Strip.new()
		s.x = w.x
		strips.append(s)
		return
	if w.type == "carrier":
		carrier = Carrier.new()
		carrier.x = w.x
		carrier.x0 = w.x
		return
	if w.type == "marines":   # friendly troops with no gun nest beside them
		var s := Squad.new()
		s.x = w.x
		s.y = -20.0
		squads.append(s)
		return
	var kind: Dictionary = Enemies.KIND[w.type]
	var f := Foe.new()
	f.type = w.type
	f.move = w.get("move", "")
	f.i = i
	f.max_hp = _toughen(f.type, ceili(w.get("strength", kind.hp) * tune.tough))
	f.hp = w.get("hp", f.max_hp)
	f.at_bombers = w.get("at_bombers", false)
	f.guarded = w.get("guarded", false)
	if w.get("gate", false):
		gate_target = f
	f.r = kind.r
	f.ground = kind.get("ground", false)
	f.cool = 1.2 + i * 0.25
	f.x = w.get("x", 0.0)
	if f.move == "vee":
		var o := i - 2
		f.x += o * 50.0
		f.y -= absi(o) * 34.0
	elif f.move == "dive":
		f.x = 60.0 + (i * 137) % 240
	elif f.move == "raid":
		f.x += (i - (w.get("n", 1) - 1) / 2.0) * 70.0
	elif f.move == "flankL" or f.move == "flankR":
		f.x = 32.0 if f.move == "flankL" else W - 32.0
		f.y = height + 34.0
		f.ang = 0.0
	elif f.move == "tail":
		f.x += (i - (w.get("n", 1) - 1) / 2.0) * 70.0
		f.y = height + 34.0
		f.ang = 0.0
	elif f.move == "hunt":
		var side: String = w.get("from", "top")
		f.x = {"left": -34.0, "right": W + 34.0}.get(side, f.x + i * 34.0)
		f.y = {"left": height * 0.2, "right": height * 0.2, "below": height + 34.0}.get(side, -34.0) + (i * 40.0 if side in ["left", "right"] else 0.0)
		f.look = {"left": -2.5, "right": -0.64, "below": 2.2 if f.x < 180.0 else 0.94}.get(side, -PI / 2.0) + i * 0.35
	if f.type in ["bridge", "truck"]:
		f.y = -60.0
		f.x = road(f.y)
	if f.type == "bridge":
		var e := Extra.new()
		e.kind = "river"
		e.x = f.x
		e.y = f.y
		e.foe = f
		extras.append(e)
	if f.type == "balloon":
		f.y = -70.0
	if f.type == "destroyer":
		f.y = -90.0
	if f.type == "ace" and w.get("n", 1) > 1:
		f.paired = true
		f.age = i * PI / 0.9
	f.x0 = f.x
	if f.type == "nest" and w.get("squad", true):
		var s := Squad.new()
		var side: float = w.get("side", -34.0 if f.x > 180.0 else 34.0)
		s.x = f.x + side
		s.y = f.y + w.below if w.has("below") else 62.0
		s.foe = f
		f.squad = s
		squads.append(s)
	foes.append(f)


## Hit points for this difficulty. A scout takes only 3 hits, so 15% more can't be a whole number. The
## part left over is saved for the next enemy of its type: most scouts take 3 hits and every second or
## third takes 4, which adds up to 15%.
func _toughen(type: String, hp: int) -> int:
	var exact: float = hp * level.tough + owed.get(type, 0.0)
	var whole := floori(exact + 0.0001)
	owed[type] = exact - whole
	return whole


func _move(f: Foe, dt: float) -> void:
	var ox := f.x
	var oy := f.y
	f.age += dt
	f.cool -= dt * mission.pace * level.pace * (1.0 + 0.6 * p.low if f.ground else 1.0)
	f.flash = maxf(0.0, f.flash - dt)
	if f.guarded:
		f.y += ground_speed * dt
		_guard(f, dt)
		return
	if f.ground:
		f.y += ground_speed * dt
		if f.type == "truck":
			f.y += 16.0 * dt
			f.x = road(f.y)
	elif f.type == "ace":
		_ace(f, dt)
		return
	elif f.type == "twoseater":
		f.y += (60.0 if f.y < height * 0.24 else 13.0) * dt
		f.x = f.x0 + sin(f.age * 0.8) * 42.0
	elif f.move == "swoop":
		f.y += 118.0 * dt
		f.x = f.x0 + sin(f.age * 1.9) * 120.0
	elif f.move == "vee":
		f.y += 92.0 * dt
	elif f.move == "crossR" or f.move == "crossL":
		var d := 1.0 if f.move == "crossR" else -1.0
		f.x = (-34.0 if d > 0.0 else W + 34.0) + d * 118.0 * f.age
		f.y = 70.0 + sin(f.age * 1.5) * 95.0 + f.age * 24.0
	elif f.move == "dive":
		_dive(f, dt)
	elif f.move == "bomb":
		_bomb_run(f, dt)
	elif f.move == "raid" or f.move == "tail":
		_raid(f, dt)
		return
	elif f.move == "hunt":
		_hunt(f, dt)
		return
	elif f.type == "diver":
		_plunge(f, dt)
		return
	elif f.move == "flankL" or f.move == "flankR":
		f.y -= (95.0 if f.y > height * 0.5 else 60.0) * dt
		f.x = f.x0 + sin(f.age * 1.6) * 14.0
	if not f.ground:
		var turn := atan2((f.x - ox) / dt, -(f.y - oy) / dt)
		if f.type == "twoseater":
			turn = PI
		elif f.look != 0.0 and f.wait > 0.02:
			turn = f.look
		f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 9.0)
	if f.type == "twoseater" and f.hp < f.max_hp * 0.5 and randf() < 0.2:
		_puff(f.x, f.y, "smoke", 0, -40, 5, 0.5)
	var reach := height * (0.92 if f.move.begins_with("flank") else 0.62)
	if f.cool <= 0.0 and f.y > 16.0 and f.y < reach:
		_attack(f)


## Fly in, pause while lining up on the player, then drop straight at them.
func _dive(f: Foe, dt: float) -> void:
	if f.wait == 0.0:
		if f.y < 110.0:
			f.y += 105.0 * dt
			return
		var a := atan2(p.y - f.y, p.x - f.x)
		f.wait = 0.6
		f.dx = cos(a) * 235.0
		f.dy = maxf(120.0, sin(a) * 235.0)
		f.look = atan2(f.dx, -f.dy)
	elif f.wait > 0.02:
		f.wait -= dt
		f.x += sin(f.age * 40.0) * 0.7
	else:
		f.x += f.dx * dt
		f.y += f.dy * dt


## Dive at the nearest ship, let the bomb go, then fly on down and away.
func _bomb_run(f: Foe, dt: float) -> void:
	if f.wait > 0.0:   # the bomb has gone
		f.x += f.dx * dt
		f.y += f.dy * dt
		return
	var mark: Ship = null
	for a in ships:
		if a.hp > 0 and a.y > f.y + 20.0 and (mark == null or a.y > mark.y):
			mark = a
	if mark == null:
		f.y += 95.0 * dt
		return
	var way := (Vector2(mark.x, mark.y) - Vector2(f.x, f.y))
	if way.length() < 58.0 or way.y < 30.0:
		var s := Shell.new()
		s.x = mark.x
		s.y = mark.y
		s.left = 0.9
		s.full = 0.9
		s.r = 34.0
		s.by = "bomb"
		s.on_ground = true
		shells.append(s)
		sound.emit("warn")
		f.wait = 1.0
		f.dx = -70.0
		f.dy = 130.0
		return
	way = way.normalized() * 88.0
	f.x += way.x * dt
	f.y += way.y * dt


## Slide in above the bombers, or behind them for "tail", shoot at them for a while, then break away.
func _raid(f: Foe, dt: float) -> void:
	var tail := f.move == "tail"
	var hold := height - 46.0 - f.i % 2 * 24.0 if tail else height * 0.3 + f.i * 26.0
	var ox := f.x
	if f.age < 11.0:
		f.y += clampf(hold - f.y, -110.0 if tail else -40.0, 110.0) * minf(1.0, dt * 2.2)
		f.x = clampf(f.x0 + sin(f.age * 0.9 + f.i) * 46.0, 24.0, W - 24.0)
	else:
		f.y += (120.0 if tail else -120.0) * dt
	var lean := clampf((f.x - ox) / dt / 200.0, -0.4, 0.4)
	var turn := 0.0
	if tail:
		turn = lean if f.age < 11.0 else PI
	elif f.age < 11.0:
		turn = PI + lean
	f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 5.0)
	if f.cool <= 0.0 and f.age > 2.0 and f.age < 11.0:
		var mark := _bomber_near(f.x)
		if mark:
			_bullet(f, atan2(mark.y - f.y, mark.x - f.x), 150.0)
			fire[-1].at_bombers = true
		f.cool = 1.3
	if f.age > 11.0 and (f.y < -30.0 or f.y > height + 30.0):
		f.gone = true


## Close in on the roaming formation, circle at its edge while shooting, then leave.
func _hunt(f: Foe, dt: float) -> void:
	var ox := f.x
	var oy := f.y
	var near := Vector2(f.x, f.y).distance_to(center) < GUARD_RANGE
	if near:
		f.wait += dt
	if f.wait < 9.0:
		var to := center + Vector2.from_angle(f.look + sin(f.age * 0.6) * 0.3) * (GUARD_RANGE - 22.0)
		var go := (to - Vector2(f.x, f.y)).limit_length(1.0) * (62.0 if not near else 90.0) * dt
		f.x += go.x
		f.y += go.y
	else:
		f.y -= 130.0 * dt
	var turn := atan2(center.x - f.x, f.y - center.y) if f.wait < 9.0 else atan2(f.x - ox, oy - f.y)
	f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 6.0)
	if near and f.cool <= 0.0 and f.wait < 9.0:
		var mark := _bomber_near(f.x)
		if mark:
			_bullet(f, atan2(mark.y - f.y, mark.x - f.x), 150.0)
			fire[-1].at_bombers = true
		f.cool = 1.5


## Line up on a ship at the top of the screen, then dive into it faster and faster.
func _plunge(f: Foe, dt: float) -> void:
	f.y = maxf(f.y, minf(24.0, f.y + 90.0 * dt)) if f.wait < 1.5 else f.y
	f.wait += dt
	var mark := dive_mark(f)
	var to := Vector2(mark.x, mark.y) if mark else Vector2(f.x, height + 200.0)
	var way := (to - Vector2(f.x, f.y)).normalized()
	f.ang += angle_difference(f.ang, atan2(way.x, -way.y)) * minf(1.0, dt * 6.0)
	if f.wait < 1.5:
		return
	var speed := minf(230.0, 80.0 + (f.wait - 1.5) * 90.0)
	f.x += way.x * speed * dt
	f.y += way.y * speed * dt
	if mark and absf(mark.x - f.x) < 26.0 and absf(mark.y - f.y) < 60.0:
		f.gone = true
		_boom(f.x, f.y, 2.0)
		_hit_ship(mark)
		if mark.hp > 0:
			_hit_ship(mark)


## The ship a diving plane is after: the one farthest up the screen that is still safe
func dive_mark(f: Foe) -> Ship:
	var best: Ship = null
	for a in ships:
		if a.hp > 0 and a.y > 30.0 and a.y > f.y - 20.0 and a.y < height - 10.0 and (best == null or a.y < best.y):
			best = a
	return best


func _bomber_near(x: float) -> Bomber:
	var best: Bomber = null
	for b in bombers:
		if not b.gone and (best == null or absf(b.x - x) < absf(best.x - x)):
			best = b
	return best


## A guarded balloon's guns stay quiet until you come close, then grow fiercer the longer you stay.
func _guard(f: Foe, dt: float) -> void:
	f.near = dead_for == 0.0 and f.y > -40.0 and _near(f.x, f.y, p.x, p.y, BALLOON_RANGE)
	f.heat = clampf(f.heat + (dt / 6.0 if f.near else -dt / 2.5), 0.0, 1.0)
	if f.near and f.cool <= 0.0:
		f.volleys += 1
		var side := -46.0 if f.volleys % 2 else 46.0
		var a := atan2(p.y - f.y - 34.0, p.x - f.x - side) + (randf() - 0.5) * 0.5 * f.heat
		_bullet(f, a, 105.0 + 45.0 * f.heat)
		fire[-1].x = f.x + side + cos(a) * 12.0
		fire[-1].y = f.y + 34.0 + sin(a) * 12.0
		f.cool = lerpf(1.4, 0.3, f.heat)


func _attack(f: Foe) -> void:
	match f.type:
		"nest":
			_aim(f, 0.0, 112.0)
			f.cool = 1.9
		"scout":
			if f.move != "dive":
				_aim(f, 0.0, 135.0)
				f.cool = 2.6
		"twoseater":
			for spread: float in [-0.24, 0.0, 0.24]:
				_aim(f, spread, 122.0)
			f.cool = 1.9
		"destroyer":
			f.volleys += 1
			if f.volleys % 3 == 0:
				var s := Shell.new()
				s.x = p.x
				s.y = maxf(height * 0.3, p.y)
				s.by = "destroyer"
				shells.append(s)
				sound.emit("warn")
			else:
				_aim(f, 0.0, 120.0)
			f.cool = 1.3
		"bunker":
			for spread: float in [-0.13, 0.13]:
				_aim(f, spread, 116.0)
			f.cool = 2.0
		"flak":
			var s := Shell.new()
			var mark := _bomber_near(f.x) if f.at_bombers else null
			s.x = mark.x if mark else p.x
			s.y = mark.y if mark else maxf(height * 0.3, p.y)
			shells.append(s)
			sound.emit("warn")
			f.cool = 3.2 if f.at_bombers else 2.1


## The ace changes tactics as it takes damage: aimed bursts, then fans, then a sweeping stream.
func _ace(f: Foe, dt: float) -> void:
	var life := float(f.hp) / f.max_hp
	f.ang = PI + cos(f.age * 0.9) * -0.22
	f.y += (height * (0.29 if f.paired and f.i else 0.2) - f.y) * minf(1.0, dt * 1.6)
	f.x = 180.0 + sin(f.age * 0.9) * (128.0 if life < 0.5 else 105.0)
	if f.age - (f.i * PI / 0.9 if f.paired else 0.0) < 2.0:
		f.hp = f.max_hp
		return
	if f.cool > 0.0:
		return
	f.volleys += 1
	if life > 0.66:
		for spread: float in [-0.22, 0.0, 0.22]:
			_aim(f, spread, 135.0)
		f.cool = 0.75 if f.volleys % 4 else 1.7
	elif life > 0.33:
		for i in range(-3, 4):
			_bullet(f, PI / 2.0 + i * 0.27 + (f.volleys % 2) * 0.13, 118.0)
		f.cool = 0.8 if f.volleys % 4 else 1.7
	else:
		var a := sin(f.volleys * 0.33) * 1.05
		for spread: float in [0.0, 0.5, -0.5]:
			_bullet(f, PI / 2.0 + a + spread, 128.0)
		f.cool = 0.19 if f.volleys % 16 else 1.6
	if f.paired:
		f.cool *= 1.15


func _aim(f: Foe, spread: float, speed: float) -> void:
	_bullet(f, atan2(p.y - f.y, p.x - f.x) + spread, speed)


## After each loss enemy bullets slow by 10%, up to 20%, so a stuck player can get through.
func _bullet(f: Foe, a: float, speed: float) -> void:
	var v: float = speed * tune.shots * mission.bullet_speed * (1.0 - 0.1 * mini(2, tries))
	var b := Shot.new()
	b.x = f.x + cos(a) * f.r * 0.8
	b.y = f.y + sin(a) * f.r * 0.8
	b.vx = cos(a) * v
	b.vy = sin(a) * v
	b.by = f.type
	fire.append(b)


# ---- Damage

func _kill(f: Foe) -> void:
	var points: int = Enemies.KIND[f.type].points
	f.gone = true
	score += points
	_boom(f.x, f.y, 3.0 if f.type == "ace" else 2.1 if f.type == "balloon" else f.r / 18.0)
	_say(f.x, f.y, "+%d" % points, -30, 0.8)
	if f.guarded:
		balloons += 1
	if f.type in ["bunker", "bridge"]:
		targets += 1
	if f.ground and f.type not in ["balloon", "destroyer", "bridge"]:
		var w := Squad.new()
		w.wreck = true
		w.x = f.x
		w.y = f.y
		squads.append(w)
	if f.squad:
		f.squad.free = true
		freed += 1
		sound.emit("good")
		_say(f.squad.x, f.squad.y - 16.0, "Squad freed", -16, 1.3, true)
	if f.type in ["twoseater", "balloon", "destroyer", "bunker"] and (level.drops >= 1.0 or randf() < level.drops):
		var d := Drop.new()
		d.x = f.x
		d.y = f.y
		d.kind = "repair" if p.hp < HEALTH or p.gun >= MAX_GUN or mission.careful else "crate"
		drops.append(d)
	if f.type == "ace" and foes.all(func(o: Foe) -> bool: return o.gone or o.type != "ace"):
		for b in fire:
			b.gone = true
		won_for = 0.01
		freeze = 0.0 if calm else 0.12


func _hurt(by: String) -> void:
	if p.safe > 0.0 or won_for > 0.0 or dead_for > 0.0:
		return
	p.hp -= 1
	p.safe = 1.6
	hits += 1
	hurt_by[by] = hurt_by.get(by, 0) + 1
	sound.emit("hurt")
	player_hurt.emit()
	if not calm:
		shake = 7.0
		freeze = 0.06
	_puff(p.x, p.y, "ring", 0, 0, 40, 0.3)
	if p.hp <= 0:
		dead_for = 0.01
		_boom(p.x, p.y, 1.9)


func _worst() -> String:
	var worst := "nest"
	for by: String in hurt_by:
		if hurt_by[by] > hurt_by.get(worst, 0):
			worst = by
	return Enemies.BLAME[worst]


func _near(ax: float, ay: float, bx: float, by: float, r: float) -> bool:
	return (ax - bx) * (ax - bx) + (ay - by) * (ay - by) < r * r


## The color of the light right now
func light() -> Color:
	var all := mission.lights
	for i in all.size():
		if time < all[i][0]:
			return all[i][1] if i == 0 else all[i - 1][1].lerp(all[i][1], inverse_lerp(all[i - 1][0], all[i][0], time))
	if not all.is_empty():
		return all[-1][1]
	if not mission.daybreak:
		return mission.light
	return mission.light.lerp(mission.light_end, clampf(time / mission.waves[-1].t, 0.0, 1.0))


# ---- Effects

func _puff(x: float, y: float, kind: String, vx: float, vy: float, r: float, life: float) -> Fx:
	var e := Fx.new()
	e.x = x
	e.y = y
	e.kind = kind
	e.vx = vx
	e.vy = vy
	e.r = r
	e.life = life
	fx.append(e)
	return e


func _say(x: float, y: float, text: String, vy: float, life: float, big := false) -> void:
	var e := _puff(x, y, "text", 0, vy, 0, life)
	e.text = text
	e.big = big


func _boom(x: float, y: float, size: float) -> void:
	sound.emit("bigboom" if size > 1.4 else "boom")
	_puff(x, y, "ring", 0, 0, 34.0 * size, 0.35)
	if not calm:
		shake = maxf(shake, 3.0 * size)
	for i in ceili(9.0 * size):
		var a := randf() * TAU
		var v := randf() * 70.0 * size
		_puff(x, y, "smoke" if i % 3 else "fire", cos(a) * v, sin(a) * v, (5.0 + randf() * 9.0) * size, 0.4 + randf() * 0.6)
	for i in 6:
		var a := randf() * TAU
		_puff(x, y, "spark", cos(a) * 190.0, sin(a) * 190.0, 6, 0.3)
