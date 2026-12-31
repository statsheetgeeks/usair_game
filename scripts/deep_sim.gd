class_name DeepSim extends Sim
## The rules of a mission flown from behind the plane, with real depth. Only for missions that set `deep`.
## Like sim.gd it draws nothing: deep_view.gd shows it in 3D and deep_hud.gd draws the sights over it.
##
## Lengths are in meters. x is right of the middle of the canyon, y is up from its floor, and z is how far
## ahead of the plane something is. The plane is always at z = 0, and the canyon moves toward it.

const AHEAD := 330.0           ## how far ahead things appear
const RIM := 42.0              ## the height of the canyon's edge. Radar sees a plane above it
const TOP := 58.0
const FLOOR := 3.0
const GAIN := 0.062            ## meters flown for each unit a finger slides
const PLANE := 1.0             ## how wide the plane is when rocks and bullets are checked: smaller than it looks
const BOLT_SPEED := 74.0
const TRACER_SPEED := 270.0
const GUN_RANGE := 135.0
const LOCK_RANGE := 155.0
const LOCKS := 4               ## the most missiles that can be ready
const RELOAD := 1.5            ## seconds to load another
const MISSILE_DAMAGE := 12
const SEEN_TIME := 1.7         ## seconds above the rim before radar has you
const SLABS := [[-2.0, 15.0], [15.0, 60.0]]   ## the low and high beams of the last machine
const POINTS := {"wasp": 100, "lancer": 150, "turret": 150, "relay": 400, "seeker": 50, "pod": 1000, "core": 3000}
const HP := {"wasp": 8, "lancer": 13, "turret": 14, "relay": 30, "seeker": 1, "pod": 120, "core": 280}
const SIZE := {"wasp": 2.9, "lancer": 2.8, "turret": 3.6, "relay": 4.6, "seeker": 1.3, "pod": 3.6, "core": 3.8}

## Anything out there: an enemy, a rock in the way or something to pick up
class Thing:
	var kind := ""
	var x := 0.0
	var y := 0.0
	var z := AHEAD
	var x0 := 0.0
	var y0 := 0.0
	var i := 0
	var hp := 1
	var r := 0.0
	var age := 0.0
	var cool := 0.0
	var flash := 0.0
	var vx := 0.0
	var vy := 0.0
	var aimed := 0.0           ## how long it has been in the ring, 0 to 1
	var locked := false        ## a missile will go to it
	var still := false         ## it stands on the ground
	var behind := false        ## it came from behind you
	var charge := 0.0          ## seconds a charging machine has been aiming
	var parts: Array = []      ## what a rock or laser is made of: [from, to, thickness], seen from the front
	var move := 0.0            ## how far a laser slides up and down
	var passed := false
	var near := false
	var gone := false

## A bullet from an enemy
class Bolt:
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var vx := 0.0
	var vy := 0.0
	var vz := 0.0
	var by := ""
	var gone := false

## One of yours
class Tracer:
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var vx := 0.0
	var vy := 0.0
	var gone := false

class Missile:
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var age := 0.0
	var side := 1.0
	var mark: Thing
	var gone := false

## Fire, smoke, sparks, spray and words, all in the same space as everything else
class Bit:
	var kind := ""
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var vx := 0.0
	var vy := 0.0
	var vz := 0.0
	var r := 1.0
	var age := 0.0
	var life := 0.5
	var text := ""

var dist := 0.0            ## how far the plane has flown
var at := Vector2.ZERO     ## where the plane is, across and up
var to := Vector2.ZERO     ## where the finger has sent it
var vel := Vector2.ZERO
var things: Array[Thing] = []
var bolts: Array[Bolt] = []
var tracers: Array[Tracer] = []
var missiles: Array[Missile] = []
var bits: Array[Bit] = []
var boss: Thing
var pods: Array[Thing] = []
var slab := -1             ## which of SLABS the last machine is about to fill, or -1
var slab_time := 0.0       ## seconds since it was announced
var seen := 0.0            ## how close the radar is to a fix on you, 0 to 1
var ready := float(LOCKS)
var relays := 0
var _turn := 0             ## which attack comes next
var _until := 0.0
var _side := 1.0


func _init(m: Mission) -> void:
	super(m)
	reset()


func _reinforce() -> void:
	super()
	var sent := 0
	var added := 0
	for i in mission.waves.size():
		if mission.waves[i].type in ["wasp", "lancer"]:
			sent += mission.waves[i].get("n", 1)
			extra[i] = roundi(sent * level.more) - added
			added += extra[i]


func reset(cp := 0, keep := {}) -> void:
	super(cp, keep)
	relays = keep.get("relays", 0)
	saved.relays = relays
	dist = time * mission.scroll
	at = Vector2(0, 50.0 if cp == 0 else 22.0)
	to = at
	vel = Vector2.ZERO
	for list: Array in [things, bolts, tracers, missiles, bits, pods]:
		list.clear()
	boss = null
	slab = -1
	seen = 0.0
	ready = LOCKS
	p.safe = 2.0


func _save() -> void:
	super()
	saved.relays = relays


func fly_on() -> void:
	super()
	bolts.clear()
	seen = 0.0
	if slab >= 0:
		slab = -1
		_until = 2.0
	for t in things:
		if t.kind == "seeker":
			t.gone = true
	at.y = maxf(at.y, 14.0)
	to = at


func progress() -> Array[int]:
	return [relays, mission.count("relay")]


## The canyon at a distance from the start: half its width, how sharply it turns and how steeply it climbs
func course(d: float) -> Vector3:
	var t := d / mission.scroll
	var keys: Array = mission.course
	for i in range(1, keys.size()):
		if t < keys[i][0]:
			var k := smoothstep(keys[i - 1][0], keys[i][0], t)
			return Vector3(lerpf(keys[i - 1][1], keys[i][1], k), lerpf(keys[i - 1][2], keys[i][2], k), lerpf(keys[i - 1][3], keys[i][3], k))
	return Vector3(keys[-1][1], keys[-1][2], keys[-1][3])


func drag(by: Vector2) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	var k: float = GAIN * tune.handling * mission.handling
	_send(to + Vector2(by.x, -by.y) * k)


## Keep the plane between the walls, or clear of the ground when it is over the top of them
func _send(where: Vector2) -> void:
	var half := course(dist).x
	var wall := half - 3.0
	where.x = clampf(where.x, -half - 6.0, half + 6.0)
	where.y = clampf(where.y, FLOOR, TOP)
	if at.y < RIM + 3.0:
		where.x = clampf(where.x, -wall, wall)
	elif absf(at.x) > wall:
		where.y = maxf(where.y, RIM + 3.5)
	to = where


func press(down: bool) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		action = false
		return
	if down and not action:
		_launch_missiles()
	action = down


func step(dt: float) -> void:
	if freeze > 0.0:
		freeze -= dt
		return
	elapsed += dt
	if boss == null:
		time += dt
	ground_speed = mission.scroll
	dist += ground_speed * dt
	scroll = dist
	shake *= 0.88
	p.safe -= dt
	_checkpoints()
	while next_wave < mission.waves.size() and mission.waves[next_wave].t <= time:
		var w := mission.waves[next_wave]
		for i: int in w.get("n", 1) + extra[next_wave]:
			queue.append({"at": elapsed + w.get("gap", 0.0) * i, "i": i, "wave": w})
		next_wave += 1
	for q in queue:
		if q.at <= elapsed:
			_appear(q.wave, q.i)
	queue = queue.filter(func(q: Dictionary) -> bool: return q.at > elapsed)
	if next_hint < mission.hints.size() and time >= mission.hints[next_hint].t:
		next_hint += 1
		hinted.emit(mission.hints[next_hint - 1])

	if dead_for == 0.0:
		_steer(dt)
		if won_for == 0.0:
			_track(dt)
			_watch(dt)
	for t in things:
		_step_thing(t, dt)
	if boss:
		_step_boss(dt)
	_step_bolts(dt)
	_step_tracers(dt)
	_step_missiles(dt)
	for b in bits:
		b.age += dt
		b.x += b.vx * dt
		b.y += b.vy * dt
		b.z += b.vz * dt
	for e in fx:
		e.age += dt
	var live := func(o: Variant) -> bool: return not o.gone
	things = things.filter(live)
	bolts = bolts.filter(live)
	tracers = tracers.filter(live)
	missiles = missiles.filter(live)
	bits = bits.filter(func(b: Bit) -> bool: return b.age < b.life and b.z > -30.0)
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)

	if dead_for > 0.0:
		dead_for += dt
		if dead_for > 1.3:
			tries += 1
			lost.emit(_worst())
	if won_for > 0.0:
		won_for += dt
		if won_for > 4.5:
			won.emit()


func _steer(dt: float) -> void:
	if won_for > 0.0:   # up and out of the canyon
		to = Vector2(at.x * 0.98, minf(TOP + 30.0, 14.0 + maxf(0.0, won_for - 0.8) * 26.0 + at.y * 0.35))
	else:
		_send(to + Vector2(steer.x, -steer.y) * 27.0 * dt)
	var before := at
	at += ((to - at) * minf(1.0, dt * 11.0)).limit_length(62.0 * dt)
	vel = vel.lerp((at - before) / dt, minf(1.0, dt * 10.0))
	p.bank = clampf(vel.x / 26.0, -1.0, 1.0)
	if at.y < 6.0 and won_for == 0.0 and randf() < 0.5:   # spray off the river
		_bit("spray", at.x + randf_range(-1.2, 1.2), 0.8, -2.0, randf_range(-3, 3), randf_range(3, 8), -40.0, randf_range(0.3, 0.7), 0.5)


# ---- Your guns and missiles

## Where the middle of the ring points, z meters ahead
func sight(_z: float) -> Vector2:
	return at


## How far a target is from the middle of the ring: 1 is at its edge, and less is inside.
func off_sight(t: Thing, reach: float) -> float:
	return (Vector2(t.x, t.y) - sight(t.z)).length() / (t.z * reach + t.r + 1.5)


func _can_hit(t: Thing) -> bool:
	return HP.has(t.kind) and not t.gone and not (t.kind == "core" and not pods.is_empty())


func _track(dt: float) -> void:
	ready = minf(LOCKS, ready + dt / RELOAD)
	var taken := 0
	for t in things:
		if t.locked:
			if t.z < 6.0 or off_sight(t, 0.3) > 1.0 or not _can_hit(t):
				t.locked = false
				t.aimed = 0.0
			else:
				taken += 1
	var best: Thing
	for t in things:
		if not _can_hit(t) or t.z < 6.0:
			continue
		var off := off_sight(t, 0.13)
		if not t.locked and t.z < LOCK_RANGE and t.kind != "seeker":
			t.aimed = clampf(t.aimed + (dt / 0.22 if off < 1.0 else -dt / 0.5), 0.0, 1.0)
			if t.aimed >= 1.0 and taken < int(ready):
				t.locked = true
				taken += 1
				sound.emit("order")
		if t.z < GUN_RANGE and off_sight(t, 0.085) < 1.0 and (best == null or off < off_sight(best, 0.13)):
			best = t
	p.cool -= dt
	p.muzzle = maxf(0.0, p.muzzle - dt)
	if p.cool > 0.0:
		return
	p.cool = 1.0 / tune.fire
	p.muzzle = 0.04
	sound.emit("gun")
	var aim := sight(100.0)
	var far := 100.0
	var going := Vector2.ZERO
	if best:   # the guns turn a little to help, because a thumb is not precise
		aim = Vector2(best.x, best.y)
		far = best.z
		going = Vector2(best.vx, best.vy)
	var flight := far / TRACER_SPEED
	for i in p.gun + 1:
		var s := Tracer.new()
		s.x = at.x + (i - p.gun / 2.0) * 1.5
		s.y = at.y - 0.2
		s.z = 2.0
		var land := aim + going * flight + Vector2((i - p.gun / 2.0) * 0.8, 0)
		s.vx = (land.x - s.x) / flight
		s.vy = (land.y - s.y) / flight
		tracers.append(s)


func _launch_missiles() -> void:
	var sent := 0
	for t in things:
		if t.locked and ready >= 1.0:
			t.locked = false
			t.aimed = 0.0
			ready -= 1.0
			var m := Missile.new()
			_side = -_side
			m.side = _side
			m.x = at.x + _side * 1.4
			m.y = at.y - 0.4
			m.z = 1.0
			m.mark = t
			missiles.append(m)
			sent += 1
	if sent:
		sound.emit("drop")
	else:
		_say(W / 2, height * 0.3, "Loading missiles" if ready < 1.0 else "Hold a target in the ring first", 0.0, 1.0, true)


func _step_missiles(dt: float) -> void:
	for m in missiles:
		m.age += dt
		if m.mark.gone:
			m.gone = true
			_flash(m.x, m.y, m.z, 0.5)
			continue
		# It swings out to the side first, then homes in
		var left := m.mark.z - m.z
		var speed := minf(230.0, 60.0 + m.age * 340.0)
		var t := maxf(0.03, left / speed)
		var out := maxf(0.0, 0.28 - m.age) * 90.0
		m.x += ((m.mark.x - m.x) / t * smoothstep(0.1, 0.5, m.age) + m.side * out) * dt
		m.y += ((m.mark.y - m.y) / t * smoothstep(0.1, 0.5, m.age) + out * 0.35) * dt
		m.z += speed * dt
		_bit("trail", m.x, m.y, m.z, 0, 0, -ground_speed, 0.5, 0.55)
		if m.z >= m.mark.z - 2.0 or m.age > 3.0:
			m.gone = true
			_flash(m.mark.x, m.mark.y, m.mark.z, 1.0)
			_damage(m.mark, MISSILE_DAMAGE)


func _step_tracers(dt: float) -> void:
	for s in tracers:
		var before := s.z
		s.x += s.vx * dt
		s.y += s.vy * dt
		s.z += TRACER_SPEED * dt
		if s.z > 230.0:
			s.gone = true
			continue
		for t in things:
			if t.z < before - 1.5 or t.z > s.z + 1.5 or t.gone:
				continue
			if t.parts:
				if t.kind == "rock" and clearance(t, Vector2(s.x, s.y)) < 0.0:
					s.gone = true
					_bit("spark", s.x, s.y, t.z - 3.0, 0, 0, -ground_speed, 0.7, 0.15)
					break
			elif HP.has(t.kind) and Vector2(t.x - s.x, t.y - s.y).length() < t.r + 0.5:
				s.gone = true
				_bit("spark", s.x, s.y, t.z - t.r, 0, 0, 0, 0.8, 0.12)
				if _can_hit(t):
					_damage(t, 1)
				break


func _damage(t: Thing, n: int) -> void:
	if t.gone or not _can_hit(t):
		return
	t.hp -= n
	t.flash = 0.07
	if t.hp > 0:
		sound.emit("hit")
		return
	t.gone = true
	score += POINTS[t.kind]
	_blast(t.x, t.y, t.z, {"wasp": 1.0, "lancer": 1.0, "seeker": 0.6, "turret": 1.3, "relay": 2.0, "pod": 2.6, "core": 5.0}[t.kind])
	_word(t, "+%d" % POINTS[t.kind])
	if t.kind == "relay":
		relays += 1
	if t.kind in ["relay", "turret"] or t.kind == "lancer" and t.i == 0:
		if randf() < level.drops and (t.kind != "turret" or t.i % 2 == 0):
			var c := Thing.new()
			c.kind = "repair" if p.hp < HEALTH else "crate" if p.gun < MAX_GUN else ""
			c.x = t.x
			c.y = maxf(t.y, 8.0)
			c.z = t.z
			c.r = 3.4
			if c.kind and won_for == 0.0:
				things.append(c)
	if t.kind == "pod":
		pods.erase(t)
		_until = maxf(_until, 1.2)
		if pods.is_empty():
			_say(W / 2, height * 0.3, "Its core is open!", 0.0, 1.8, true)
	if t == boss:
		slab = -1
		won_for = 0.01
		bolts.clear()
		for other in things:
			if other.kind in ["wasp", "lancer", "seeker"]:
				other.gone = true
				_blast(other.x, other.y, other.z, 0.8)


# ---- The radar

func _watch(dt: float) -> void:
	if time < mission.radar_from:
		return
	if at.y > RIM + 1.0:
		if seen == 0.0:
			sound.emit("warn")
		seen += dt / SEEN_TIME * level.pace
	else:
		seen = maxf(0.0, seen - dt / 1.2)
	if seen >= 1.0:
		seen = 0.35
		sound.emit("warn")
		var t := _new("seeker", randf_range(-14, 14), TOP, 170.0)
		t.x0 = t.x


# ---- Rocks, enemies and pickups

func _new(kind: String, x: float, y: float, z: float) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.x = x
	t.y = y
	t.x0 = x
	t.y0 = y
	t.z = z
	t.r = SIZE.get(kind, 0.0)
	t.hp = maxi(1, _toughen(kind, HP.get(kind, 1)))
	if kind in ["wasp", "lancer"]:
		t.hp = maxi(1, roundi(t.hp * tune.tough))
	things.append(t)
	return t


func _appear(w: Dictionary, i: int) -> void:
	var half := course(dist + AHEAD).x
	match w.type:
		"arch":   # x and y are the middle of the hole, and r is half its width
			var t := _new("rock", w.x, w.y, AHEAD)
			var r: float = w.r + 3.6
			var line: Array[Vector2] = [Vector2(w.x - r, -3.0)]
			for k in 9:
				var a := PI - PI * k / 8.0
				line.append(Vector2(w.x + cos(a) * r, w.y + sin(a) * r))
			line.append(Vector2(w.x + r, -3.0))
			for k in line.size() - 1:
				t.parts.append([line[k], line[k + 1], 3.6])
			# the shoulders that join it to the walls
			for side: float in [-1.0, 1.0]:
				t.parts.append([Vector2(w.x + side * r, w.y + 1.0), Vector2(side * (half + 6.0), w.y + r * 0.5), 3.4])
		"pillar":
			var t := _new("rock", w.x, 0.0, AHEAD)
			t.parts = [[Vector2(w.x, -4.0), Vector2(w.x + w.get("lean", 0.0), w.get("top", RIM + 4.0)), w.get("r", 3.0)]]
		"bridge":   # a fallen slab from wall to wall
			var t := _new("rock", 0.0, w.y, AHEAD)
			t.parts = [[Vector2(-half - 6.0, w.y + w.get("lean", 0.0)), Vector2(half + 6.0, w.y - w.get("lean", 0.0)), w.get("r", 2.8)]]
		"fin":   # a wall of rock that closes off one side
			var t := _new("rock", w.side * half, 0.0, AHEAD)
			var x: float = w.side * half
			var reach: float = w.reach
			for k in 5:
				var y := -2.0 + k * 10.0
				t.parts.append([Vector2(x + w.side * 6.0, y), Vector2(x - w.side * (reach - 4.0) + w.side * absf(k - 1.5) * 1.2, y + 1.0), 5.4])
		"laser":
			var t := _new("laser", 0.0, w.y, AHEAD)
			t.move = w.get("move", 0.0)
			t.parts = [[Vector2(-half - 3.0, w.y), Vector2(half + 3.0, w.y), 0.55]]
		"wasp":
			var t := _new("wasp", w.get("x", 0.0), w.get("y", 20.0), 270.0)
			t.i = i
			t.behind = w.get("from", "") == "behind"
			if t.behind:
				t.z = -22.0
				t.x = (half - 5.0) * (1.0 if i % 2 else -1.0)
				t.y = at.y + 5.0 + i * 2.0
			t.cool = 1.6 + i * 0.7
		"lancer":
			var t := _new("lancer", w.get("x", 0.0) + (i - (w.get("n", 1) - 1) / 2.0) * 9.0, w.get("y", 22.0), 280.0)
			t.i = i
			t.cool = 0.4 + i * 0.9
		"turret", "relay":
			var t := _new(w.type, w.x, w.get("y", 0.0) + (3.0 if w.type == "turret" else 7.0), AHEAD)
			t.still = true
			t.i = next_wave
			t.cool = 1.0
		"boss":
			boss = _new("core", 0.0, 24.0, 330.0)
			boss.hp = roundi(boss.hp * tune.tough)
			for side: Vector2 in [Vector2(-10.5, -1), Vector2(10.5, -1), Vector2(0, 9.5)]:
				var t := _new("pod", side.x, side.y, 330.0)
				t.x0 = side.x
				t.y0 = side.y
				t.hp = roundi(t.hp * tune.tough)
				pods.append(t)
			_until = 5.0
			_turn = 0


## How far a spot is from touching a rock or a laser. Below 0 is inside it.
func clearance(t: Thing, spot: Vector2) -> float:
	var least := INF
	for part: Array in t.parts:
		var a: Vector2 = part[0]
		var b: Vector2 = part[1]
		if t.move:
			a.y += t.y - t.y0
			b.y += t.y - t.y0
		least = minf(least, Geometry2D.get_closest_point_to_segment(spot, a, b).distance_to(spot) - part[2])
	return least


func _step_thing(t: Thing, dt: float) -> void:
	t.age += dt
	t.flash = maxf(0.0, t.flash - dt)
	var before := Vector3(t.x, t.y, t.z)
	match t.kind:
		"rock", "laser", "crate", "repair", "turret", "relay":
			t.z -= ground_speed * (0.62 if t.kind in ["crate", "repair"] else 1.0) * dt
			if t.move:
				t.y = t.y0 + sin(t.age * 1.5) * t.move
		"wasp":
			_fly_wasp(t, dt)
		"lancer":
			_fly_lancer(t, dt)
		"seeker":
			t.z -= 82.0 * dt
			var turn := 15.0 * dt * (1.0 if at.y > RIM - 6.0 else 0.35)   # it loses you below the rim
			t.x = move_toward(t.x, at.x, turn)
			t.y = move_toward(t.y, at.y, turn)
			_bit("trail", t.x, t.y, t.z + 2.0, 0, 0, -20.0, 0.8, 0.9)
	if t.kind in ["core", "pod"]:
		return   # _step_boss moves these
	if t.kind in ["wasp", "lancer"]:
		t.vx = (t.x - before.x) / dt
		t.vy = (t.y - before.y) / dt
	if t.kind == "turret" and t.z < 235.0 and t.z > 38.0:
		_try_fire(t, dt, 1.7, "canyon_gun")
	_meet(t, before.z)
	if t.z < -34.0 or t.age > 40.0:
		t.gone = true


## What happens as something reaches the plane
func _meet(t: Thing, before: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	if t.parts:
		var deep := 2.6 if t.kind == "rock" else 0.6
		if t.z < deep and before > -deep:
			var room := clearance(t, at) - PLANE
			if room < 0.0:
				if p.safe <= 0.0:
					_flash(at.x, at.y, 1.0, 1.2)
				_hurt("cliff" if t.kind == "rock" else "laser")
				t.near = true   # no bonus for this one
			elif t.z < 0.0 and not t.passed:
				t.passed = true
				if room < 1.8 and not t.near:
					score += 50
					sound.emit("good")
					_say(W / 2, height * 0.3, "Close one! +50", 0.0, 0.9, true)
		return
	if t.z > 1.5 or before < -1.5 or t.behind and t.age < 3.0:
		return
	var gap := (Vector2(t.x, t.y) - at).length()
	if t.kind in ["crate", "repair"]:
		if gap < t.r + PLANE:
			t.gone = true
			sound.emit("good")
			if t.kind == "crate":
				p.gun = mini(MAX_GUN, p.gun + 1)
			else:
				p.hp = mini(HEALTH, p.hp + 1)
			_say(W / 2, height * 0.3, "Wider fire" if t.kind == "crate" else "Repaired", 0.0, 1.0, true)
	elif gap < t.r * 0.7 + PLANE:
		_hurt({"seeker": "seeker", "lancer": "lancer"}.get(t.kind, "ram"))
		if not t.still:
			t.gone = true
			_blast(t.x, t.y, 2.0, 0.8)


func _fly_wasp(t: Thing, dt: float) -> void:
	var half := course(dist).x - 5.0
	var hold := 42.0 + (t.i % 3) * 9.0
	if t.age > 9.0:   # it gives up and climbs away
		t.y += 26.0 * dt * minf(1.0, t.age - 9.0)
		t.z += 50.0 * dt
		if t.y > TOP + 20.0:
			t.gone = true
		return
	t.z = move_toward(t.z, hold, (absf(t.z - hold) * 1.5 + 6.0) * dt)
	var here := Vector2(clampf(t.x0 + sin(t.age * 1.15 + t.i * 1.7) * 9.0, -half, half), clampf(t.y0 + cos(t.age * 0.9 + t.i * 2.1) * 6.0, 5.0, RIM - 2.0))
	var way := Vector2(t.x, t.y).lerp(here, minf(1.0, dt * 2.4))
	t.x = way.x
	t.y = way.y
	if absf(t.z - hold) < 25.0:
		_try_fire(t, dt, 2.5, "wasp")


## It picks a line, shows it, then charges down it.
func _fly_lancer(t: Thing, dt: float) -> void:
	if t.charge < 1.1:
		t.z = move_toward(t.z, 90.0, (absf(t.z - 90.0) * 2.0 + 8.0) * dt)
		t.x = t.x0 + sin(t.age * 1.6 + t.i) * 4.0
		t.y = t.y0 + cos(t.age * 1.3 + t.i) * 3.0
		if absf(t.z - 90.0) > 3.0:
			return
		t.cool -= dt
		if t.cool > 0.0:
			return
		if t.charge == 0.0:
			sound.emit("warn")
		t.charge += dt * level.pace
		if t.charge < 0.75 or t.aimed == -1.0:
			t.x0 = at.x   # while the line is thin it still follows you
			t.y0 = at.y
		t.x = lerpf(t.x, t.x0, 0.05)
	else:
		t.z -= 135.0 * dt
		var k := clampf(1.0 - t.z / 90.0, 0.0, 1.0)
		t.x = lerpf(t.x, t.x0, k * 0.25)
		t.y = lerpf(t.y, t.y0, k * 0.25)
		_bit("fire", t.x, t.y, t.z + 3.0, 0, 0, 30.0, 0.7, 0.25)


func _try_fire(t: Thing, dt: float, every: float, by: String) -> void:
	t.cool -= dt * mission.pace * level.pace
	if t.cool > 0.0 or dead_for > 0.0 or won_for > 0.0:
		return
	t.cool = every * randf_range(0.85, 1.15)
	_bolt(Vector3(t.x, t.y, t.z - t.r), at, by)


## Fire at a spot beside the plane. Slower after being shot down, as in the other missions.
func _bolt(from: Vector3, spot: Vector2, by: String, speed := BOLT_SPEED) -> void:
	var b := Bolt.new()
	b.by = by
	b.x = from.x
	b.y = from.y
	b.z = from.z
	b.vz = speed * tune.shots * mission.bullet_speed * (1.0 - 0.1 * mini(2, tries))
	var time_left := from.z / b.vz
	b.vx = (spot.x - from.x) / time_left
	b.vy = (spot.y - from.y) / time_left
	bolts.append(b)


func _step_bolts(dt: float) -> void:
	for b in bolts:
		var before := b.z
		b.x += b.vx * dt
		b.y += b.vy * dt
		b.z -= b.vz * dt
		if b.z < -20.0:
			b.gone = true
		elif before > 0.0 and b.z <= 0.0 and dead_for == 0.0 and Vector2((b.x - at.x) * 0.8, b.y - at.y).length() < PLANE + 0.35:
			b.gone = true
			_hurt(b.by)
		else:
			for t in things:   # rock stops bullets, so an arch is also cover
				if t.kind == "rock" and before > t.z and b.z <= t.z and t.z > 0.0 and clearance(t, Vector2(b.x, b.y)) < 0.0:
					b.gone = true
					_bit("spark", b.x, b.y, t.z, 0, 0, -ground_speed, 1.0, 0.2)
					break


# ---- The machine at the end of the canyon

func _step_boss(dt: float) -> void:
	if won_for > 0.0:   # it falls away, burning
		boss.y -= 9.0 * won_for * dt
		boss.z += 12.0 * dt
		if boss.y > 0.0 and randf() < 0.3 and won_for < 3.0:
			_blast(boss.x + randf_range(-10, 10), boss.y + randf_range(-5, 7), boss.z - 4.0, randf_range(0.8, 2.2))
		return
	var hurry := 1.0 if pods else 1.35
	boss.z = move_toward(boss.z, 82.0, (absf(boss.z - 82.0) * 1.1 + 3.0) * dt)
	var old := Vector2(boss.x, boss.y)
	boss.x = sin(boss.age * 0.5 * hurry) * 11.0
	boss.y = 21.0 + sin(boss.age * 0.83 * hurry) * 5.0
	boss.vx = (boss.x - old.x) / dt
	boss.vy = (boss.y - old.y) / dt
	for t in pods:
		t.x = boss.x + t.x0
		t.y = boss.y + t.y0
		t.z = boss.z - 1.0
		t.vx = boss.vx
		t.vy = boss.vy
	if dead_for > 0.0:
		return
	if slab >= 0:
		slab_time += dt * level.pace
		if slab_time > 1.7 and slab_time < 2.9 and at.y + PLANE > SLABS[slab][0] and at.y - PLANE < SLABS[slab][1]:
			_hurt("slab")
		if slab_time > 3.0:
			slab = -1
		return
	_until -= dt * level.pace * mission.pace * hurry
	if _until > 0.0:
		return
	var from := Vector3(boss.x, boss.y, boss.z - 5.0)
	match _turn % 5:
		0:   # a flower of bullets around you, with room between the petals
			for k in 9:
				var a := TAU * k / 8.0
				_bolt(from, at + (Vector2(cos(a), sin(a)) * 5.4 if k < 8 else Vector2.ZERO), "guard", 62.0)
			_until = 2.2
		1, 4:   # a flat line: go over or under it
			for k in 9:
				_bolt(from, Vector2(at.x + (k - 4) * 2.7, at.y), "guard", 62.0)
			_until = 1.9
		2:   # it fills the low or the high half of the canyon
			slab = 1 if at.y > SLABS[0][1] else 0
			slab_time = 0.0
			sound.emit("warn")
			_until = 1.6
		3:   # an upright line: slide left or right
			for k in 9:
				_bolt(from, Vector2(at.x, at.y + (k - 4) * 2.7), "guard", 62.0)
			if pods.size() < 3 and things.filter(func(t: Thing) -> bool: return t.kind == "wasp").is_empty():
				for k in 1 + int(level.more * 4.0):
					_appear({"type": "wasp", "x": 0.0, "y": 18.0, "from": "behind"}, k)
			_until = 2.2
	_turn += 1


# ---- Damage and effects

func _hurt(by: String) -> void:
	var before := hits
	super(by)
	fx = fx.filter(func(e: Fx) -> bool: return e.kind == "text")   # the flat effects belong to the other missions
	if hits > before:
		_flash(at.x, at.y, 1.0, 1.0)
		if dead_for > 0.0:
			_blast(at.x, at.y, 0.0, 0.9)
			sound.emit("bigboom")


func _bit(kind: String, x: float, y: float, z: float, vx: float, vy: float, vz: float, r: float, life: float) -> Bit:
	var b := Bit.new()
	b.kind = kind
	b.x = x
	b.y = y
	b.z = z
	b.vx = vx
	b.vy = vy
	b.vz = vz
	b.r = r
	b.life = life
	bits.append(b)
	return b


func _word(t: Thing, text: String) -> void:
	_bit("text", t.x, t.y + t.r, t.z, 0, 4.0, -10.0, 1.0, 0.9).text = text


func _flash(x: float, y: float, z: float, size: float) -> void:
	_bit("flash", x, y, z, 0, 0, 0, 2.2 * size, 0.12)
	for i in 6:
		var a := randf() * TAU
		_bit("spark", x, y, z, cos(a) * 22.0 * size, sin(a) * 22.0 * size, -10.0, 0.35 * size, 0.3)


func _blast(x: float, y: float, z: float, size: float) -> void:
	sound.emit("bigboom" if size > 1.4 else "boom")
	if not calm and z < 60.0:
		shake = maxf(shake, 3.0 * size)
	_bit("flash", x, y, z, 0, 0, -20.0, 5.0 * size, 0.14)
	_bit("ring", x, y, z, 0, 0, -20.0, 7.0 * size, 0.35)
	for i in ceili(9.0 * size):
		var way := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 0.6)) * 6.0 * size
		_bit("smoke" if i % 3 == 0 else "fire", x, y, z, way.x, way.y + 2.0, way.z - 24.0, randf_range(1.0, 2.3) * size, randf_range(0.4, 0.95))
