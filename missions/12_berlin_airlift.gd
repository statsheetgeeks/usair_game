extends Mission
## BONUS MISSION: The Berlin Airlift, November 1948.
## New skill: land on schedule. Nobody shoots. Stay inside the corridor, keep clear of other planes in the
## fog, and hold the middle of each runway until the ring fills. The last runway is a gate: it comes round
## again until enough loads are in. type = "transport" is another plane in line, measured from the
## corridor's middle at 180, and the "scout" planes only get in the way.


func _init() -> void:
	name = "Berlin Airlift"
	date = "November 1948"
	chapter = 3
	intro = "The Soviets have cut every road and railroad into West Berlin. Two million people need food and coal, and all of it has to come by air. Your C-54 carries 10 tons."
	objectives = [
		"Land at least 4 loads in Berlin",
		"Stay inside the air corridor",
	]
	guide = [
		["runway", "Line up with the middle of the runway and hold it until the ring fills. You get one try at each."],
		["c54", "Planes land only minutes apart. In fog, look for their red and green lights and keep clear."],
		["yak", "Soviet fighters buzz the corridor. They don't shoot, but a collision counts as a hit."],
		["candy", "Children wait near the runways. Press CANDY when the small circle is over them."],
	]
	won_title = "Berlin holds on"
	won_text = "By the end of September 1949, the airlift had brought in about 2.3 million tons. Pilots led by Gail Halvorsen dropped candy on handkerchief parachutes. 31 Americans were among those who died in the effort."
	solemn = true
	goal = "loads"
	goal_label = "Loads landed"
	supplies_needed = 4
	unarmed = true
	corridor = 112.0
	cargo = "candy"
	action = "CANDY"
	plane = "c54"
	handling = 0.8
	start_y = 0.72
	skins = {"scout": "yak", "transport": "c54"}
	ground = "res://art/ground/berlin"
	ground_loop = Vector2i(3, 10)
	scroll = 72.0
	altitude = 1.2
	light = Color(0.88, 0.92, 0.98)
	level_notes = [
		"Landing repairs your plane, and so do checkpoints.",
		"15% more planes in the air, and they are 15% faster. Only landing repairs your plane.",
		"30% more planes in the air, and they are 30% faster. Only landing repairs your plane.",
	]
	checkpoints = [0.0, 40.0, 80.0]
	hints = [
		{"t": 0.4, "text": "Stay between the white lines."},
		{"t": 9.0, "text": "Runway ahead. Hold the middle until the ring fills."},
		{"t": 21.0, "text": "Children ahead. Press CANDY when the circle is over them.", "keys": "Children ahead. Press Space when the circle is over them."},
		{"t": 41.0, "text": "Fog. Watch for red and green lights."},
		{"t": 82.0, "text": "Planes on both sides now. Hold your place in line."},
	]
	waves = [
		{"t": 3, "type": "transport", "x": 130},
		{"t": 7, "type": "transport", "x": 240},
		{"t": 9, "type": "runway"},
		{"t": 17, "type": "scout", "move": "crossR", "n": 2, "gap": 0.9},
		{"t": 20, "type": "pocket", "x": 130},
		{"t": 24, "type": "runway"},
		{"t": 31, "type": "scout", "x": 180, "move": "swoop", "n": 2, "gap": 0.8},
		{"t": 34, "type": "pocket", "x": 230},
		{"t": 35, "type": "transport", "x": 120},

		{"t": 41, "type": "fog", "n": 12, "gap": 0.7},
		{"t": 43, "type": "transport", "x": 220},
		{"t": 47, "type": "transport", "x": 140},
		{"t": 49, "type": "runway"},
		{"t": 56, "type": "fog", "n": 14, "gap": 0.7},
		{"t": 57, "type": "scout", "move": "crossL", "n": 3, "gap": 0.8},
		{"t": 61, "type": "transport", "x": 180},
		{"t": 63, "type": "pocket", "x": 170},
		{"t": 66, "type": "runway"},
		{"t": 73, "type": "scout", "x": 180, "move": "swoop", "n": 3, "gap": 0.7},
		{"t": 76, "type": "pocket", "x": 240},

		{"t": 82, "type": "fog", "n": 22, "gap": 0.65},
		{"t": 84, "type": "transport", "x": 110},
		{"t": 85, "type": "transport", "x": 250},
		{"t": 89, "type": "scout", "move": "crossR", "n": 3, "gap": 0.8},
		{"t": 91, "type": "runway"},
		{"t": 98, "type": "transport", "x": 180},
		{"t": 101, "type": "scout", "x": 180, "move": "swoop", "n": 3, "gap": 0.7},
		{"t": 103, "type": "pocket", "x": 130},
		{"t": 106, "type": "transport", "x": 230},
		{"t": 108, "type": "runway", "gate": true},
		{"t": 112, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.supplied >= 4, "Drop candy to 4 of 5 groups of children (you reached %d)" % sim.supplied]
