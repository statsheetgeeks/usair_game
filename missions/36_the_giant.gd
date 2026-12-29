extends Mission
## CHAPTER 9, MISSION 4: The Giant, an invented future.
## New skill: circle a target and stay ahead of its beam. The rules are in scripts/open_giant.gd.
## guards has the groups that can come while no engine is out, one is out and so on.


func _init() -> void:
	name = "The Giant"
	date = "The future"
	chapter = 9
	jet = true
	plane = "falcata"
	altitude = 1.3
	intro = "Something the size of a town block is crossing the ice, and every machine you have fought came out of it. Circle it, break its six engines, then finish its core."
	objectives = [
		"Break all 6 engines, then destroy the core",
	]
	guide = [
		["engine", "The engines are on its rim, and its hull stops your bullets. Fly around it to reach each one."],
		["button", "Circle it: slide sideways with your left thumb and hold your nose on it with your right."],
		["heart", "After two engines, a red line warns of a beam. Keep flying the way the beam turns, or back out of its reach."],
	]
	won_title = "The Giant is down"
	won_text = "As it fell, the wreck sent one signal straight up, away from Earth. No factory on this planet made it. Something out there knows we fought back."
	goal = "supplies"
	goal_label = "Engines out"
	open = Vector2(1920, 1920)
	start = Vector2(960, 1560)
	rules = "giant"
	roam_gap = 9.0
	guns = 2
	ground = "res://art/ground/ice"
	level_notes = [
		"Every second engine repairs your plane.",
		"15% more machines, which fire 15% faster and are 15% tougher. Breaking engines doesn't repair your plane.",
		"30% more machines, which fire 30% faster and are 30% tougher. Breaking engines doesn't repair your plane.",
	]
	hints = [
		{"t": 0.4, "text": "It's straight ahead. Circle it to reach every engine."},
	]
	guards = [
		[{"type": "wasp", "n": 2}],
		[{"type": "wasp", "n": 2}],
		[{"type": "wasp", "n": 2}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "lancer", "n": 2}],
		[{"type": "wasp", "n": 3}, {"type": "lancer", "n": 2}],
	]


func medal(sim: Sim) -> Array:
	var n: int = sim.touched
	return [n == 0, "Never let the beam touch you (it did %d %s)" % [n, "time" if n == 1 else "times"]]
