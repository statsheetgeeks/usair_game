extends Mission
## TRIAL: Canyon Run, an invented future, flown from behind the plane with real depth.
## New skill: height. Below the canyon's rim radar can't see you, but the rocks are close.
## This mission uses the rules in scripts/deep_sim.gd. Things appear about 4.5 seconds ahead of the plane.
## x is meters right of the middle and y is meters up from the floor. The rim is at 42.


func _init() -> void:
	name = "Canyon Run"
	date = "The future"
	chapter = 12
	trial = true
	deep = true
	intro = "The machines have hidden their radio relays deep in a desert canyon, and their radar covers the sky above it. The only way in is low, fast and between the walls. Take the Falcata down."
	objectives = [
		"Fly the canyon to its end",
		"Destroy the machine that guards it",
	]
	guide = [
		["falcata", "Slide a finger anywhere to fly left, right, up and down. Up climbs and down dives. Your guns fire on their own."],
		["radar", "Stay below the canyon's rim. Above it, radar finds you and missiles follow."],
		["button", "Hold enemies inside the ring until they turn red, then press MISSILES. Up to 4 go at once."],
		["bullet", "A circle closing in shows where a bullet will arrive. Be somewhere else."],
	]
	won_title = "The canyon is quiet"
	won_text = "With their relays gone, the machines have lost their voice in the desert."
	goal = "relays"
	goal_label = "Relays"
	jet = true
	plane = "falcata"
	action = "MISSILES"
	ground = "res://art/ground/islands"
	scroll = 72.0
	radar_from = 5.0
	checkpoints = [0.0, 42.0, 84.0, 112.5]
	# When, half the width, how it turns (right is above 0), how it climbs
	course = [
		[0, 26, 0.0, 0.0], [8, 24, 0.0, 0.0], [14, 21, 0.9, 0.0], [22, 22, -0.8, 0.0], [30, 20, 0.7, 0.35], [38, 23, -0.3, -0.35],
		[46, 17, -1.0, 0.0], [54, 16, 1.0, 0.0], [62, 16, -1.1, 0.3], [70, 17, 0.8, -0.3], [80, 22, 0.0, 0.0],
		[88, 20, 1.0, 0.0], [96, 21, -0.9, 0.0], [106, 24, 0.4, 0.2], [114, 34, 0.0, 0.0],
	]
	level_notes = [
		"Checkpoints repair your plane, and relays always leave a crate or repair.",
		"15% more machines, which fire 15% faster and are 15% tougher. Half the usual crates and repairs, and none at checkpoints.",
		"30% more machines, which fire 30% faster and are 30% tougher. A quarter of the usual crates and repairs, and none at checkpoints.",
	]
	hints = [
		{"t": 0.6, "text": "Slide down to dive into the canyon", "keys": "Hold the down arrow to dive into the canyon"},
		{"t": 6.5, "text": "Below the rim, radar can't see you"},
		{"t": 14.0, "text": "Keep a target in the ring, then press MISSILES", "keys": "Keep a target in the ring, then press Space"},
		{"t": 28.0, "text": "A red line means a charge. Move off it"},
		{"t": 84.5, "text": "Lasers: over or under"},
	]
	waves = [
		# Into the canyon
		{"t": 4, "type": "arch", "x": 0, "y": 17, "r": 12},
		{"t": 7, "type": "wasp", "n": 2, "x": 0, "y": 22, "gap": 0.5},
		{"t": 11, "type": "relay", "x": 9, "y": 0},
		{"t": 14, "type": "pillar", "x": -8, "r": 3.4},
		{"t": 16, "type": "pillar", "x": 9, "r": 3.4, "lean": 2},
		{"t": 17, "type": "wasp", "n": 3, "x": 0, "y": 18, "gap": 0.4, "from": "behind"},
		{"t": 20, "type": "relay", "x": -12, "y": 0},
		{"t": 22, "type": "bridge", "y": 15, "lean": 3},
		{"t": 25, "type": "turret", "x": 8, "y": 0},
		{"t": 27, "type": "lancer", "n": 1, "x": 0, "y": 24},
		{"t": 31, "type": "arch", "x": -5, "y": 13, "r": 9},
		{"t": 33, "type": "relay", "x": 0, "y": 0},
		{"t": 35, "type": "wasp", "n": 3, "x": 0, "y": 24, "gap": 0.4},
		# The narrows: 42 to 84
		{"t": 43, "type": "fin", "side": -1, "reach": 17},
		{"t": 45.5, "type": "fin", "side": 1, "reach": 17},
		{"t": 47, "type": "turret", "x": -9, "y": 0},
		{"t": 48, "type": "fin", "side": -1, "reach": 17},
		{"t": 50, "type": "relay", "x": 7, "y": 0},
		{"t": 52, "type": "bridge", "y": 26, "r": 3.4},
		{"t": 53.5, "type": "bridge", "y": 9, "r": 3.4},
		{"t": 56, "type": "lancer", "n": 2, "x": 0, "y": 22},
		{"t": 60, "type": "arch", "x": 3, "y": 20, "r": 8},
		{"t": 61.6, "type": "arch", "x": -3, "y": 14, "r": 8},
		{"t": 63.2, "type": "arch", "x": 3, "y": 10, "r": 8},
		{"t": 66, "type": "relay", "x": 0, "y": 0},
		{"t": 68, "type": "wasp", "n": 3, "x": 0, "y": 20, "gap": 0.3, "from": "behind"},
		{"t": 72, "type": "pillar", "x": 0, "r": 4},
		{"t": 74, "type": "turret", "x": 9, "y": 0},
		{"t": 74.5, "type": "turret", "x": -9, "y": 0},
		{"t": 77, "type": "wasp", "n": 2, "x": 0, "y": 26, "gap": 0.4},
		# The machines' own ground: 84 on
		{"t": 85, "type": "laser", "y": 12},
		{"t": 87, "type": "laser", "y": 26},
		{"t": 89, "type": "relay", "x": -8, "y": 0},
		{"t": 90, "type": "turret", "x": 9, "y": 0},
		{"t": 92, "type": "laser", "y": 20, "move": 9},
		{"t": 93.5, "type": "lancer", "n": 2, "x": 0, "y": 24},
		{"t": 97, "type": "laser", "y": 10, "move": 5},
		{"t": 97, "type": "laser", "y": 30, "move": 5},
		{"t": 99, "type": "relay", "x": 10, "y": 0},
		{"t": 101, "type": "wasp", "n": 4, "x": 0, "y": 22, "gap": 0.3},
		{"t": 105, "type": "arch", "x": 0, "y": 18, "r": 11},
		{"t": 106, "type": "relay", "x": 0, "y": 0},
		{"t": 114, "type": "boss"},
	]


func medal(sim: Sim) -> Array:
	var done := sim.progress()
	return [done[0] >= done[1] - 1, "Destroy %d of %d relays (you got %d)" % [done[1] - 1, done[1], done[0]]]
