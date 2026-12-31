class_name DeepPilot extends RefCounted
## A computer pilot for missions with depth. Unlike the others it does dodge, so its hits also say how hard a mission is.
## It only uses what a player has: a thumb that pushes, and the button.
## skill is the part of the time it is paying attention, from 0 to 1.

static func fly(s: DeepSim, ticks: int, skill := 1.0) -> void:
	if ticks % 6 or randf() > skill:
		return
	var c := s.flat_top
	var run := c != null and c.turning == 0.0 and c.z < 800.0 and s.fish.is_empty()
	var drop_at := c.z if s.action and c else 420.0
	var lead := c.x + c.way * DeepSim.SHIP_SPEED * (maxf(0.0, c.z - drop_at) / s.ground_speed + drop_at / (s.ground_speed + DeepSim.TORPEDO_RUN)) if run else 0.0
	if s.action:
		var off := lead - s.at.x
		if c == null or c.z < 170.0:
			s.press(false)
		elif s.p.steady >= 1.0 and absf(s.aim_error()) < 0.7:
			s.press(false)
		s.stick = Vector2(clampf(off * 0.1, -1, 1) if absf(off) > 18.0 else 0.0, 0)
		return
	if run and s.in_reach() and c.z > 230.0 and c.z < 560.0 and absf(lead - s.at.x) < 14.0:
		s.stick = Vector2.ZERO
		s.press(true)
		return
	var target: DeepSim.Thing
	for t in s.things:
		if s._can_hit(t) and t.z > 12.0 and t.z < 200.0 and (target == null or t.z < target.z):
			target = t
	var best := s.at
	var least := INF
	for i in 40:
		var spot := s.at if i == 0 else Vector2(randf_range(-28, 28), randf_range(11, 28)) if i < 20 else s.at + Vector2(randfn(0, 6), randfn(0, 5))
		spot = spot.clamp(Vector2(-30, 14.5 if s.must_climb() else 10.5), Vector2(30, 28))
		var cost := spot.distance_to(s.at) * 0.3 + absf(spot.x) * 0.1
		if run:
			cost += absf(spot.x - lead) * 1.5
		elif target:
			cost += spot.distance_to(Vector2(target.x, maxf(11.0, target.y))) * 0.8
		for t in s.things:
			if t.kind == "scout" and t.z > 0.0 and t.z < 60.0:
				cost += maxf(0.0, 7.0 - spot.distance_to(Vector2(t.x, t.y))) * 8.0
			elif t.kind in ["crate", "repair"] and t.z > 0.0:
				cost += spot.distance_to(Vector2(t.x, t.y))
		for w in s.spouts:
			cost += maxf(0.0, 5.0 - absf(spot.x - w.x)) * 8.0 if w.z > 0.0 and spot.y < 15.0 else 0.0
		for b in s.bolts:
			if b.at.z > 0.0 and b.at.z < 60.0:
				var land := b.at + b.vel * (b.at.z / -b.vel.z)
				cost += maxf(0.0, 3.4 - spot.distance_to(Vector2(land.x, land.y))) * 24.0
		if cost < least:
			least = cost
			best = spot
	var go := (best - s.at) * 0.35
	s.stick = Vector2(go.x, -go.y).limit_length(1.0)
