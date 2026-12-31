class_name DeepPilot extends RefCounted
## A computer pilot for missions with depth. Unlike the others it does dodge, so its hits also say how hard a mission is.
## skill is the part of the time it is paying attention, from 0 to 1.

static func fly(s: DeepSim, ticks: int, skill := 1.0) -> void:
	if ticks % 6 or randf() > skill:
		return
	var half := s.course(s.dist).x - 4.0
	var target: DeepSim.Thing
	for t in s.things:
		if s._can_hit(t) and t.z > 12.0 and t.z < 200.0 and t.kind != "seeker":
			if target == null or t.z + (0.0 if t.kind == "relay" else 90.0) < target.z + (0.0 if target.kind == "relay" else 90.0):
				target = t
	var best := s.at
	var least := INF
	for i in 45:
		var spot := s.at if i == 0 else Vector2(randf_range(-half, half), randf_range(4.0, 40.0)) if i < 25 else s.at + Vector2(randfn(0, 6), randfn(0, 6))
		spot = spot.clamp(Vector2(-half, 4.0), Vector2(half, 40.0))
		var cost := spot.distance_to(s.at) * 0.35
		if target:
			cost += spot.distance_to(Vector2(target.x, target.y)) * 1.1
		for t in s.things:
			if t.parts and t.z > -3.0 and t.z < 115.0:
				var room := s.clearance(t, spot) - 1.0
				cost += maxf(0.0, 2.5 - room) * 400.0 / (8.0 + maxf(0.0, t.z))
			elif t.kind == "lancer" and t.charge > 0.0 and t.z > -2.0:
				cost += maxf(0.0, 6.0 - spot.distance_to(Vector2(t.x0, t.y0))) * 9.0
			elif t.kind == "seeker":
				cost += maxf(0.0, 7.0 - spot.distance_to(Vector2(t.x, t.y))) * 9.0 if t.z < 60.0 else 0.0
			elif t.kind in ["crate", "repair"] and t.z > 0.0:
				cost += spot.distance_to(Vector2(t.x, t.y)) * 1.5
			elif t.still and t.z > 0.0 and t.z < 60.0:
				cost += maxf(0.0, t.r + 2.0 - spot.distance_to(Vector2(t.x, t.y))) * 20.0
		for b in s.bolts:
			if b.z > 0.0 and b.z < 55.0:
				var left := b.z / b.vz
				cost += maxf(0.0, 3.0 - spot.distance_to(Vector2(b.x + b.vx * left, b.y + b.vy * left))) * 24.0
		if s.slab >= 0 and spot.y > DeepSim.SLABS[s.slab][0] - 2.0 and spot.y < DeepSim.SLABS[s.slab][1] + 2.0:
			cost += 200.0
		if cost < least:
			least = cost
			best = spot
	s._send(s.at + (best - s.at).limit_length(9.0))
	if s.things.any(func(t: DeepSim.Thing) -> bool: return t.locked):
		s.press(true)
		s.press(false)
