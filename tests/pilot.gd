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
