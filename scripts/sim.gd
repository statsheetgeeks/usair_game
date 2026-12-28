class_name Sim extends RefCounted
## The rules of the game: movement, shooting, damage, winning and losing.
## Nothing here draws or plays sound. view.gd draws this, and main.gd listens to the signals below.

signal sound(sound_name: String)
signal hinted(hint: Dictionary)
signal player_hurt
signal lost(blame: String)
signal won

const W := 360.0        ## the play area is always 360 units wide; its height depends on the phone
const ARMOUR := 3       ## the most hits a plane can ever take
const MAX_GUN := 4

## Feel settings. The sliders on the pause screen change these while you play.
const DEFAULTS := {"handling": 1.25, "fire": 9.0, "shots": 1.0, "tough": 1.0}


class Player:
	var x := W / 2
	var y := 0.0
	var last_x := NAN
	var bank := 0.0
	var hp := ARMOUR
	var gun := 1
	var safe := 1.5     ## seconds left during which nothing can hurt the plane
	var cool := 0.0
	var muzzle := 0.0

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
	var gone := false

class Shot:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var by := ""
	var gone := false

class Shell:
	var x := 0.0
	var y := 0.0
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
var height := 640.0
var calm := false       ## true when the phone asks for less motion: no shaking or freezing
var steer := Vector2.ZERO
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
var queue: Array[Dictionary] = []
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
	scroll = time * mission.scroll
	score = keep.get("score", 0)
	freed = keep.get("freed", 0)
	hits = keep.get("hits", 0)
	p = Player.new()
	p.y = height * 0.78
	p.gun = keep.get("gun", 1)
	for list: Array in [foes, shots, fire, shells, drops, squads, fx, queue]:
		list.clear()
	shake = 0.0
	freeze = 0.0
	won_for = 0.0
	dead_for = 0.0
	next_wave = mission.waves.filter(func(w: Dictionary) -> bool: return w.t < time).size()
	next_hint = mission.hints.filter(func(h: Dictionary) -> bool: return h.t < time).size()
	_save()


func _save() -> void:
	saved = {"score": score, "freed": freed, "hits": hits, "gun": p.gun}


## Move the plane by a finger's movement on the screen.
func drag(by: Vector2) -> void:
	if dead_for > 0.0:
		return
	_place(p.x + by.x * tune.handling, p.y + by.y * tune.handling)


func _place(x: float, y: float) -> void:
	p.x = clampf(x, 18.0, W - 18.0)
	p.y = clampf(y, 70.0, height - 34.0)


# ---- One tick of the game (1/60 second)

func step(dt: float) -> void:
	if freeze > 0.0:
		freeze -= dt
		return
	time += dt
	scroll += mission.scroll * dt
	shake *= 0.88
	p.safe -= dt
	_checkpoints()
	while next_wave < mission.waves.size() and mission.waves[next_wave].t <= time:
		var w := mission.waves[next_wave]
		next_wave += 1
		for i: int in w.get("n", 1):
			queue.append({"at": time + w.get("gap", 0.0) * i, "i": i, "wave": w})
	var due := queue.filter(func(q: Dictionary) -> bool: return q.at <= time)
	queue = queue.filter(func(q: Dictionary) -> bool: return q.at > time)
	for q: Dictionary in due:
		_make(q.wave, q.i)
	if next_hint < mission.hints.size() and time >= mission.hints[next_hint].t:
		next_hint += 1
		hinted.emit(mission.hints[next_hint - 1])

	if dead_for == 0.0:
		_fly(dt)
	_step_foes(dt)
	_step_shots(dt)
	_step_fire(dt)
	_step_shells(dt)
	_step_drops(dt)
	for s in squads:
		s.y += mission.scroll * dt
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
			p.hp = ARMOUR
			_save()
			_say(W / 2, height * 0.3, "Checkpoint, plane repaired", 0.0, 1.6, true)


func _fly(dt: float) -> void:
	var before := p.x
	if steer != Vector2.ZERO:
		var speed: float = (0.71 if steer.x != 0.0 and steer.y != 0.0 else 1.0) * 190.0 * tune.handling * dt
		_place(p.x + signf(steer.x) * speed, p.y + signf(steer.y) * speed)
	if is_nan(p.last_x):
		p.last_x = before
	p.bank += (clampf((p.x - p.last_x) / dt / 260.0, -1.0, 1.0) - p.bank) * minf(1.0, dt * 10.0)
	p.last_x = p.x
	p.cool -= dt
	if p.cool <= 0.0 and won_for == 0.0:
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
	if p.hp <= 1 and randf() < 0.3:
		_puff(p.x, p.y, "smoke", 0, 70, 5, 0.6)


func _shoot(x: float, a: float) -> void:
	var s := Shot.new()
	s.x = p.x + x
	s.y = p.y - 24.0
	s.vx = sin(a) * 520.0
	s.vy = -cos(a) * 520.0
	shots.append(s)


func _step_foes(dt: float) -> void:
	for f in foes:
		_move(f, dt)
		if not f.ground and dead_for == 0.0 and _near(f.x, f.y, p.x, p.y, f.r + 5.0):
			_hurt("ram")
			if f.type == "scout" and p.safe > 1.5 and not f.gone:
				_kill(f)


func _step_shots(dt: float) -> void:
	for b in shots:
		b.x += b.vx * dt
		b.y += b.vy * dt
		for f in foes:
			if f.gone or f.y <= -12.0:
				continue
			var hit := absf(f.x - b.x) < 27.0 and absf(f.y - b.y) < 54.0 if f.type == "balloon" else _near(f.x, f.y, b.x, b.y, f.r + 3.0)
			if hit:
				b.gone = true
				f.hp -= 1
				f.flash = 0.05
				sound.emit("hit")
				_puff(b.x, b.y, "spark", (randf() - 0.5) * 120.0, 60, 6, 0.15)
				if f.hp <= 0:
					_kill(f)
				break


func _step_fire(dt: float) -> void:
	for b in fire:
		b.x += b.vx * dt
		b.y += b.vy * dt
		if _near(b.x, b.y, p.x, p.y, 11.0):
			if p.safe <= 0.0:
				b.gone = true
			_hurt(b.by)


func _step_shells(dt: float) -> void:
	for s in shells:
		s.left -= dt
		if s.left <= 0.0:
			s.gone = true
			_boom(s.x, s.y, 1.3)
			if _near(s.x, s.y, p.x, p.y, s.r):
				_hurt("flak")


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
				p.hp = mini(ARMOUR, p.hp + 1)
			_say(d.x, d.y, "Wider fire" if d.kind == "crate" else "Repaired", -25, 1.0, true)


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
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)


# ---- Enemies

func _make(w: Dictionary, i: int) -> void:
	var kind: Dictionary = Enemies.KIND[w.type]
	var f := Foe.new()
	f.type = w.type
	f.move = w.get("move", "")
	f.i = i
	f.max_hp = ceili(kind.hp * tune.tough)
	f.hp = f.max_hp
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
	if f.type == "balloon":
		f.y = -70.0
	f.x0 = f.x
	if f.type == "nest":
		var s := Squad.new()
		s.x = f.x + (-34.0 if f.x > 180.0 else 34.0)
		s.y = 62.0
		s.foe = f
		f.squad = s
		squads.append(s)
	foes.append(f)


func _move(f: Foe, dt: float) -> void:
	var ox := f.x
	var oy := f.y
	f.age += dt
	f.cool -= dt
	f.flash = maxf(0.0, f.flash - dt)
	if f.ground:
		f.y += mission.scroll * dt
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
	if not f.ground:
		var turn := atan2((f.x - ox) / dt, -(f.y - oy) / dt)
		if f.type == "twoseater":
			turn = PI
		elif f.look != 0.0 and f.wait > 0.02:
			turn = f.look
		f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 9.0)
	if f.type == "twoseater" and f.hp < f.max_hp * 0.5 and randf() < 0.2:
		_puff(f.x, f.y, "smoke", 0, -40, 5, 0.5)
	if f.cool <= 0.0 and f.y > 16.0 and f.y < height * 0.62:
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
		"flak":
			var s := Shell.new()
			s.x = p.x
			s.y = maxf(height * 0.3, p.y)
			shells.append(s)
			sound.emit("warn")
			f.cool = 2.1


## The ace changes tactics as it takes damage: aimed bursts, then fans, then a sweeping stream.
func _ace(f: Foe, dt: float) -> void:
	var life := float(f.hp) / f.max_hp
	f.ang = PI + cos(f.age * 0.9) * -0.22
	f.y += (height * 0.2 - f.y) * minf(1.0, dt * 1.6)
	f.x = 180.0 + sin(f.age * 0.9) * (128.0 if life < 0.5 else 105.0)
	if f.age < 2.0:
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


func _aim(f: Foe, spread: float, speed: float) -> void:
	_bullet(f, atan2(p.y - f.y, p.x - f.x) + spread, speed)


## After each loss enemy bullets slow by 10%, up to 20%, so a stuck player can get through.
func _bullet(f: Foe, a: float, speed: float) -> void:
	var v: float = speed * tune.shots * (1.0 - 0.1 * mini(2, tries))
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
	if f.ground and f.type != "balloon":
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
	if f.type == "twoseater" or f.type == "balloon":
		var d := Drop.new()
		d.x = f.x
		d.y = f.y
		d.kind = "repair" if p.hp < ARMOUR or p.gun >= MAX_GUN else "crate"
		drops.append(d)
	if f.type == "ace":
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
