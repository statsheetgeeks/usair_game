extends OpenSim
## An open map with one huge flying machine. Fly around it to reach the engines on its rim, then break its core.
##
## Its hull stops bullets, so an engine can only be hit from its own side. The hull turns, and after the first
## engines are gone it sweeps a beam around itself: keep flying the way the beam turns.

const HULL := 178.0        ## its size, as a radius
const ENGINES := 6
const RIM := 158.0         ## how far out the engines are
const BEAM := 560.0        ## the beam's length from the middle
const BEAM_WARN := 1.3
const BEAM_TIME := 3.4
const BEAM_GAP := 8.5

var at := Vector2.ZERO
var ang := 0.0
var spin := 0.0
var beam := 0.0            ## the beam's direction
var beam_left := 0.0       ## seconds it still lasts, counting its warning
var beam_way := 1.0        ## which way it turns
var beam_wait := 0.0
var touched := 0           ## times the beam reached you
var touch_wait := 0.0
var core_open := false
var sent_wait := 0.0
var drift := 0.0


func _init(m: Mission) -> void:
	super(m)


func _set_up(keep: Dictionary) -> void:
	win_wait = 5.5
	drift = keep.get("drift", 0.0)
	at = _path()
	ang = 0.0
	spin = 0.0
	beam_left = 0.0
	beam_wait = 5.0
	touched = keep.get("touched", 0)
	core_open = false
	sent_wait = 8.0
	var down: Array = keep.get("down", [])
	for i in ENGINES:
		var f := _machine("engine", at, i)
		f.wait = 1.0 + i * 0.5
		f.gone = i in down
	foes = foes.filter(func(f: Foe) -> bool: return not f.gone)
	_ride()
	if supplied == ENGINES:
		_open_core()


func _save() -> void:
	super()
	saved.down = range(ENGINES).filter(func(i: int) -> bool: return not foes.any(func(f: Foe) -> bool: return f.type == "engine" and f.i == i and not f.gone))
	saved.touched = touched
	saved.drift = drift


func progress() -> Array[int]:
	return [supplied, ENGINES]


func _path() -> Vector2:
	return mission.open / 2.0 + Vector2(sin(drift * 0.06) * 210.0, sin(drift * 0.12) * 130.0)


func sweeping() -> bool:
	return beam_left > 0.0 and beam_left <= BEAM_TIME


## Keep the engines on its rim.
func _ride() -> void:
	for f in foes:
		if f.type == "engine":
			f.ang = ang + f.i * TAU / ENGINES
			f.x = at.x + sin(f.ang) * RIM
			f.y = at.y - cos(f.ang) * RIM
		elif f.type == "heart":
			f.x = at.x
			f.y = at.y


## The way from its middle to the plane, as an angle
func _side() -> float:
	return (Vector2(p.x, p.y) - at).angle()


func _goals(dt: float) -> void:
	touch_wait -= dt
	if won_for > 0.0 or dead_for > 0.0:
		beam_left = 0.0
		return
	if not core_open:
		drift += dt
		at = _path()
	var way := 1.0 if supplied % 2 == 0 else -1.0
	spin = move_toward(spin, 0.0 if core_open else way * (0.1 + 0.03 * supplied), dt * 0.2)
	ang += spin * dt
	_ride()
	# The hull is solid until its core opens
	var off := Vector2(p.x, p.y) - at
	if not core_open and off.length() < HULL + 24.0:
		var free := at + off.normalized() * (HULL + 24.0)
		_place(free.x, free.y)
	if supplied < 2 or core_open:
		return
	if beam_left > 0.0:
		beam_left -= dt
		if sweeping():
			beam += beam_way * _beam_speed() * dt
			var gap := absf(angle_difference(beam, _side()))
			if off.length() < BEAM and gap * off.length() < 17.0 and touch_wait <= 0.0:
				touch_wait = 1.6
				touched += 1
				_hurt("beam")
		if beam_left <= 0.0:
			beam_wait = BEAM_GAP / level.pace
		return
	beam_wait -= dt
	if beam_wait <= 0.0:
		_tell("beam", "Keep flying the way the beam turns, or back out of its reach.")
		beam_way = -1.0 if beam_way > 0.0 else 1.0
		beam = _side() - beam_way * 0.75   # it starts behind you
		beam_left = BEAM_TIME + BEAM_WARN
		sound.emit("warn")


func _beam_speed() -> float:
	return 0.34 + 0.03 * supplied


func _send(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	sent_wait -= dt * level.pace
	if sent_wait > 0.0:
		return
	sent_wait = mission.roam_gap
	if flyers() >= 3 + supplied / 3:
		return
	var groups: Array = mission.guards[mini(supplied, mission.guards.size() - 1)]
	var g: Dictionary = groups[randi() % groups.size()].duplicate()
	g["from"] = rad_to_deg(_side()) + randf_range(-60.0, 60.0)
	_group(g, Vector2(p.x, p.y))


func _act(f: Foe, dt: float) -> void:
	var here := Vector2(f.x, f.y)
	var you := Vector2(p.x, p.y) - here
	f.look = you.angle() + PI / 2.0
	f.wait -= dt * level.pace
	if won_for > 0.0 or dead_for > 0.0:
		return
	if f.type == "heart":
		f.known = clampf(1.0 - f.wait / 0.5, 0.0, 1.0)
		if f.wait <= 0.0:
			f.volleys += 1
			for i in 3:
				_bullet(f, i * TAU / 3.0 + f.volleys * 0.36, 100.0)
			f.wait = 0.52
		return
	var facing := (here - at).normalized().dot(you.normalized()) > 0.35
	if not facing or you.length() > 420.0:
		f.wait = maxf(f.wait, 0.7)
	f.known = clampf(1.0 - f.wait / 0.5, 0.0, 1.0)
	if f.wait <= 0.0:
		f.volleys = (f.volleys + 1) % 3
		_bullet(f, you.angle(), 125.0)
		f.wait = 0.24 if f.volleys > 0 else 2.6


## The hull stops your bullets before they reach the engines on the far side.
func _in_tower(b: Vector2) -> bool:
	return not core_open and b.distance_to(at) < RIM - 24.0


func _open_core() -> void:
	core_open = true
	beam_left = 0.0
	var f := _machine("heart", at, 0)
	f.wait = 2.2


func _kill(f: Foe) -> void:
	super(f)
	if f.type == "engine":
		supplied += 1
		drops.clear()
		p.gun = mini(MAX_GUN, p.gun + 1)
		if level.repair and supplied % 2 == 0:
			p.hp = HEALTH
		sound.emit("good")
		_boom(f.x, f.y, 2.4)
		if supplied == ENGINES:
			_say(at.x, at.y - 90.0, "It's down! Its core is open", -10, 2.4, true)
			_open_core()
		else:
			_say(f.x, f.y - 46.0, "Engine out, plane repaired" if level.repair and supplied % 2 == 0 else "Engine out", -14, 1.6, true)
		_save()
	elif f.type == "heart":
		_win()
		for i in 7:
			var there := at + Vector2.from_angle(i * 0.9) * (40.0 + 18.0 * i)
			_boom(there.x, there.y, 1.8)
