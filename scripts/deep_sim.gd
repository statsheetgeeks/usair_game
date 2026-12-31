class_name DeepSim extends Sim
## The rules of a mission flown from behind the plane, with real depth. Only for missions that set `deep`.
## Like sim.gd it draws nothing: deep_view.gd shows it in 3D and deep_hud.gd draws the sights over it.
##
## Lengths are in meters. x is right, y is up from the sea, and z is how far ahead of the plane something is.
## The plane is always at z = 0, and the sea and the ships move toward it.
##
## Everything here moves by speed times the time since the last step, and main.gd takes one step for every
## picture on the screen. That keeps the movement smooth on phones that show 60, 90 or 120 pictures a second.

const SIDE := 32.0             ## how far the plane can go to each side
const LOW := 3.5
const HIGH := 30.0
const RUN_HEIGHT := 4.5        ## the plane flies this low while the torpedo button is held
const SPEED := Vector2(27.0, 19.0)   ## how fast it goes across and up with the thumb pushed all the way
const PLANE := 1.1             ## how wide the plane is when bullets are checked: smaller than it looks
const BOLT_SPEED := 66.0
const TRACER_SPEED := 230.0
const GUN_RANGE := 160.0
const SIGHTED := 1000.0        ## how far off a carrier appears
const DROP_FROM := 640.0       ## a torpedo can be lined up from this far away
const DROP_TO := 130.0         ## and no nearer than this
const STEADY_TIME := 1.8
const TORPEDO_RUN := 52.0      ## how much faster than the plane a torpedo goes
const SHIP_SPEED := 9.0
const HALF_SHIP := 40.0        ## how far from a carrier's middle a torpedo still reaches her
const POINTS := {"scout": 100, "destroyer": 800}
const HP := {"scout": 4, "destroyer": 30}
const SIZE := {"scout": 2.5, "destroyer": 4.5}
## Where ships can be flown into: half the length across, half along, and the height
const HULLS := {"destroyer": Vector3(3.0, 14.0, 6.0), "carrier": Vector3(46.0, 7.5, 12.5)}

class Thing:
	var kind := ""
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var i := 0
	var hp := 1
	var r := 0.0
	var age := 0.0
	var cool := 0.0
	var vel := Vector3.ZERO        ## how it moves as seen from the plane
	var bank := 0.0
	var path: Curve3D              ## the way an enemy plane flies, seen from yours
	var lasts := 1.0               ## how many seconds that takes
	var hurt := 0.0                ## fades from 1 after a hit
	var sinking := 0.0
	var way := 1.0
	var turning := 0.0             ## seconds since a good run made a carrier turn away
	var passed := false
	var gone := false

class Bolt:
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var by := ""
	var gone := false

class Tracer:
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var gone := false

class Fish:                        ## a torpedo in the water
	var x := 0.0
	var z := 0.0
	var age := 0.0
	var gone := false

## A shell that lands in the sea and throws up a column of water
class Spout:
	var x := 0.0
	var z := 0.0
	var age := 0.0
	var gone := false
	const WARN := 1.0
	const LASTS := 2.4

## Fire, smoke, foam and words
class Bit:
	var kind := ""
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var r := 1.0
	var age := 0.0
	var life := 0.5
	var text := ""

var dist := 0.0
var at := Vector2(0, 14)       ## where the plane is, across and up
var vel := Vector2.ZERO
var push := Vector2.ZERO       ## how the thumb or the keys push, up to 1 long
var things: Array[Thing] = []
var bolts: Array[Bolt] = []
var tracers: Array[Tracer] = []
var fish: Array[Fish] = []
var spouts: Array[Spout] = []
var bits: Array[Bit] = []
var flat_top: Thing            ## the carrier ahead
var _foam := 0.0
var _puffs := 0.0


func _init(m: Mission) -> void:
	super(m)
	reset()


func reset(cp := 0, keep := {}) -> void:
	super(cp, keep)
	dist = scroll
	at = Vector2(0, 14)
	vel = Vector2.ZERO
	push = Vector2.ZERO
	for list: Array in [things, bolts, tracers, fish, spouts, bits]:
		list.clear()
	flat_top = null
	p.safe = 2.0


func fly_on() -> void:
	super()
	bolts.clear()
	spouts.clear()
	at.y = maxf(at.y, 12.0)
	vel = Vector2.ZERO


## Fingers don't drag the plane in these missions. They set stick instead.
func drag(_by: Vector2) -> void:
	pass


func press(down: bool) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		action = false
		return
	if action and not down:
		if p.steady >= 1.0 and in_reach():
			_launch()
		elif not in_reach():
			_tell("Wait for a carrier" if flat_top == null or flat_top.z > DROP_FROM else "Too close. Climb!")
		else:
			_tell("Hold until the lines meet")
	if down and not action:
		p.steady = 0.0
	action = down


func _tell(text: String, life := 1.2) -> void:
	fx = fx.filter(func(e: Fx) -> bool: return e.kind != "text")
	_say(W / 2, 0, text, 0.0, life, true)


## Whether there is a carrier to line up on
func in_reach() -> bool:
	return flat_top != null and flat_top.turning == 0.0 and flat_top.z < DROP_FROM and flat_top.z > DROP_TO


## Whether a torpedo dropped now would reach the carrier: how far from her middle, in ship halves
func aim_error() -> float:
	if flat_top == null:
		return 9.0
	var left := flat_top.z / (ground_speed + TORPEDO_RUN)
	return (at.x - (flat_top.x + flat_top.way * SHIP_SPEED * left)) / HALF_SHIP


func step(dt: float) -> void:
	elapsed += dt
	ground_speed = mission.scroll
	if flat_top == null or flat_top.turning > 0.0:   # each carrier holds the mission until she turns away
		time += dt
	dist += ground_speed * dt
	scroll = dist
	shake *= pow(0.02, dt)
	p.safe -= dt
	_checkpoints()
	while next_wave < mission.waves.size() and mission.waves[next_wave].t <= time:
		var w := mission.waves[next_wave]
		var n: int = w.get("n", 1) + extra[next_wave]
		next_wave += 1
		if w.type == "end":
			won_for = 0.01
			bolts.clear()
			spouts.clear()
			continue
		for i in n:
			queue.append({"at": elapsed + maxf(w.get("gap", 0.0), 0.0) * i, "i": i, "wave": w})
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
			_line_her_up(dt)
			_guns(dt)
	for t in things:
		_step_thing(t, dt)
	_step_bolts(dt)
	_step_tracers(dt)
	_step_fish(dt)
	_step_spouts(dt)
	for b in bits:
		b.age += dt
		b.at += b.vel * dt
	for e in fx:
		e.age += dt
	var live := func(o: Variant) -> bool: return not o.gone
	things = things.filter(live)
	bolts = bolts.filter(live)
	tracers = tracers.filter(live)
	fish = fish.filter(live)
	spouts = spouts.filter(live)
	bits = bits.filter(func(b: Bit) -> bool: return b.age < b.life and b.at.z > -30.0)
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)

	if dead_for > 0.0:
		dead_for += dt
		if dead_for > 1.3:
			tries += 1
			lost.emit(_worst())
	if won_for > 0.0:
		won_for += dt
		if won_for > 3.6:
			won.emit()


## The thumb sets a speed, not a distance: the plane keeps going for as long as it is pushed.
func _steer(dt: float) -> void:
	push = (stick + steer).limit_length(1.0)
	var want: Vector2 = Vector2(push.x, -push.y) * SPEED * (tune.handling / DEFAULTS.handling)
	if won_for > 0.0:   # climb away for home
		want = Vector2(-at.x * 0.3, 5.0)
	elif action:        # a torpedo run is flown low, with a lighter touch from side to side
		want = Vector2(want.x * 0.55, (RUN_HEIGHT - at.y) * 2.6)
	# It slows down as it nears the edges, instead of stopping dead
	want.x = clampf(want.x, minf(0.0, -(at.x + SIDE) * 3.0), maxf(0.0, (SIDE - at.x) * 3.0))
	want.y = clampf(want.y, minf(0.0, -(at.y - LOW) * 3.0), maxf(0.0, (HIGH + maxf(0.0, won_for) * 6.0 - at.y) * 3.0))
	vel += (want - vel) * (1.0 - exp(-7.0 * dt))
	at += vel * dt
	p.bank = clampf(vel.x / SPEED.x, -1.0, 1.0)
	_foam -= dt
	if at.y < 7.0 and _foam <= 0.0:
		_foam = 0.05
		for side: float in [-1.0, 1.0]:
			_bit("foam", Vector3(at.x + side * 1.6, 0.3, -1.0), Vector3(side * 2.5, 1.6, -ground_speed), randf_range(0.4, 0.8), 0.55)


## Torpedo runs are lined up by holding the button and not steering, as in the first Midway.
func _line_her_up(dt: float) -> void:
	if action and in_reach() and absf(vel.x) < 5.0 and at.y < RUN_HEIGHT + 3.0:
		var before := p.steady
		p.steady = minf(1.0, p.steady + dt / STEADY_TIME)
		if before < 1.0 and p.steady >= 1.0:
			sound.emit("order")
	else:
		p.steady = maxf(0.0, p.steady - dt * (1.6 if action else 6.0))


func _launch() -> void:
	var f := Fish.new()
	f.x = at.x
	f.z = 3.0
	fish.append(f)
	p.steady = 0.0
	sound.emit("drop")
	_splash(Vector3(at.x, 0.2, 5.0), 0.8)


func _step_fish(dt: float) -> void:
	for f in fish:
		f.age += dt
		f.z += TORPEDO_RUN * dt
		var foam := int(f.age * 24.0) != int((f.age - dt) * 24.0)
		if foam:
			_bit("wake", Vector3(f.x, 0.25, f.z - 2.0), Vector3(0, 0, -ground_speed), 1.0, 2.2)
		var c := flat_top
		if c == null or c.turning > 0.0:
			if f.z > 700.0:
				f.gone = true
			continue
		if f.z < c.z - 4.0:
			continue
		f.gone = true
		if absf(f.x - c.x) < HALF_SHIP:
			c.turning = 0.01
			runs += 1
			score += 2000
			sound.emit("good")
			_splash(Vector3(f.x, 0.5, c.z - 5.0), 2.2)
			_tell("She has to turn away! +2000", 2.2)
		else:
			wasted += 1
			_tell("Wide. Aim ahead of her", 1.8)


# ---- Your guns

func _can_hit(t: Thing) -> bool:
	return HP.has(t.kind) and not t.gone and t.sinking == 0.0


func _guns(dt: float) -> void:
	p.muzzle = maxf(0.0, p.muzzle - dt)
	p.cool -= dt
	p.rear_cool -= dt
	if p.cool <= 0.0:
		var best: Thing
		var least := 1.0
		for t in things:
			if _can_hit(t) and t.z > 8.0 and t.z < GUN_RANGE:
				var off := (Vector2(t.x, t.y) - at).length() / (t.z * 0.16 + t.r + 1.5)
				if off < least:
					least = off
					best = t
		p.cool = 1.0 / tune.fire
		p.muzzle = 0.05
		sound.emit("gun")
		var aim := Vector3(at.x, at.y, 120.0)
		if best:   # the guns turn a little to help, because a thumb is not precise
			aim = _lead(best)
		for i in p.gun + 1:
			var across := i - p.gun / 2.0
			_tracer(Vector3(at.x + across * 1.1, at.y - 0.2, 3.0), aim + Vector3(across * 0.7, 0, 0))
	# The gunner on top covers the sides and rear
	if p.rear_cool <= 0.0:
		for t in things:
			if t.kind == "scout" and _can_hit(t) and t.z > -18.0 and t.z < 55.0 and absf(t.x - at.x) > t.z * 0.2 + 5.0:
				_tracer(Vector3(at.x, at.y + 0.8, -1.0), _lead(t))
				p.rear_cool = 0.17
				break


func _lead(t: Thing) -> Vector3:
	var where := Vector3(t.x, t.y + (2.5 if t.kind == "destroyer" else 0.0), t.z)
	return where + t.vel * (where.length() / TRACER_SPEED)


func _tracer(from: Vector3, to: Vector3) -> void:
	var s := Tracer.new()
	s.at = from
	s.vel = (to - from).normalized() * TRACER_SPEED
	tracers.append(s)


func _step_tracers(dt: float) -> void:
	for s in tracers:
		var before := s.at
		s.at += s.vel * dt
		if s.at.z > 200.0 or s.at.z < -40.0 or absf(s.at.x) > 150.0:
			s.gone = true
		elif s.at.y < 0.2:
			s.gone = true
			_bit("foam", s.at, Vector3(0, 4, -ground_speed), 0.5, 0.25)
		else:
			for t in things:
				if not _can_hit(t):
					continue
				var where := Vector3(t.x, t.y, t.z)
				if Geometry3D.get_closest_point_to_segment(where, before, s.at).distance_to(where) < t.r + 0.4:
					s.gone = true
					_bit("spark", s.at.lerp(where, 0.4), t.vel, 0.9, 0.12)
					_damage(t, 1)
					break


func _damage(t: Thing, n: int) -> void:
	if not _can_hit(t):
		return
	t.hp -= n
	t.hurt = 1.0
	if t.hp > 0:
		sound.emit("hit")
		return
	score += POINTS[t.kind]
	t.sinking = 0.01
	var here := Vector3(t.x, t.y, t.z)
	_blast(here, 1.0 if t.kind == "scout" else 2.2)
	_bit("text", here + Vector3.UP * 3.0, Vector3(0, 4, 0), 1.0, 0.9).text = "+%d" % POINTS[t.kind]
	if t.kind == "destroyer" and randf() < level.drops:
		var c := _new("repair" if p.hp < HEALTH else "crate", t.x, 11.0, t.z + 25.0)
		c.r = 4.0


# ---- Enemies and pickups

func _new(kind: String, x: float, y: float, z: float) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.x = x
	t.y = y
	t.z = z
	t.r = SIZE.get(kind, 0.0)
	t.hp = maxi(1, _toughen(kind, HP.get(kind, 1)))
	if kind == "scout":
		t.hp = maxi(1, roundi(t.hp * tune.tough))
	things.append(t)
	return t


## The mission file says where things are across a flat screen that is 360 wide. This spreads it over the sea.
func _across(x: float) -> float:
	return (x - 180.0) / 180.0 * 22.0


func _appear(w: Dictionary, i: int) -> void:
	match w.type:
		"destroyer":
			var t := _new("destroyer", _across(w.x) + i * 14.0, 0.0, 720.0)
			t.cool = 1.5
		"carrier":
			flat_top = _new("carrier", 0.0, 0.0, SIGHTED)
			flat_top.way = 1.0 if runs % 2 == 0 else -1.0
			flat_top.x = _across(w.x) - flat_top.way * SHIP_SPEED * 10.0
			flat_top.cool = 2.0
			_tell("Carrier ahead", 2.0)
		"scout":
			_send_zero(w, i)


## Each enemy plane flies one smooth curve past you. The points are across, up and ahead.
func _send_zero(w: Dictionary, i: int) -> void:
	var c := clampf(at.x * 0.6, -14.0, 14.0)
	var points: Array[Vector3] = []
	var lasts := 7.0
	match w.get("move", "vee"):
		"vee":      # head on in formation, then up and over you
			var side := (1.0 if i % 2 else -1.0) * ceilf(i / 2.0)
			var o := Vector3(side * 8.0, absf(side) * 1.6, absf(side) * 13.0)
			points = [Vector3(c * 0.5, 44, 440) + o, Vector3(c, 21, 250) + o, Vector3(c, 13, 130) + o, Vector3(c + side * 5.0, 17, 62) + o, Vector3(c + side * 12.0, 34, 8) + o, Vector3(c + side * 16.0, 58, -40) + o]
			lasts = 8.0
		"dive":     # down from high up, one after another
			var s := 1.0 if i % 2 else -1.0
			points = [Vector3(c + s * 34, 92, 300), Vector3(c + s * 24, 58, 210), Vector3(c + s * 8, 22, 120), Vector3(c + s * 3, 14, 62), Vector3(c + s * 12, 22, 14), Vector3(c + s * 22, 38, -34)]
			lasts = 5.8
		"swoop":    # a line of them weaving from side to side
			points = [Vector3(c - 30, 34, 380), Vector3(c + 16, 24, 250), Vector3(c - 13, 15, 150), Vector3(c + 9, 13, 78), Vector3(c + 20, 24, 22), Vector3(c + 34, 42, -34)]
			lasts = 7.4
		"flankL", "flankR":   # from behind and past your wing, then a turn back across your nose
			var s := 1.0 if w.move == "flankR" else -1.0
			points = [Vector3(at.x + s * 34, 24, -40), Vector3(at.x + s * 21, 17, 6), Vector3(at.x + s * 17, 15, 48), Vector3(at.x + s * 6, 15, 82), Vector3(at.x - s * 16, 20, 88), Vector3(at.x - s * 54, 34, 84), Vector3(at.x - s * 110, 52, 80)]
			lasts = 7.0
		"crossL", "crossR":   # across in front of you
			var s := 1.0 if w.move == "crossR" else -1.0
			points = [Vector3(-s * 130, 40, 190), Vector3(-s * 58, 24, 126), Vector3(-s * 14, 15 + i % 2 * 5, 92), Vector3(s * 24, 17 + i % 2 * 5, 82), Vector3(s * 72, 30, 88), Vector3(s * 140, 52, 110)]
			lasts = 6.4
	var t := _new("scout", points[0].x, points[0].y, points[0].z)
	t.i = i
	t.lasts = lasts
	t.cool = randf_range(1.6, 2.6)
	t.path = Curve3D.new()
	t.path.bake_interval = 2.0
	for k in points.size():
		var way := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]) / 6.0
		t.path.add_point(points[k], -way, way)


func _step_thing(t: Thing, dt: float) -> void:
	t.age += dt
	t.hurt = maxf(0.0, t.hurt - dt * 5.0)
	var before := t.z
	match t.kind:
		"scout":
			_fly_zero(t, dt)
		"destroyer":
			t.vel = Vector3(0, 0, -ground_speed - 3.0)
			t.z += t.vel.z * dt
			if t.sinking > 0.0:
				t.sinking += dt
				t.y -= 1.6 * dt
				if _tick(t, dt, 9.0):
					_bit("smoke", Vector3(t.x, 4.0, t.z + randf_range(-6, 6)), Vector3(0, 7, -ground_speed), randf_range(1.6, 2.8), 1.0)
			else:
				_ship_fires(t, dt, 1.7, 420.0)
			_ram(t, before)
		"carrier":
			_step_carrier_ship(t, dt)
			_ram(t, before)
		"crate", "repair":
			t.vel = Vector3(0, 0, -34.0)
			t.z -= 34.0 * dt
			if before > 0.0 and t.z <= 0.0 and dead_for == 0.0 and Vector2(t.x, t.y).distance_to(at) < t.r + PLANE:
				t.gone = true
				sound.emit("good")
				if t.kind == "crate":
					p.gun = mini(MAX_GUN, p.gun + 1)
				else:
					p.hp = mini(HEALTH, p.hp + 1)
				_tell("Wider fire" if t.kind == "crate" else "Repaired")
	if t.z < -45.0:
		t.gone = true


## True about this many times a second, no matter how long the steps are
func _tick(t: Thing, dt: float, times: float) -> bool:
	return int(t.age * times) != int((t.age - dt) * times)


func _fly_zero(t: Thing, dt: float) -> void:
	var here := Vector3(t.x, t.y, t.z)
	if t.sinking > 0.0:   # shot down: it falls into the sea, trailing smoke
		t.sinking += dt
		t.vel.y -= 26.0 * dt
		t.vel.z += (-ground_speed * 0.7 - t.vel.z) * dt
		here += t.vel * dt
		t.bank += 3.0 * dt * (1.0 if t.i % 2 else -1.0)
		if _tick(t, dt, 26.0):
			_bit("fire" if randf() < 0.4 else "smoke", here, Vector3(0, 2, -ground_speed * 0.8), randf_range(0.7, 1.3), 0.7)
		if here.y < 0.0:
			t.gone = true
			_splash(here, 1.4)
	else:
		var part := t.age / t.lasts
		if part >= 1.0:
			t.gone = true
			return
		var on := t.path.sample_baked(part * t.path.get_baked_length(), true)
		var new := (on - here) / dt if dt > 0.0 else t.vel
		# It leans into its turns. This follows the curve slowly, so that it never snaps over
		var lean := clampf((new.x - t.vel.x) / maxf(dt, 0.001) / 60.0, -1.1, 1.1) if t.age > dt * 2.0 else 0.0
		t.bank += (lean - t.bank) * (1.0 - exp(-3.5 * dt))
		t.vel = new
		here = on
		t.cool -= dt * mission.pace * level.pace
		if t.cool <= 0.0 and t.z > 45.0 and t.z < 230.0:
			t.cool = 2.0 * randf_range(0.9, 1.2)
			_bolt(here, _spot_near(), "scout")
	t.x = here.x
	t.y = here.y
	t.z = here.z
	if t.sinking == 0.0 and dead_for == 0.0 and won_for == 0.0 and here.distance_to(Vector3(at.x, at.y, 0)) < 2.6:
		_hurt("ram")
		_damage(t, 99)


## Where gunners aim. During a torpedo run many shots go wide, because the plane can't dodge.
func _spot_near() -> Vector2:
	if p.steady > 0.05 and randf() < 0.65:
		return at + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 5.0)
	return at


func _ship_fires(t: Thing, dt: float, every: float, far: float) -> void:
	if dead_for > 0.0 or won_for > 0.0 or t.z > far or t.z < 60.0:
		return
	t.cool -= dt * mission.pace * level.pace
	if t.cool > 0.0:
		return
	t.cool = every * randf_range(0.85, 1.15)
	t.i += 1
	if t.i % 2 == 0:   # the big guns fire at the sea in front of you
		var s := Spout.new()
		s.x = at.x + vel.x * 0.8
		if p.steady > 0.0 or action:
			s.x = at.x + (6.5 if randf() < 0.5 else -6.5)
		s.z = ground_speed * 1.75
		spouts.append(s)
	else:
		_bolt(Vector3(t.x + randf_range(-0.6, 0.6) * HULLS[t.kind].x, 6.0, t.z - 4.0), _spot_near(), t.kind)


func _step_carrier_ship(t: Thing, dt: float) -> void:
	if t.turning > 0.0:
		t.turning += dt
		var k := minf(1.0, t.turning / 2.0)
		t.vel = Vector3(t.way * (SHIP_SPEED + 9.0 * k), 0, -ground_speed + 14.0 * k)
	else:
		t.vel = Vector3(t.way * SHIP_SPEED, 0, -ground_speed)
		_ship_fires(t, dt, 1.25, 640.0)
	t.x += t.vel.x * dt
	t.z += t.vel.z * dt
	if t.z < -30.0:
		t.gone = true
		if t == flat_top:
			flat_top = null
			if t.turning == 0.0 and won_for == 0.0:   # she got past, so there is another try
				flat_top = _new("carrier", 0.0, 0.0, SIGHTED)
				flat_top.way = -t.way
				flat_top.x = clampf(at.x, -12.0, 12.0) - flat_top.way * SHIP_SPEED * 10.0
				flat_top.cool = 2.0
				_tell("Come around and line up again", 2.2)


## Flying into a ship
func _ram(t: Thing, before: float) -> void:
	var hull: Vector3 = HULLS[t.kind]
	if t.passed or dead_for > 0.0 or won_for > 0.0 or t.z > hull.y or before < -hull.y:
		return
	var half := hull.x * (0.5 if t.turning > 1.0 else 1.0)
	if absf(at.x - t.x) < half + 0.8 and at.y < hull.z + t.y + 0.5:
		t.passed = true
		_hurt("ship")
		at.y = maxf(at.y, 6.0)
		vel.y = maxf(vel.y, 14.0)   # it bounces up, clear of the deck


## Whether a ship is close ahead and the plane is too low to clear it
func must_climb() -> bool:
	for t in things:
		if t.kind in HULLS and t.sinking < 1.0 and t.z > 0.0 and t.z < ground_speed * 2.1:
			if absf(at.x - t.x - t.vel.x * t.z / ground_speed) < HULLS[t.kind].x * (0.5 if t.turning > 1.0 else 1.0) + 1.5 and at.y < HULLS[t.kind].z + 1.5:
				return true
	return false


func _bolt(from: Vector3, spot: Vector2, by: String) -> void:
	var b := Bolt.new()
	b.by = by
	b.at = from
	var speed: float = BOLT_SPEED * tune.shots * mission.bullet_speed * (1.0 - 0.1 * mini(2, tries)) + ground_speed * 0.35
	b.vel = (Vector3(spot.x, spot.y, 0) - from) / (from.z / speed)
	bolts.append(b)


func _step_bolts(dt: float) -> void:
	for b in bolts:
		var before := b.at
		b.at += b.vel * dt
		if b.at.z < -25.0 or b.at.y < 0.0:
			b.gone = true
		elif before.z > 0.0 and b.at.z <= 0.0 and dead_for == 0.0:
			var cross := before.lerp(b.at, before.z / (before.z - b.at.z))
			if Vector2((cross.x - at.x) * 0.75, cross.y - at.y).length() < PLANE + 0.3:
				b.gone = true
				_hurt(b.by)


func _step_spouts(dt: float) -> void:
	for s in spouts:
		var before := s.z
		s.age += dt
		s.z -= ground_speed * dt
		if s.age >= Spout.WARN and s.age - dt < Spout.WARN:
			sound.emit("boom")
		if s.z < -30.0 or s.age > Spout.LASTS:
			s.gone = true
		elif before > 0.0 and s.z <= 0.0 and s.age > Spout.WARN and absf(s.x - at.x) < 2.3 and at.y < 14.0:
			_hurt("spout")


# ---- Damage and effects

func _hurt(by: String) -> void:
	super(by)
	freeze = 0.0    # stopping for a moment looks like a stutter from this close
	shake = minf(shake, 3.0)
	fx = fx.filter(func(e: Fx) -> bool: return e.kind == "text")   # the flat effects belong to the other missions
	if dead_for > 0.0:
		_blast(Vector3(at.x, at.y, 2.0), 0.9)


func _bit(kind: String, where: Vector3, going: Vector3, r: float, life: float) -> Bit:
	var b := Bit.new()
	b.kind = kind
	b.at = where
	b.vel = going
	b.r = r
	b.life = life
	bits.append(b)
	return b


func _splash(where: Vector3, size: float) -> void:
	for i in ceili(6.0 * size):
		_bit("foam", where + Vector3(randf_range(-1, 1) * size, 0.2, 0), Vector3(randf_range(-4, 4), randf_range(6, 13), 0) * size + Vector3(0, 0, -ground_speed), randf_range(0.6, 1.2) * size, randf_range(0.4, 0.8))


func _blast(where: Vector3, size: float) -> void:
	sound.emit("bigboom" if size > 1.4 else "boom")
	_bit("flash", where, Vector3(0, 0, -20), 3.6 * size, 0.14)
	for i in ceili(8.0 * size):
		var way := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 0.6)) * 6.0 * size
		_bit("smoke" if i % 3 == 0 else "fire", where, way + Vector3(0, 2, -24), randf_range(1.0, 2.1) * size, randf_range(0.4, 0.9))
