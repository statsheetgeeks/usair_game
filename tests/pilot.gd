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
