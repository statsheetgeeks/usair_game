class_name TestPilot extends RefCounted
## A computer pilot for the tests. It knows every mission's special job, but it doesn't dodge.

## Where the plane should go next. This also works the extra button and the wingman.
static func plan(sim: Sim, ticks: int) -> Vector2:
	var m := sim.mission
	var to := Vector2(180.0 + 140.0 * sin(ticks * 0.0117), sim.height * 0.8)
	for f in sim.foes:
		if f.guarded:
			to = Vector2(f.x, f.y + 130.0)
	if m.supplies:
		to = _supplies(sim, to)
	if m.wingman:
		to = _bombers(sim, to)
	if m.ammo:
		to = _ships(sim, to)
	if m.torpedoes:
		to = _torpedo(sim, to)
	if m.careful:
		to = _marines(sim, to)
	if m.turrets:
		to = _turrets(sim, to)
	if m.roam:
		to = _escort(sim, to)
	if m.orbit:
		return _gunship(sim)
	if m.radar and m.stealth:
		to = _around_beams(sim, to)
	if m.grid:
		return _calls(sim, to)
	if m.drones > 0:
		_drones(sim)
	if m.share:
		to = _mark(sim, to)
	if m.bombs:
		to = _bombs(sim, to)
	if sim.tanker:
		return Vector2(sim.tanker.x, sim.tanker.y + Sim.TANKER_BACK)
	if m.goal == "ships" and m.ammo == 0:
		to = _divers(sim, to)
	if m.goal == "loads":
		to = _airlift(sim)
	elif m.cargo:
		to = _cargo(sim, to)
	if m.camera:
		to = _photos(sim, to)
	if m.throttle:
		to = _speed(sim, to)
	if m.goal == "line":
		to = _line(sim, to)
	if m.brakes:
		to = _migs(sim, to)
	if m.missiles == "shrike":
		to = _weasel(sim, to)
	if m.identify:
		to = _identify(sim, to)
	if m.missiles == "maverick":
		to = _armor(sim, to)
	if m.missiles in ["sparrow", "maverick"] and not (m.identify and (sim.p.prey == null or sim.p.prey.friend or sim.p.prey.known < 1.0)) and sim.p.lock >= 1.0 and sim.p.bomb_wait <= 0.0:
		sim.press(true)
		sim.press(false)
	if m.helicopters:
		to = _lead_in(sim, to)
	if m.chaff:
		to = _chaff(sim)
	return _dodge(sim, to)


## On an open map: go to the nearest crew, circle it, and point the nose at the closest enemy.
static func roam(s: OpenSim) -> void:
	var here := Vector2(s.p.x, s.p.y)
	match s.mission.rules:
		"siege":
			_attack(s, here)
			return
		"bases":
			_two_bases(s, here)
			return
		"giant":
			_circle(s, here)
			return
		"contact":
			_guard(s, here, s.mission.home)
			return
		"moon":
			_moon(s, here)
			return
		"team":
			_team(s, here)
			return
		"training":
			_train(s, here)
			return
	var crew: OpenSim.Crew = null
	for k in s.crews:
		if not k.fed and (crew == null or here.distance_to(Vector2(k.x, k.y)) < here.distance_to(Vector2(crew.x, crew.y))):
			crew = k
	s.move = Vector2.ZERO
	if crew:
		var to := Vector2(crew.x, crew.y) + Vector2.from_angle(s.elapsed * 0.9) * 70.0 - here
		s.move = to.limit_length(40.0) / 40.0
	var mark: Sim.Foe = null
	for f in s.foes:
		if mark == null or here.distance_to(Vector2(f.x, f.y)) < here.distance_to(Vector2(mark.x, mark.y)):
			mark = f
	s.stick = Vector2.ZERO
	if mark and here.distance_to(Vector2(mark.x, mark.y)) < 420.0:
		s.stick = (Vector2(mark.x, mark.y) - here).normalized()


## Turn toward the closest enemy, but keep firing at the target unless something flies within 170 of the plane.
static func _face(s: OpenSim, here: Vector2, target: Vector2, reach := 430.0) -> void:
	var mark := target
	var best := 170.0
	for f in s.foes:
		var d := here.distance_to(Vector2(f.x, f.y))
		if not f.ground and d < best:
			best = d
			mark = Vector2(f.x, f.y)
	s.stick = (mark - here).normalized() if here.distance_to(mark) < reach else Vector2.ZERO


static func _nearest(s: OpenSim, here: Vector2, type: String) -> Sim.Foe:
	var best: Sim.Foe = null
	for f in s.foes:
		if f.type == type and (best == null or here.distance_to(Vector2(f.x, f.y)) < here.distance_to(Vector2(best.x, best.y))):
			best = f
	return best


static func _seen(s: OpenSim, a: Vector2, b: Vector2) -> bool:
	for i in 20:
		if s._in_tower(a.lerp(b, i / 20.0)):
			return false
	return true


## Move toward a place, around any tower in the way.
static func _go(s: OpenSim, here: Vector2, to: Vector2) -> void:
	var way := (to - here).limit_length(40.0) / 40.0
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var next := here + way.rotated(turn).normalized() * 62.0
		if way.length() < 0.3 or s._clear_of(next, 22.0) == next:
			s.move = way.rotated(turn)
			return
	s.move = way


## Strongholds: get a clear shot, and put a tower between the plane and a machine about to charge.
static func _attack(s: OpenSim, here: Vector2) -> void:
	var fort := _nearest(s, here, "fort")
	if fort == null:
		s.move = Vector2.ZERO
		return
	var at := Vector2(fort.x, fort.y)
	_face(s, here, at)
	for f in s.foes:
		if f.type == "lancer" and f.volleys in [1, 2]:
			var t: Rect2 = s.towers[0]
			for o in s.towers:
				if here.distance_to(o.get_center()) < here.distance_to(t.get_center()):
					t = o
			_go(s, here, t.get_center() + (t.get_center() - Vector2(f.x, f.y)).normalized() * 105.0)
			return
	if here.distance_to(at) > 250.0 or not _seen(s, here, at):
		_go(s, here, at)
	else:
		_go(s, here, at + (here - at).rotated(0.4).normalized() * 190.0)


## Go home when the base is being worn down, and attack the rest of the time.
static func _two_bases(s: Variant, here: Vector2) -> void:
	var home: Vector2 = s.mission.home
	var threats: int = s.foes.filter(func(f: Sim.Foe) -> bool: return not f.ground and home.distance_to(Vector2(f.x, f.y)) < 420.0).size()
	if s.ready_to_strike() and (s.at_home() or threats >= 2):
		s.use_button()
	var goal := _nearest(s, here, "turret")
	if goal == null:
		goal = _nearest(s, here, "core")
	if goal == null:
		s.move = Vector2.ZERO
		return
	if threats >= 2 and (s.station < s.STATION_HP * 0.75 or here.distance_to(home) < 700.0):
		var foe: Sim.Foe = null
		for f: Sim.Foe in s.foes:
			if not f.ground and (foe == null or home.distance_to(Vector2(f.x, f.y)) < home.distance_to(Vector2(foe.x, foe.y))):
				foe = f
		var at := Vector2(foe.x, foe.y)
		s.stick = (at - here).normalized() if here.distance_to(at) < 430.0 else Vector2.ZERO
		_go(s, here, at + (here - at).normalized() * 120.0)
		return
	var to := Vector2(goal.x, goal.y)
	_face(s, here, to)
	_go(s, here, to + (here - to).rotated(0.3).normalized() * 230.0)


## Fly around the Giant to the closest engine, and always ahead of the beam.
static func _circle(s: Variant, here: Vector2) -> void:
	var goal := _nearest(s, here, "engine")
	if goal == null:
		goal = _nearest(s, here, "heart")
	if goal == null:
		s.move = Vector2.ZERO
		return
	var to := Vector2(goal.x, goal.y)
	_face(s, here, to)
	var off: Vector2 = here - s.at
	var want: Vector2
	if s.beam_left > 0.0:
		want = s.at + off.normalized().rotated(0.5 * s.beam_way) * 285.0
	elif goal.type == "heart":
		want = to + off.rotated(0.4).normalized() * 200.0
	else:
		var turn := clampf(angle_difference(off.angle(), (to - s.at).angle()), -0.5, 0.5)
		want = s.at + off.normalized().rotated(turn) * 290.0
	_go(s, here, want)


## Fight whatever is closest to the place being guarded, from behind if it has a shield.
static func _guard(s: Variant, here: Vector2, post: Vector2) -> void:
	var best: Sim.Foe = null
	for f: Sim.Foe in s.foes:
		if not f.ground and (best == null or _worth(f, here, post) < _worth(best, here, post)):
			best = f
	if best == null:
		s.stick = Vector2.ZERO
		_drift(s, here, post + (here - post).limit_length(150.0), true)
		return
	var at := Vector2(best.x, best.y)
	s.stick = (at - here).normalized() if here.distance_to(at) < 430.0 else Vector2.ZERO
	var to := at + (here - at).normalized() * 140.0
	if best.type == "shade":
		var back := Vector2.DOWN.rotated(best.ang)
		var off := (here - at).normalized()
		to = at + off.rotated(clampf(off.angle_to(back), -1.1, 1.1)) * 130.0
		_drift(s, here, to, absf(off.angle_to(back)) < 0.8)
		if s.ability != "boost":
			s.use_button()
		return
	if s.ability == "drones" or here.distance_to(at) > 380.0 and absf(angle_difference(s.p.aim - PI / 2.0, (at - here).angle())) < 0.2:
		s.use_button()
	_drift(s, here, to, true)


static func _worth(f: Sim.Foe, here: Vector2, post: Vector2) -> float:
	return here.distance_to(Vector2(f.x, f.y)) + 0.5 * post.distance_to(Vector2(f.x, f.y))


## The way to a place around the Moon instead of through it
static func _around(s: Variant, here: Vector2, to: Vector2) -> Vector2:
	var c: Vector2 = s.moon()
	var a := here - c
	var b := to - c
	if absf(a.angle_to(b)) < 0.7:
		return to
	return c + a.normalized().rotated(0.55 * signf(a.angle_to(b))) * maxf(420.0, minf(a.length(), 500.0))


static func _moon(s: Variant, here: Vector2) -> void:
	var goal := _nearest(s, here, "blocker")
	if goal == null:
		var h: Variant = s._next_hauler()
		if h:
			_guard(s, here, Vector2(h.x, h.y))
			var at := Vector2(h.x, h.y)
			var foe := _nearest_flyer(s, at)
			var to: Vector2 = at + (at - s.moon()).normalized() * 110.0
			if foe and at.distance_to(Vector2(foe.x, foe.y)) < 420.0:
				to = Vector2(foe.x, foe.y) + (Vector2(foe.x, foe.y).direction_to(here)) * 130.0
			_drift(s, here, _around(s, here, to), true)
		return
	var at := Vector2(goal.x, goal.y)
	_face(s, here, at)
	_drift(s, here, _around(s, here, at + (here - at).normalized().rotated(0.3) * 210.0), here.distance_to(at) < 400.0)


static func _nearest_flyer(s: Variant, at: Vector2) -> Sim.Foe:
	var best: Sim.Foe = null
	for f: Sim.Foe in s.foes:
		if not f.ground and (best == null or at.distance_to(Vector2(f.x, f.y)) < at.distance_to(Vector2(best.x, best.y))):
			best = f
	return best


static func _team(s: Variant, here: Vector2) -> void:
	if s.falling > 0.0:
		s.move = Vector2.ZERO
		return
	if s.air:
		var lander := _nearest(s, here, "lander")
		if lander:
			var spot := Vector2(lander.x, lander.y)
			_face(s, here, spot)
			_go(s, here, spot + (here - spot).rotated(0.35).normalized() * 210.0)
		return
	var goal := _nearest(s, here, "node")
	if goal == null:
		goal = _nearest(s, here, "mind")
	if goal == null:
		return
	var at := Vector2(goal.x, goal.y)
	_face(s, here, at)
	if goal.type == "mind":
		_drift(s, here, at + (here - at).rotated(0.4).normalized() * 210.0, true)
		return
	var off: Vector2 = here - s.at
	var turn := clampf(angle_difference(off.angle(), (at - s.at).angle()), -0.6, 0.6)
	_drift(s, here, s.at + off.normalized().rotated(turn) * 300.0, true)


## Push so that the ship drifts to a place, slowing down in time if it has to stop there.
static func _drift(s: Variant, here: Vector2, to: Vector2, stop: bool) -> void:
	var off := to - here
	var top := 230.0 if not stop else minf(230.0, sqrt(2.0 * 130.0 * maxf(0.0, off.length() - 8.0)))
	var want: Vector2 = off.normalized() * top
	var lift := Vector2.ZERO
	for k: SpaceSim.Rock in s.rocks:   # steer around rocks ahead
		var gap: Vector2 = here + s.speed * 0.45 - Vector2(k.x, k.y)
		if gap.length() < k.r + 55.0:
			lift += gap.normalized() * 220.0
	s.move = ((want + lift - s.speed) / 45.0).limit_length(1.0)


static func _train(s: Variant, here: Vector2) -> void:
	var c: Dictionary = s.course()
	if c.is_empty():
		s.stick = Vector2.UP
		_drift(s, here, s.parked(1), true)
		return
	if s.gate_at < c.gates.size():
		var to: Vector2 = c.gates[s.gate_at]
		s.stick = (to - here).normalized()
		if s.ability == "boost" and here.distance_to(to) > 330.0 and absf(angle_difference(s.p.aim - PI / 2.0, (to - here).angle())) < 0.1:
			s.use_button()
		_drift(s, here, to, here.distance_to(to) < 160.0 and s.speed.length() > 160.0)
	else:
		var f := _nearest(s, here, "target")
		if f == null:
			s.move = Vector2.ZERO
			return
		var at := Vector2(f.x, f.y)
		s.stick = (at - here).normalized() if here.distance_to(at) < 430.0 else Vector2.ZERO
		if s.ability == "drones" and here.distance_to(at) < 500.0:
			s.use_button()
		_drift(s, here, at + (here - at).normalized() * 150.0, true)
	if s.ability == "shield" and s.rocks.any(func(k: SpaceSim.Rock) -> bool: return here.distance_to(Vector2(k.x, k.y)) < k.r + 60.0):
		s.use_button()


## Cut across the path of a guided missile that is close.
static func _dodge(sim: Sim, to: Vector2) -> Vector2:
	for s in sim.seekers:
		var here := Vector2(sim.p.x, sim.p.y)
		if not s.ours and here.distance_to(Vector2(s.x, s.y)) < 120.0:
			var way := Vector2.from_angle(s.ang)
			if way.dot(Vector2(180.0, here.y) - here) < 0.0:
				way = -way
			return here + way * 100.0
	return to


## Move out along the line from the middle of the airfield through a gun, so that it is in the line of fire.
static func _gunship(sim: Sim) -> Vector2:
	var c := sim.field()
	var here := Vector2(sim.p.x, sim.p.y)
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.ground and goal == null:
			goal = f
	if goal == null:
		return here
	var out := Vector2(goal.x, goal.y) - c
	var way := out.normalized() if out.length() > 20.0 else (here - c).normalized()
	if goal.type == "bunker" and sim.p.bomb_wait <= 0.0 and sim.bomb_mark().distance_to(Vector2(goal.x, goal.y)) < 40.0:
		sim.press(true)
		sim.press(false)
	var far := out.dot(way) + Sim.SIDE_REACH
	if absf(c.x + way.x * far - 180.0) > 160.0:   # no room on that side, so fire across the field
		way = -way
		far = maxf(60.0, Sim.SIDE_REACH - out.length())
	return c + way * far


## Fly to the square the team wants, read it back, and drop once they confirm it.
static func _calls(sim: Sim, to: Vector2) -> Vector2:
	var goal := sim.called()
	if goal == null:
		return Vector2(180.0, sim.height * 0.6)
	to = Vector2(goal.x, clampf(goal.y + Sim.BOMB_AHEAD, sim.height * 0.2, sim.height - 60.0))
	if sim.p.bomb_wait <= 0.0 and sim.bombs.is_empty() and sim.bomb_mark().distance_to(Vector2(goal.x, goal.y)) < 34.0:
		sim.press(true)
		sim.press(false)
	return to


## Hold the threat that will fire soonest in the circle.
static func _mark(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.ground and f.type != "command" and f.known < 1.0 and f.y > 30.0 and f.y < sim.height * 0.66:
			if goal == null or (f.left if f.full > 0.0 else 5.0) < (goal.left if goal.full > 0.0 else 5.0):
				goal = f
	return Vector2(goal.x, goal.y + Sim.BOMB_AHEAD) if goal else to


## Send a drone whenever one is free and something is in reach.
static func _drones(sim: Sim) -> void:
	if sim.foes.any(func(f: Sim.Foe) -> bool: return f.ground and f.y > 60.0 and f.y < sim.p.y and sim.fleet.all(func(d: Sim.Drone) -> bool: return d.mark != f)) and sim.fleet.any(func(d: Sim.Drone) -> bool: return d.mark == null and d.wait <= 0.0):
		sim.press(true)
		sim.press(false)


## Fly wide of radars.
static func _around_beams(sim: Sim, to: Vector2) -> Vector2:
	for f in sim.foes:
		if f.type == "radar" and f.y > sim.p.y - 260.0 and f.y < sim.p.y + 120.0:
			to.x = 30.0 if f.x > 180.0 else 330.0
	return to


## Look at the nearest unknown plane, or go after a known enemy.
static func _identify(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.y > 0.0 and f.y < sim.p.y - 50.0 and not (f.friend and f.known >= 1.0) and (goal == null or f.y > goal.y):
			goal = f
	return Vector2(goal.x, sim.height * 0.68) if goal else to


## Get below the enemy armor that will fire soonest.
static func _armor(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.type in ["t72", "spg"] and f.y > 0.0 and f.y < sim.p.y - 40.0 and (goal == null or f.left < goal.left):
			goal = f
	return Vector2(goal.x, clampf(goal.y + 190.0, sim.height * 0.4, sim.height * 0.78)) if goal else to


## Bait the nearest missile site, then fire while its radar is on.
static func _weasel(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.type == "samsite" and f.y > -20.0 and f.y < sim.height - 40.0 and (goal == null or f.left > goal.left):
			goal = f
	if goal == null:
		return to
	if goal.left > 0.0 and goal.left < Sim.RADAR_ON - 0.3 and sim.p.bomb_wait <= 0.0 and sim.seekers.all(func(s: Sim.Seeker) -> bool: return not s.ours):
		sim.press(true)
		sim.press(false)
	return Vector2(goal.x + (90.0 if goal.x < 180.0 else -90.0), clampf(goal.y + 130.0, sim.height * 0.35, sim.height - 60.0))


## Stay just ahead of a cleared landing zone until the helicopters are down in it.
static func _lead_in(sim: Sim, to: Vector2) -> Vector2:
	for k in sim.pockets:
		if k.fed and not k.landed and k.y < sim.height - 40.0:
			return Vector2(k.x, clampf(k.y - 98.0, sim.height * 0.35, sim.height - 140.0))
	return to


## Fly down the bombers' route, laying chaff in the stretches that missiles can reach.
static func _chaff(sim: Sim) -> Vector2:
	var y := sim.p.y + 30.0
	var want := sim.extras.any(func(e: Sim.Extra) -> bool: return e.kind == "danger" and absf(e.y - y) < e.size + 10.0)
	if want != sim.action:
		sim.press(want)
	return Vector2(sim.corridor(y), sim.height * 0.5)


## Follow the corridor, drop candy on the way, and line up on each runway in time.
static func _airlift(sim: Sim) -> Vector2:
	var to := Vector2(sim.corridor(sim.p.y), sim.height * 0.72)
	to = _cargo(sim, to)
	for s in sim.strips:
		if not s.used and s.y > sim.p.y - 330.0:
			to = Vector2(s.x, sim.height * 0.72)
	return to


## Bring the circle over the nearest people waiting, wind and all, and drop.
static func _cargo(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Pocket = null
	var kind: Dictionary = Sim.CARGO[sim.mission.cargo]
	for k in sim.pockets:
		if not k.fed and k.y > -20.0 and k.y < sim.height - 150.0 and (goal == null or k.y > goal.y):
			goal = k
	if goal == null:
		return to
	to = Vector2(goal.x - sim.gust(), clampf(goal.y + kind.ahead, sim.height * 0.35, sim.height - 60.0))
	if sim.p.bomb_wait <= 0.0 and sim.parcels.all(func(c: Sim.Parcel) -> bool: return c.landed) and sim.cargo_mark().distance_to(Vector2(goal.x, goal.y)) < 20.0:
		sim.press(true)
		sim.press(false)
	return to


## Put the next target under the camera, or in its frame.
static func _photos(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Pocket = null
	var ahead := Sim.PHOTO_AHEAD if sim.mission.camera == "button" else 0.0
	for k in sim.pockets:
		if not k.fed and k.y < sim.height - 70.0 - ahead and (goal == null or k.y > goal.y):
			goal = k
	if goal == null:
		return to
	to = Vector2(goal.x, clampf(goal.y + ahead, sim.height * 0.55, sim.height - 60.0))
	var miss := Vector2(goal.x, goal.y + ahead).distance_to(Vector2(sim.p.x, sim.p.y))
	if ahead and (miss < 14.0 or miss < 36.0 and goal.y + ahead > sim.p.y + 10.0):
		sim.press(true)
		sim.press(false)
	return to


## Work the throttle to hold the test speed, and stay out from under storms.
static func _speed(sim: Sim, _to: Vector2) -> Vector2:
	var want: float = sim.test.get("mach", 0.95)
	if (sim.mach() < want) != sim.action:
		sim.press(sim.mach() < want)
	var best := 180.0
	var room := -1.0
	for x in range(30, 340, 15):
		var gap := 400.0
		for f in sim.foes:
			if f.y > sim.p.y - 420.0 and f.y < sim.p.y + 60.0:
				gap = minf(gap, absf(f.x - x))
		gap -= absf(sim.p.x - x) * 0.3
		if gap > room:
			room = gap
			best = x
	return Vector2(best, sim.height * 0.72)


## Go to the troops with the least time left.
static func _line(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.type == "tank" and f.squad and f.y > -10.0 and (goal == null or f.left < goal.left):
			goal = f
	if goal:
		to = Vector2(goal.x, clampf(goal.y + 170.0, sim.height * 0.4, sim.height - 60.0))
	return to


## Brake when a MiG is behind, then get behind it.
static func _migs(sim: Sim, to: Vector2) -> Vector2:
	to.y = sim.height * 0.56
	for f in sim.foes:
		if f.type == "mig" and f.wait > 0.0 and f.y < sim.p.y:
			to.x = f.x
	if sim.p.bomb_wait <= 0.0 and sim.foes.any(func(f: Sim.Foe) -> bool: return f.type == "mig" and f.wait == 0.0 and f.age > 2.0 and f.y - sim.p.y < 230.0):
		sim.press(true)
		sim.press(false)
	return to


## Point the guns at the enemy nearest a bomber, leading it a little.
static func _turrets(sim: Sim, _to: Vector2) -> Vector2:
	var here := Vector2(sim.p.x, sim.p.y)
	var way := Vector2.ZERO
	for f in sim.foes:
		var d := Vector2(f.x, f.y) - here
		if f.y > -10.0 and (way == Vector2.ZERO or d.length() < way.length()):
			way = d
	sim.aim(way)
	return Vector2(180.0, sim.height * 0.66)


## Get below the attacker nearest the bombers.
static func _escort(sim: Sim, to: Vector2) -> Vector2:
	var best := INF
	for f in sim.foes:
		var d := Vector2(f.x, f.y).distance_to(sim.center) + (0.0 if f.move == "hunt" else 200.0)
		if f.y > -30.0 and d < best:
			best = d
			to = Vector2(f.x, clampf(f.y + 150.0, 200.0, sim.height - 40.0))
	return to


## Put the bomb circle over the nearest strongpoint or bridge, and drop when it gets there.
static func _bombs(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.type in ["bunker", "bridge", "command", "scud"] and f.y > -20.0 and f.y < sim.height - 200.0 and (goal == null or f.y > goal.y):
			if sim.bombs.all(func(o: Sim.Bomb) -> bool: return Vector2(o.x, o.y).distance_to(Vector2(f.x, f.y)) > 50.0):
				goal = f
	if goal == null:
		return to
	var aim := Vector2(goal.x, goal.y)
	for e in sim.extras:   # keep the blast away from homes
		if e.kind == "homes" and Vector2(e.x, e.y).distance_to(aim) < Sim.HOME_REACH + 44.0:
			aim += (aim - Vector2(e.x, e.y)).normalized() * 16.0
	to = Vector2(aim.x, clampf(aim.y + Sim.BOMB_AHEAD, sim.height * 0.35, sim.height - 60.0))
	if sim.p.bomb_wait <= 0.0 and (sim.bombs.is_empty() or sim.mission.bomb_wait < 1.0) and sim.bomb_mark().distance_to(aim) < (34.0 if aim == Vector2(goal.x, goal.y) else 10.0):
		sim.press(true)
		sim.press(false)
	return to


## Meet the diving plane closest to its ship.
static func _divers(sim: Sim, to: Vector2) -> Vector2:
	var best: Sim.Foe = null
	for f in sim.foes:
		if f.type == "diver" and (best == null or f.y > best.y):
			best = f
	if best:
		to = Vector2(best.x, clampf(best.y + 130.0, 160.0, sim.height - 60.0))
	return to


static func _supplies(sim: Sim, to: Vector2) -> Vector2:
	for k in sim.pockets:
		if not k.fed and k.y > -20.0 and k.y < sim.height - 120.0:
			to = Vector2(k.x, k.y + Sim.DROP_AHEAD)
			if not sim.action:
				sim.press(true)
			elif sim.p.low >= 1.0 and Vector2(sim.p.x, sim.p.y).distance_to(to) < 12.0 and sim.parcels.all(func(c: Sim.Parcel) -> bool: return c.landed):
				sim.press(false)
	return to


## The wingman takes one attacker and the player lines up on another.
static func _bombers(sim: Sim, to: Vector2) -> Vector2:
	for f in sim.foes:
		if f.y > 0.0 and (f.move == "raid" or f.at_bombers or f.type == "ace"):
			if sim.wingman.target == null or sim.wingman.target.gone:
				sim.order(f.x, f.y)
			elif sim.wingman.target != f:
				to.x = f.x
	return to


## Chase dive bombers, and land when the guns run low.
static func _ships(sim: Sim, to: Vector2) -> Vector2:
	var best: Sim.Foe = null
	for f in sim.foes:
		if f.y > -20.0 and f.y < sim.p.y - 40.0 and (best == null or (f.type == "val" and best.type != "val")):
			best = f
	if best:
		to.x = best.x
	var landing := false
	for s in sim.strips:
		if not s.used and s.y > 60.0 and s.y < sim.height + 60.0 and sim.p.ammo < sim.mission.ammo * 0.45:
			landing = true
			to = Vector2(s.x, clampf(s.y, 100.0, sim.height - 60.0))
	if landing != sim.action:
		sim.press(landing)
	return to


## Pick a spot the carrier will cross, hold still, and let go when she is about to get there.
static func _torpedo(sim: Sim, to: Vector2) -> Vector2:
	var c := sim.carrier
	if c == null or c.turning > 0.0 or c.y < sim.height * 0.12:
		if sim.action:
			sim.press(false)
		return to
	to = Vector2(c.x0, sim.height * 0.66)
	if absf(sim.p.x - to.x) < 3.0:
		var run := (sim.p.y - 20.0 - c.y - 118.0) / Sim.TORPEDO_SPEED
		var then := c.x0 + sin((c.age + run) * 0.42) * 74.0
		if not sim.action:
			sim.press(true)
		elif sim.p.steady >= 1.0 and absf(then - sim.p.x) < 22.0 and sim.torpedoes.is_empty():
			sim.press(false)
	return to


## Line up on a gun where no Marines are in the way, and fire only then.
static func _marines(sim: Sim, to: Vector2) -> Vector2:
	var goal: Sim.Foe = null
	for f in sim.foes:
		if f.y > 0.0 and f.y < sim.p.y - 60.0 and (goal == null or (f.type == "nest" and (goal.type != "nest" or f.y > goal.y))):
			goal = f
	var fire := false
	if goal:
		for off: float in [0.0, 8.0, -8.0, 14.0, -14.0, 18.0, -18.0]:
			if _clear(sim, goal.x + off, goal.y - 20.0):
				to.x = goal.x + off
				break
		fire = absf(sim.p.x - goal.x) < goal.r and _clear(sim, sim.p.x, -20.0)
	if fire != sim.action:
		sim.press(fire)
	return to


static func _clear(sim: Sim, x: float, up_to: float) -> bool:
	return sim.squads.all(func(s: Sim.Squad) -> bool:
		return s.wreck or s.free or s.y > sim.p.y or s.y < up_to or absf(s.x - x) > 30.0)
