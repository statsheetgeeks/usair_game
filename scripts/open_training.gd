extends SpaceSim
## The space training: three ships, one after the other. Each flies through rings in order and then clears
## practice drones that don't shoot. At the end you stop at the ship you want to keep.

const RING := 50.0         ## a ring's size, as a radius
const PICK := 46.0         ## how close to a parked ship you have to be
const PICK_TIME := 1.1
const ORDER := ["boost", "shield", "drones"]
const LABELS := ["Dart", "Bulwark", "Shepherd"]

var gate_at := 0           ## the next ring
var hunting := false       ## the rings are done and the practice drones are out
var picking := 0.0
var picked := ""           ## the ability you chose
var flown := 0.0           ## seconds spent on the courses


func _init(m: Mission) -> void:
	super(m)


func _set_up(keep: Dictionary) -> void:
	flown = keep.get("flown", 0.0)
	picked = ""
	note = ""
	_begin()


func _save() -> void:
	super()
	saved.flown = flown


func progress() -> Array[int]:
	return [supplied, mission.courses.size()]


## The course being flown, or an empty one while you choose a ship
func course() -> Dictionary:
	return mission.courses[supplied] if supplied < mission.courses.size() else {}


## Start the next ship's course, or the choice after the last one.
func _begin() -> void:
	gate_at = 0
	hunting = false
	picking = 0.0
	rocks.clear()
	foes.clear()
	_board(ORDER[mini(supplied, ORDER.size() - 1)])
	var c := course()
	if c.is_empty():
		hinted.emit({"t": time, "text": "Which ship will you keep? Fly to it and stop inside its ring."})
		return
	hinted.emit({"t": time, "text": c.hint})
	var n := roundi(c.rocks * (1.0 + level.more))
	for i in n * 12:
		if rocks.size() >= n:
			break
		var at := Vector2(randf_range(60.0, mission.open.x - 60.0), randf_range(60.0, mission.open.y - 60.0))
		var clear := at.distance_to(Vector2(p.x, p.y)) > 230.0 and rocks.all(func(k: Rock) -> bool: return at.distance_to(Vector2(k.x, k.y)) > 95.0)
		if clear and c.gates.all(func(g: Vector2) -> bool: return at.distance_to(g) > 95.0):
			_add_rock(at, randf_range(16.0, 32.0))


## Where a ship waits to be chosen
func parked(i: int) -> Vector2:
	return mission.home + Vector2((i - 1) * 118.0, 0.0)


func _goals(dt: float) -> void:
	super(dt)
	if dead_for > 0.0 or won_for > 0.0:
		return
	var here := Vector2(p.x, p.y)
	var c := course()
	if c.is_empty():
		_choose(here, dt)
		return
	flown += dt
	if gate_at < c.gates.size():
		if here.distance_to(c.gates[gate_at]) < RING:
			gate_at += 1
			score += 250
			sound.emit("good")
			_puff(here.x, here.y, "ring", 0, 0, 60, 0.4)
	elif not hunting:
		hunting = true
		_tell("hunt" + ability, c.hunt)
		var n := roundi(c.targets * (1.0 + level.more))
		for i in n:
			var at: Vector2 = mission.open / 2.0 + Vector2.from_angle(i * TAU / n + 0.4) * randf_range(380.0, 620.0)
			var f := _machine("target", at, i)
			f.look = randf() * TAU
	elif foes.all(func(f: Foe) -> bool: return f.gone):
		_finish_course()


func _finish_course() -> void:
	supplied += 1
	score += 1500
	p.gun = 2
	if level.repair:
		p.hp = HEALTH
	_say(p.x, p.y - 70.0, "Course complete", -14, 1.8, true)
	sound.emit("good")
	_begin()
	p.safe = 2.0
	_save()


func _choose(here: Vector2, dt: float) -> void:
	for i in ORDER.size():
		if here.distance_to(parked(i)) < PICK:
			if ability != ORDER[i]:
				picking = 0.0
				_board(ORDER[i])
			picking += dt / PICK_TIME
			if picking >= 1.0:
				picked = ORDER[i]
				note = " You picked the %s, and your Meridian will carry its %s." % [LABELS[i], ["boost", "shield", "drones"][i]]
				_say(here.x, here.y - 70.0, "%s it is!" % LABELS[i], -12, 2.0, true)
				sound.emit("good")
				_win()
			return
	picking = 0.0


func _send(_dt: float) -> void:
	pass


## A practice drone wanders, and hurries away when you come close.
func _think(f: Foe, dt: float) -> void:
	f.age += dt
	f.flash = maxf(0.0, f.flash - dt)
	var here := Vector2(f.x, f.y)
	var off := here - Vector2(p.x, p.y)
	f.look += sin(f.age * 0.9 + f.i) * dt
	var go := Vector2.from_angle(f.look) * 42.0
	if off.length() < 230.0:
		go += off.normalized() * 62.0 * level.pace
	var middle := mission.open / 2.0
	if here.distance_to(middle) > 760.0:
		go = (middle - here).normalized() * 70.0
	var now := Vector2(f.dx, f.dy).lerp(go, minf(1.0, dt * 2.0))
	f.dx = now.x
	f.dy = now.y
	f.x += f.dx * dt
	f.y += f.dy * dt
	f.ang = rotate_toward(f.ang, now.angle() + PI / 2.0, 3.0 * dt)
	if dead_for == 0.0 and _near(f.x, f.y, p.x, p.y, f.r + 8.0):
		if shield > 0.0:
			_kill(f)
		else:
			_hurt("ram")
