extends SpaceSim
## The last mission, in two parts. In space, break the guns on the mothership's rim and then its core, with two
## Space Force ships firing beside you. Then follow its landers down to the ground, in the air again, and free
## the infantry they have pinned. The last call for help is the largest lander.

const HULL := 178.0
const RIM := 158.0
const NODES := 4
const LANDERS := 4
const SQUADS: Array[Vector2] = [Vector2(400, 560), Vector2(1520, 620), Vector2(520, 1420), Vector2(1300, 1400)]
const START_DOWN := Vector2(960, 1040)
const FALL := 2.6          ## seconds between the two parts

var at := Vector2.ZERO
var ang := 0.0
var core_open := false
var falling := 0.0         ## counts down while you dive after the landers
var friends: Array[Dictionary] = []   ## the Space Force ships: at, ang, cool
var beams: Array[Dictionary] = []     ## their shots: from, to, age
var sent_wait := 0.0
var freed_squads: Array = []


func _init(m: Mission) -> void:
	super(m)


func _set_up(keep: Dictionary) -> void:
	win_wait = 4.0
	at = mission.open / 2.0
	ang = 0.0
	falling = 0.0
	sent_wait = 7.0
	core_open = false
	rocks.clear()
	beams.clear()
	friends.clear()
	freed_squads = keep.get("freed_squads", [])
	_board(carry, "meridian")
	air = supplied > NODES
	if air:
		_ground(false)
		return
	for i in 2:
		friends.append({"at": at + Vector2(-330 if i == 0 else 330, 250), "ang": 0.0, "cool": 1.0 + i})
	var down: Array = keep.get("down", [])
	for i in NODES:
		var f := _machine("node", at, i)
		f.wait = 1.2 + i * 0.5
		f.gone = i in down
	foes = foes.filter(func(f: Foe) -> bool: return not f.gone)
	_ride()
	if supplied == NODES:
		_open_core()


func _save() -> void:
	super()
	saved.down = range(NODES).filter(func(i: int) -> bool: return not foes.any(func(f: Foe) -> bool: return f.type == "node" and f.i == i and not f.gone))
	saved.freed_squads = freed_squads.duplicate()


func progress() -> Array[int]:
	return [supplied, NODES + 1 + LANDERS]


func _ride() -> void:
	for f in foes:
		if f.type == "node":
			f.ang = ang + f.i * TAU / NODES + 0.4
			f.x = at.x + sin(f.ang) * RIM
			f.y = at.y - cos(f.ang) * RIM


func _open_core() -> void:
	core_open = true
	var f := _machine("mind", at, 0)
	f.wait = 2.2


## Down on the ground, with landers around the squads that aren't free yet
func _ground(fresh: bool) -> void:
	air = true
	ship = "falcata"
	ground = mission.ground_down
	mates.clear()
	friends.clear()
	beams.clear()
	shield = 0.0
	boost = 0.0
	foes.clear()
	fire.clear()
	shots.clear()
	speed = Vector2.ZERO
	if fresh:
		_place(START_DOWN.x, START_DOWN.y)
	cam = _cam_goal()
	for i in 3:
		if i not in freed_squads:
			_add_lander(i)
	if supplied == NODES + 4:
		_last_call()


func _add_lander(i: int) -> void:
	var f := _machine("lander", SQUADS[i] + Vector2(0, -86), i)
	f.wait = 1.5 + i * 0.4


func _last_call() -> void:
	hinted.emit({"t": time, "text": "Any aircraft, this is the infantry. We're pinned down. Help!"})
	var f := _machine("lander", SQUADS[3] + Vector2(0, -96), 3)
	f.hp = roundi(f.hp * 1.9)
	f.max_hp = f.hp
	f.wait = 2.0


func _goals(dt: float) -> void:
	super(dt)
	for b in beams:
		b.age += dt
	beams = beams.filter(func(b: Dictionary) -> bool: return b.age < 0.25)
	if won_for > 0.0 or dead_for > 0.0:
		return
	if falling > 0.0:
		var was := falling
		falling -= dt
		p.safe = 2.0
		if was > FALL / 2.0 and falling <= FALL / 2.0:   # the screen is white now
			_ground(true)
			_save()
		if falling <= 0.0:
			hinted.emit({"t": time, "text": "The landers came down here. Your plane stops when you lift your thumb again."})
		return
	if air:
		return
	ang += 0.09 * dt
	_ride()
	var off := Vector2(p.x, p.y) - at
	if not core_open and off.length() < HULL + 24.0:
		var free := at + off.normalized() * (HULL + 24.0)
		_place(free.x, free.y)
		speed = speed.slide(off.normalized()) + off.normalized() * 40.0
	_step_friends(dt)


## The Space Force ships fire at the closest gun, or at the core.
func _step_friends(dt: float) -> void:
	for s in friends:
		var best: Foe = null
		for f in foes:
			if f.ground and not f.gone and (best == null or s.at.distance_to(Vector2(f.x, f.y)) < s.at.distance_to(Vector2(best.x, best.y))):
				best = f
		if best == null:
			continue
		var to: Vector2 = Vector2(best.x, best.y) - s.at
		s.ang = rotate_toward(s.ang, to.angle() + PI / 2.0, 0.6 * dt)
		s.cool -= dt
		if s.cool <= 0.0:
			s.cool = 2.2
			beams.append({"from": s.at, "to": Vector2(best.x, best.y), "age": 0.0})
			if best.hp > 8:   # they help, but the last hit is yours
				_harm(best, 7)


func _send(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0 or falling > 0.0:
		return
	sent_wait -= dt * level.pace
	if sent_wait > 0.0:
		return
	sent_wait = mission.roam_gap
	if flyers() >= 3:
		return
	var groups: Array = mission.guards[mini(supplied, mission.guards.size() - 1)]
	var g: Dictionary = groups[randi() % groups.size()].duplicate()
	g["from"] = randf_range(0.0, 360.0)
	_group(g, Vector2(p.x, p.y))


func _act(f: Foe, dt: float) -> void:
	var you := Vector2(p.x, p.y) - Vector2(f.x, f.y)
	f.look = rotate_toward(f.look, you.angle() + PI / 2.0, 2.4 * dt)
	if won_for > 0.0 or dead_for > 0.0 or falling > 0.0 or you.length() > 350.0:
		f.wait = maxf(f.wait, 1.0)
		f.known = 0.0
		return
	f.wait -= dt * level.pace
	f.known = clampf(1.0 - f.wait / 0.6, 0.0, 1.0)
	match f.type:
		"node":
			if (Vector2(f.x, f.y) - at).dot(you) <= 0.0:   # you are on the other side of the hull
				f.wait = maxf(f.wait, 0.7)
			elif f.wait <= 0.0:
				f.volleys = (f.volleys + 1) % 3
				_bullet(f, you.angle(), 120.0)
				f.wait = 0.26 if f.volleys > 0 else 2.8
		"mind":
			if f.wait <= 0.0:
				f.volleys += 1
				for i in 3:
					_bullet(f, i * TAU / 3.0 - f.volleys * 0.36, 100.0)
				f.wait = 0.62
		"lander":
			if f.wait <= 0.0:
				if f.i == 3:   # the largest one fires all around
					f.volleys += 1
					for i in 9:
						_bullet(f, i * TAU / 9.0 + f.volleys * 0.33, 98.0)
					f.wait = 1.9
				else:
					f.volleys = (f.volleys + 1) % 3
					for side: float in [-0.12, 0.12]:
						_bullet(f, f.look - PI / 2.0 + side, 115.0)
					f.wait = 0.3 if f.volleys > 0 else 3.0


func _in_tower(b: Vector2) -> bool:
	return not air and not core_open and b.distance_to(at) < RIM - 24.0 or super(b)


func _kill(f: Foe) -> void:
	super(f)
	if not f.ground:
		return
	drops.clear()
	supplied += 1
	sound.emit("good")
	if level.repair and supplied % 2 == 0 or f.type == "mind" and level.repair:
		p.hp = HEALTH
	match f.type:
		"node":
			p.gun = mini(MAX_GUN, p.gun + 1)
			if supplied == NODES:
				_say(at.x, at.y - 90.0, "Its core is open!", -10, 2.2, true)
				_open_core()
			else:
				_say(f.x, f.y - 46.0, "Gun destroyed", -14, 1.6, true)
			_save()
		"mind":
			falling = FALL
			fire.clear()
			for i in 7:
				var there := at + Vector2.from_angle(i * 0.9) * (40.0 + 18.0 * i)
				_boom(there.x, there.y, 1.8)
			for o in foes:
				o.gone = true
			hinted.emit({"t": time, "text": "The mothership is gone, but its landers got away. Follow them down!"})
		"lander":
			freed_squads.append(f.i)
			_say(f.x, f.y - 50.0, "Squad freed", -14, 1.8, true)
			_save()
			if f.i == 3:
				_win()
			elif supplied == NODES + 4:
				_last_call()
