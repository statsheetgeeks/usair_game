extends SpaceSim
## The Moon pulls on your ship. Its pull adds to your speed, so swing around it. First break the blockade, then
## bring the supply ships around to the base on the far side.

const MOON := 290.0        ## its size, as a radius
const PULL := 125.0        ## how hard it pulls at the surface
const RING := 500.0        ## how far out the blockade is
const BLOCKERS := 4
const HAULERS := 3
const HAULER_HP := 22
const REACH := 330.0

class Hauler:
	var way := 0.0         ## how far along its route, 0 to 1
	var x := 0.0
	var y := 0.0
	var ang := 0.0
	var hp := HAULER_HP
	var flash := 0.0
	var home := false

var turn := 0.0
var haulers: Array[Hauler] = []
var landed := 0
var raid := 0
var raid_wait := 0.0


func _init(m: Mission) -> void:
	super(m)


func moon() -> Vector2:
	return mission.open / 2.0


func _set_up(keep: Dictionary) -> void:
	turn = keep.get("turn", 0.0)
	haulers.clear()
	rocks.clear()
	landed = 0
	raid = 0
	raid_wait = 7.0
	var down: Array = keep.get("down", [])
	for i in BLOCKERS:
		var f := _machine("blocker", moon(), i)
		f.wait = 1.0 + i * 0.5
		f.gone = i in down
	foes = foes.filter(func(f: Foe) -> bool: return not f.gone)
	_ride()
	_board(carry, "meridian")
	if supplied == BLOCKERS:
		_convoy()


func _save() -> void:
	super()
	saved.turn = turn
	saved.down = range(BLOCKERS).filter(func(i: int) -> bool: return not foes.any(func(f: Foe) -> bool: return f.type == "blocker" and f.i == i and not f.gone))


func progress() -> Array[int]:
	return [supplied + landed, BLOCKERS + HAULERS]


func _ride() -> void:
	for f in foes:
		if f.type == "blocker":
			var a := turn + f.i * TAU / BLOCKERS + 0.5
			f.x = moon().x + cos(a) * RING
			f.y = moon().y + sin(a) * RING


## How strongly the Moon pulls here, 1 at the surface
func pull_at(at: Vector2) -> float:
	var d := maxf(MOON, at.distance_to(moon()))
	return MOON * MOON / (d * d)


func _push(push: Vector2, dt: float) -> void:
	var here := Vector2(p.x, p.y)
	var pull := pull_at(here)
	speed += (moon() - here).normalized() * PULL * pull * dt
	var before := speed.length()
	super(push, dt)
	var top: float = SHIPS[ability].top + 170.0 * pull   # it can carry you past your own top speed
	if boost == 0.0 and before > speed.length():
		speed = speed.normalized() * minf(before, top)
	var off := here - moon()
	if off.length() < MOON + 20.5:
		var out := off.normalized()
		_place(moon().x + out.x * (MOON + 21.0), moon().y + out.y * (MOON + 21.0))
		if speed.dot(out) < -250.0 and not level.repair:   # on Easy you only bounce
			_hurt("moon")
		speed = speed.slide(out) * 0.9 + out * 70.0


func _in_tower(at: Vector2) -> bool:
	return at.distance_to(moon()) < MOON or super(at)


func _clear_of(at: Vector2, r: float) -> Vector2:
	var off := at - moon()
	return moon() + off.normalized() * (MOON + r) if off.length() < MOON + r else at


func _lost_at() -> float:
	return 3000.0


## The supply ships' route: up from Earth, around the left or right of the Moon, and down to the base at the top
func route(i: int, way: float) -> Vector2:
	var side := -1.0 if i % 2 == 0 else 1.0
	var from := moon() + Vector2(side * 60.0, 900.0)
	var first := moon() + Vector2.from_angle(PI / 2.0 - side * 0.9) * 430.0
	if way < 0.35:
		return from.lerp(first, way / 0.35)
	if way < 0.9:
		return moon() + Vector2.from_angle(lerpf(PI / 2.0 - side * 0.9, PI / 2.0 - side * PI, (way - 0.35) / 0.55)) * 430.0
	return (moon() + Vector2(0, -430.0)).lerp(moon() + Vector2(0, -MOON - 6.0), (way - 0.9) / 0.1)


func _convoy() -> void:
	_tell("convoy", "The way is open. Stay with the supply ships until they land.")
	for i in HAULERS:
		var h := Hauler.new()
		h.way = -0.16 * i
		haulers.append(h)
	_move_haulers(0.0)
	raid_wait = 3.0


func _move_haulers(dt: float) -> void:
	for i in haulers.size():
		var h := haulers[i]
		h.flash = maxf(0.0, h.flash - dt)
		if h.home or h.hp <= 0:
			continue
		h.way += dt / 38.0
		var at := route(i, maxf(0.0, h.way))
		var to := route(i, maxf(0.0, h.way) + 0.01)
		h.x = at.x
		h.y = at.y
		h.ang = (to - at).angle() + PI / 2.0
		if h.way >= 1.0:
			h.home = true
			landed += 1
			score += 2000
			_say(h.x, h.y - 50.0, "Supply ship landed", -12, 1.8, true)
			sound.emit("good")
	if haulers and won_for == 0.0 and dead_for == 0.0 and haulers.all(func(h: Hauler) -> bool: return h.home or h.hp <= 0):
		_win()


func _goals(dt: float) -> void:
	super(dt)
	if won_for > 0.0 or dead_for > 0.0:
		return
	turn += 0.05 * dt
	_ride()
	_move_haulers(dt)


func _send(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	raid_wait -= dt * level.pace
	if raid_wait > 0.0:
		return
	raid_wait = mission.roam_gap if haulers.is_empty() else 8.0
	var groups: Array = mission.guards[mini(supplied, mission.guards.size() - 1)]
	if flyers() >= (3 if haulers.is_empty() else 6):
		return
	var g: Dictionary = groups[raid % groups.size()].duplicate()
	raid += 1
	g["from"] = randf_range(0.0, 360.0)
	var h := _next_hauler()
	_group(g, Vector2(h.x, h.y) if h else Vector2(p.x, p.y))


func _next_hauler() -> Hauler:
	for h in haulers:
		if h.hp > 0 and not h.home:
			return h
	return null


func _prey(f: Foe) -> Vector2:
	var h := _next_hauler()
	return Vector2(h.x, h.y) if h and f.type != "lancer" and f.i % 2 == 0 else Vector2(p.x, p.y)


func _reach(b: Shot) -> void:
	for h in haulers:
		if h.hp > 0 and not h.home and h.way > 0.0 and _near(b.x, b.y, h.x, h.y, 26.0):
			b.gone = true
			h.hp -= 1
			h.flash = 0.08
			sound.emit("hit")
			if h.hp <= 0:
				_boom(h.x, h.y, 2.0)
				if haulers.filter(func(o: Hauler) -> bool: return o.hp <= 0).size() >= 2:
					_fail("Two supply ships were lost. Stay close to the one in front, and turn your nose toward its attackers.")
				else:
					_say(h.x, h.y - 30.0, "Supply ship lost", -12, 1.8, true)
			return


func _act(f: Foe, dt: float) -> void:
	var you := Vector2(p.x, p.y) - Vector2(f.x, f.y)
	f.look = rotate_toward(f.look, you.angle() + PI / 2.0, 2.0 * dt)
	if won_for > 0.0 or dead_for > 0.0 or you.length() > REACH:
		f.wait = maxf(f.wait, 1.0)
		f.known = 0.0
		return
	f.wait -= dt * level.pace
	f.known = clampf(1.0 - f.wait / 0.7, 0.0, 1.0)
	if f.wait <= 0.0:
		f.volleys = (f.volleys + 1) % 3
		for side: float in [-0.13, 0.13]:
			_bullet(f, f.look - PI / 2.0 + side, 115.0)
		f.wait = 0.3 if f.volleys > 0 else 3.2


func _kill(f: Foe) -> void:
	super(f)
	if f.type != "blocker":
		return
	supplied += 1
	drops.clear()
	p.gun = mini(MAX_GUN, p.gun + 1)
	if level.repair:
		p.hp = HEALTH
	_say(f.x, f.y - 50.0, "Blockade broken!" if supplied == BLOCKERS else "Blockade ship destroyed", -14, 1.8, true)
	sound.emit("good")
	_save()
	if supplied == BLOCKERS:
		_convoy()
