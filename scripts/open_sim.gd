class_name OpenSim extends Sim
## The rules for missions where the plane flies in every direction over a map that is wider than the screen.
## Everything here is kept apart from sim.gd's own step(), so the other missions fly exactly as before.
##
## Places are measured on the map, not on the screen. cam is the map position of the screen's top left corner.
## "move" is the left thumb and "stick" the right one. The nose (p.aim) follows the right thumb, and without
## it the nose follows the way the plane is going, so the mission can also be flown with one thumb.

const AHEAD := 215.0       ## top speed nose first, in units per second
const SIDEWAYS := 150.0
const BACKWARD := 95.0
const PUSH := 640.0        ## how quickly it speeds up and stops
const TURN := 7.5          ## how fast the nose turns, in radians per second
const NOSE_WAIT := 0.7     ## seconds after the right thumb lifts before the nose follows the plane again
const SIGHT := 430.0       ## the guns fire on their own when an enemy is this close
const HOVER := 135.0       ## how near a crew you must stay while it loads
const LOAD_TIME := 17.0    ## seconds one crew needs to load
const CREW_HP := 14
const MOST := 9            ## enemies on the map at the same time

class Crew extends Pocket:
	var hp := CREW_HP
	var sent := 0          ## how many groups of attackers have come for it
	var left := 0.0        ## seconds since it took off
	var flash := 0.0

var move := Vector2.ZERO
var speed := Vector2.ZERO
var cam := Vector2.ZERO
var crews: Array[Crew] = []
var lazy := 0.0            ## seconds since the right thumb last turned the nose
var roam_wait := 0.0
var told := {}


## The right set of rules for a mission
static func pick(m: Mission) -> Sim:
	return OpenSim.new(m) if m.open != Vector2.ZERO else Sim.new(m)


func _init(m: Mission) -> void:
	super(m)
	reset()


func reset(_cp := 0, keep := {}) -> void:
	super(0, keep)
	next_wave = mission.waves.size()
	next_hint = 0 if keep.is_empty() else mission.hints.size()
	crews.clear()
	pockets.clear()
	var done: Array = keep.get("done", [])
	var at := mission.start
	for w in mission.waves:
		var k := Crew.new()
		k.x = w.x
		k.y = w.y
		if crews.size() < done.size() and done[crews.size()]:
			k.fed = true
			k.left = 99.0
		crews.append(k)
		pockets.append(k)
	if keep.has("at"):
		at = keep.at
	p.x = at.x
	p.y = at.y
	p.aim = 0.0
	p.safe = 2.0
	move = Vector2.ZERO
	speed = Vector2.ZERO
	lazy = 9.0
	roam_wait = 5.0
	cam = _cam_goal()
	_save()


func _save() -> void:
	super()
	saved.done = crews.map(func(k: Crew) -> bool: return k.fed)
	saved.at = Vector2(p.x, p.y)


func progress() -> Array[int]:
	return [supplied, crews.size()]


func drag(_by: Vector2) -> void:
	pass


func press(_down: bool) -> void:
	action = false


func _place(x: float, y: float) -> void:
	p.x = clampf(x, 24.0, mission.open.x - 24.0)
	p.y = clampf(y, 24.0, mission.open.y - 24.0)


## The crew that is loading, or null
func loading() -> Crew:
	for k in crews:
		if not k.fed and k.film > 0.0:
			return k
	return null


## Top speed when flying at this angle from the nose: fastest ahead, slower sideways, slowest backward
static func top_speed(off: float) -> float:
	var c := cos(off)
	return lerpf(SIDEWAYS, AHEAD if c > 0.0 else BACKWARD, c * c)


func step(dt: float) -> void:
	if freeze > 0.0:
		freeze -= dt
		return
	elapsed += dt
	time += dt
	shake *= 0.88
	p.safe -= dt
	if next_hint < mission.hints.size() and time >= mission.hints[next_hint].t:
		next_hint += 1
		hinted.emit(mission.hints[next_hint - 1])
	if dead_for == 0.0:
		_steer(dt)
	_step_crews(dt)
	_send(dt)
	for f in foes:
		_think(f, dt)
	_step_open_shots(dt)
	for d in drops:
		d.y -= 62.0 * dt   # here they stay where they fell
	_step_drops(dt)
	for e in fx:
		e.age += dt
		e.x += e.vx * dt
		e.y += e.vy * dt
	var live := func(o: Variant) -> bool: return not o.gone
	foes = foes.filter(live)
	shots = shots.filter(live)
	fire = fire.filter(live)
	drops = drops.filter(func(d: Drop) -> bool: return not d.gone and d.age < 14.0)
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)
	cam = cam.lerp(_cam_goal(), 1.0 - exp(-4.5 * dt))
	if dead_for > 0.0:
		dead_for += dt
		if dead_for > 1.3:
			tries += 1
			lost.emit(_worst())
	if won_for > 0.0:
		won_for += dt
		if won_for > 2.6:
			won.emit()


func _steer(dt: float) -> void:
	var push := (move + steer).limit_length(1.0)
	lazy = 0.0 if stick != Vector2.ZERO else lazy + dt
	var want := p.aim
	if stick != Vector2.ZERO:
		want = stick.angle() + PI / 2.0
	elif push.length() > 0.2 and lazy > NOSE_WAIT:
		want = push.angle() + PI / 2.0
	p.aim = rotate_toward(p.aim, want, TURN * dt)
	var top := top_speed(angle_difference(p.aim, push.angle() + PI / 2.0)) * mission.handling
	speed = speed.move_toward(push * top, PUSH * dt)
	_place(p.x + speed.x * dt, p.y + speed.y * dt)
	# It leans into sideways movement
	p.bank += (clampf(speed.rotated(-p.aim).x / SIDEWAYS, -1.0, 1.0) - p.bank) * minf(1.0, dt * 8.0)
	p.turn = p.aim
	p.cool -= dt
	p.muzzle -= dt
	if p.cool <= 0.0 and won_for == 0.0 and foes.any(func(f: Foe) -> bool: return _near(f.x, f.y, p.x, p.y, SIGHT)):
		p.cool = 1.0 / tune.fire
		p.muzzle = 0.05
		sound.emit("gun")
		for side: Array in [[4, 0.0], [7, 0.1], [10, 0.21], [14, 0.0]].slice(0, p.gun):
			_shoot(-side[0], -side[1])
			_shoot(side[0], side[1])
	if p.hp <= 1 and randf() < 0.3:
		_puff(p.x, p.y, "smoke", 0, 0, 5, 0.6)


## Keep the plane a little above the middle, because thumbs cover the bottom, and look ahead of the nose.
func _cam_goal() -> Vector2:
	var look := Vector2(p.x, p.y) + Vector2.UP.rotated(p.aim) * 46.0 + speed * 0.22
	var goal := look - Vector2(W / 2, height * 0.44)
	return Vector2(clampf(goal.x, -50.0, mission.open.x - W + 50.0), clampf(goal.y, -120.0, mission.open.y - height + 190.0))


func _step_crews(dt: float) -> void:
	for k in crews:
		k.age += dt
		k.flash = maxf(0.0, k.flash - dt)
		if k.fed:
			k.left += dt
			continue
		if dead_for > 0.0 or won_for > 0.0 or not _near(k.x, k.y, p.x, p.y, HOVER):
			continue
		if k.film == 0.0:
			_tell("load", "Stay inside the ring while they load. Keep your nose on the attackers.")
		k.film += dt / LOAD_TIME
		if k.film < 1.0:
			continue
		k.fed = true
		supplied += 1
		score += 1500
		p.gun = mini(MAX_GUN, p.gun + 1)
		if level.repair:
			p.hp = HEALTH
		_say(k.x, k.y - 60.0, "Crew aboard, plane repaired" if level.repair else "Crew aboard", -14, 1.8, true)
		sound.emit("good")
		_save()
		if supplied == crews.size():
			won_for = 0.01
			fire.clear()
			for f in foes:
				_boom(f.x, f.y, 0.8)
				f.gone = true


func _tell(key: String, text: String) -> void:
	if not told.has(key):
		told[key] = true
		hinted.emit({"t": time, "text": text})


func _hit_crew(k: Crew) -> void:
	k.hp -= 1
	k.flash = 0.08
	sound.emit("hit")
	if k.hp <= 0 and dead_for == 0.0 and won_for == 0.0:
		_boom(k.x, k.y, 2.0)
		_fail("A crew's plane was lost. Turn your nose toward the attackers closest to it, and block their shots.")


# ---- Enemies

## Groups come for a crew while it loads, and a few enemies wander over the map in between.
func _send(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	var k := loading()
	if k:
		var groups: Array = mission.guards[mini(supplied, mission.guards.size() - 1)]
		if k.sent < groups.size() and k.film >= groups[k.sent].at:
			_group(groups[k.sent], k)
			k.sent += 1
	if k and _near(k.x, k.y, p.x, p.y, HOVER * 1.5):
		return
	roam_wait -= dt * level.pace
	if roam_wait <= 0.0:
		roam_wait = mission.roam_gap
		if foes.size() < 3 + supplied:
			_group({"type": "wasp" if supplied == 0 or randf() < 0.6 else "lancer", "n": 1 + mini(1, supplied), "from": rad_to_deg(speed.angle()) + randf_range(-70.0, 70.0)}, null)


## from is the side they come from, in degrees: 0 is right, 90 below, 180 left and 270 above.
func _group(g: Dictionary, k: Crew) -> void:
	owed.group = owed.get("group", 0.5) + (g.n * level.more if g.type != "hive" else 0.0)
	var more := floori(owed.group)
	owed.group -= more
	var around := Vector2(k.x, k.y) if k else Vector2(p.x, p.y)
	for i: int in g.n + more:
		if foes.size() >= MOST:
			return
		var way := deg_to_rad(g.from + (i - (g.n - 1) / 2.0) * 26.0)
		var at := around + Vector2.from_angle(way) * Vector2(290.0, height * 0.5 + 90.0).length() * (0.86 + 0.08 * (i % 3))
		_machine(g.type, at, i)


func _machine(type: String, at: Vector2, i: int) -> Foe:
	var kind: Dictionary = Enemies.KIND[type]
	var f := Foe.new()
	f.type = type
	f.i = i
	f.max_hp = _toughen(type, ceili(kind.hp * tune.tough))
	f.hp = f.max_hp
	f.r = kind.r
	f.x = at.x
	f.y = at.y
	f.look = randf() * TAU
	f.cool = 1.4 + i * 0.4
	foes.append(f)
	return f


func _think(f: Foe, dt: float) -> void:
	f.age += dt
	f.cool -= dt * mission.pace * level.pace
	f.flash = maxf(0.0, f.flash - dt)
	var here := Vector2(f.x, f.y)
	var you := Vector2(p.x, p.y)
	var k := loading()
	var prey := Vector2(k.x, k.y) if k and f.i % 2 == 0 and f.type != "lancer" else you
	var go := Vector2.ZERO
	match f.type:
		"wasp":   # circles its target and shoots
			f.look += dt * (0.8 if f.i % 4 < 2 else -0.8)
			go = (prey + Vector2.from_angle(f.look) * 135.0 - here).limit_length(60.0) / 60.0 * 150.0
			if f.cool <= 0.0 and here.distance_to(prey) < 250.0:
				_bullet(f, (prey - here).angle(), 118.0)
				fire[-1].at_bombers = prey != you
				f.cool = 2.3
		"lancer":   # lines up, then charges straight ahead
			f.wait -= dt
			if f.wait > 0.0 and f.volleys == 1:   # the red line shows where it will go
				f.ang = f.look
			elif f.volleys == 1:
				f.volleys = 2
				f.wait = 0.85
				sound.emit("warn")
			elif f.volleys == 2:
				go = Vector2.UP.rotated(f.look) * 430.0
				if f.wait <= 0.0:
					f.volleys = 0
					f.wait = 1.5
			else:
				var far := here.distance_to(you)
				go = (you - here).normalized() * (150.0 if far > 210.0 else -60.0 if far < 150.0 else 0.0)
				if f.wait <= 0.0 and far < 230.0:
					f.volleys = 1
					f.wait = 0.95 / level.pace
					f.look = (you - here).angle() + PI / 2.0
		"hive":   # slow, and sends out wasps
			go = (prey - here).limit_length(1.0) * (46.0 if here.distance_to(prey) > 190.0 else 0.0)
			if f.cool <= 0.0:
				f.volleys += 1
				f.cool = 2.0
				if f.volleys % 3 == 0 and foes.size() < MOST:
					_machine("wasp", here, f.volleys)
				else:
					for spread: float in [-0.3, 0.0, 0.3]:
						_bullet(f, (you - here).angle() + spread, 112.0)
	var now := Vector2(f.dx, f.dy).lerp(go, minf(1.0, dt * (12.0 if f.type == "lancer" and f.volleys == 2 else 3.0)))
	f.dx = now.x
	f.dy = now.y
	f.x += f.dx * dt
	f.y += f.dy * dt
	if f.type == "wasp":
		f.ang = rotate_toward(f.ang, (prey - here).angle() + PI / 2.0, 5.0 * dt)
	elif f.type == "lancer" and f.volleys == 0:
		f.ang = rotate_toward(f.ang, (you - here).angle() + PI / 2.0, 5.0 * dt)
	for o in foes:   # they don't sit on top of each other
		if o != f and _near(o.x, o.y, f.x, f.y, 34.0):
			var off := (here - Vector2(o.x, o.y)).normalized() * 60.0 * dt
			f.x += off.x
			f.y += off.y
	if dead_for == 0.0 and _near(f.x, f.y, p.x, p.y, f.r + 6.0):
		_hurt("ram")
		if f.type == "wasp" and p.safe > 1.5 and not f.gone:
			_kill(f)
	if here.distance_to(you) > 1100.0:   # left far behind
		f.gone = true


func _kill(f: Foe) -> void:
	super(f)
	downed += 1
	if f.type == "hive" and randf() < maxf(level.drops, 0.25):
		var d := Drop.new()
		d.x = f.x
		d.y = f.y
		d.kind = "repair"
		drops.append(d)


func _step_open_shots(dt: float) -> void:
	for b in shots:
		b.x += b.vx * dt
		b.y += b.vy * dt
		if not _near(b.x, b.y, p.x, p.y, SIGHT + 40.0):
			b.gone = true
			continue
		for f in foes:
			if not f.gone and _near(f.x, f.y, b.x, b.y, f.r + 3.0):
				b.gone = true
				f.hp -= 1
				f.flash = 0.05
				sound.emit("hit")
				_puff(b.x, b.y, "spark", (randf() - 0.5) * 120.0, 60, 6, 0.15)
				if f.hp <= 0:
					_kill(f)
				break
	for b in fire:
		b.x += b.vx * dt
		b.y += b.vy * dt
		if not _near(b.x, b.y, p.x, p.y, 620.0):
			b.gone = true
		elif dead_for == 0.0 and _near(b.x, b.y, p.x, p.y, 13.0):
			b.gone = true
			_hurt(b.by)
		elif b.at_bombers:
			for k in crews:
				if not k.fed and _near(b.x, b.y, k.x, k.y, 26.0):
					b.gone = true
					_hit_crew(k)
