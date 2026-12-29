extends Mission
## CHAPTER 8, MISSION 1: Afghanistan, late 2001.
## New skill: work from ground coordinates. Every type = "post" looks alike, and only the one with "call" is the
## target. The team holds out for "secs" seconds. With "fix" they correct the call to a post beside it.


func _init() -> void:
	name = "Called In"
	date = "Late 2001"
	chapter = 8
	intro = "After the attacks of September 11, small American teams join Afghan fighters in the mountains, and some of them ride horses. They find the targets. Your B-52 circles miles above and drops only where they say."
	objectives = [
		"Hit the squares that the team calls out",
		"Don't let the team be driven back 3 times between checkpoints",
	]
	guide = [
		["post", "The box at the top names a square, such as B14. Find the letter across and the number up the side."],
		["button", "Put the circle on that square and press CONFIRM. The team checks it, and only then can you press RELEASE."],
		["rider", "The team is inside the blue ring, close to the enemy. The colored bar shows how long they can hold."],
		["b52", "Sometimes the team corrects a square. Your clearance is canceled, so confirm the new one."],
	]
	won_title = "The team is safe"
	won_text = "Checking matters. On December 5, 2001, a B-52 was sent the wrong coordinates. Its bomb hit an American and Afghan position and killed 3 Americans and 10 Afghans. The war went on until 2021, and tens of thousands of Afghan civilians were killed in it."
	solemn = true
	goal = "calls"
	goal_label = "Targets hit"
	jet = true
	unarmed = true
	bombs = true
	grid = true
	action = "CONFIRM"
	plane = "b52"
	handling = 1.0
	start_y = 0.8
	ground = "res://art/ground/afghan"
	ground_loop = Vector2i(3, 10)
	scroll = 32.0
	altitude = 2.4
	pace = 1.5
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more shells, and the team can hold out for 15% less time. No repairs at checkpoints.",
		"30% more shells, and the team can hold out for 30% less time. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Listen for the team. They'll name a square."},
		{"t": 6, "text": "Circle on the square, then press CONFIRM.", "keys": "Circle on the square, then press Space to confirm."},
		{"t": 12, "text": "Confirmed? Press RELEASE.", "keys": "Confirmed? Press Space again to release."},
		{"t": 41, "text": "They may correct a square. Always use the last one."},
		{"t": 83, "text": "The team is nearly surrounded. Stay calm and check."},
	]
	waves = [
		{"t": 2, "type": "post", "x": 135, "secs": 16, "call": true},
		{"t": 2.1, "type": "post", "x": 315},
		{"t": 5, "type": "riders", "x": 225},
		{"t": 12, "type": "post", "x": 45},
		{"t": 14, "type": "post", "x": 315, "secs": 13, "call": true},
		{"t": 15, "type": "riders", "x": 135},
		{"t": 19, "type": "burst", "n": 5, "gap": 0.9},
		{"t": 23, "type": "post", "x": 225},
		{"t": 25, "type": "post", "x": 45, "secs": 11, "call": true},
		{"t": 25.1, "type": "post", "x": 315},
		{"t": 31, "type": "burst", "n": 6, "gap": 0.8},

		{"t": 40.5, "type": "post", "x": 135, "secs": 13, "call": true, "fix": true},
		{"t": 40.6, "type": "post", "x": 225},
		{"t": 44, "type": "riders", "x": 45},
		{"t": 48, "type": "burst", "n": 7, "gap": 0.7},
		{"t": 52, "type": "post", "x": 45},
		{"t": 54, "type": "post", "x": 315, "secs": 10, "call": true},
		{"t": 58, "type": "fog", "n": 3, "gap": 2.0},
		{"t": 64, "type": "post", "x": 225, "secs": 12, "call": true, "fix": true},
		{"t": 64.1, "type": "post", "x": 315},
		{"t": 66, "type": "riders", "x": 135},
		{"t": 70, "type": "burst", "n": 8, "gap": 0.6},

		{"t": 82.5, "type": "post", "x": 45, "secs": 9.5, "call": true},
		{"t": 82.6, "type": "post", "x": 225},
		{"t": 84, "type": "riders", "x": 315},
		{"t": 88, "type": "burst", "n": 8, "gap": 0.6},
		{"t": 94, "type": "post", "x": 225, "secs": 12, "call": true, "fix": true},
		{"t": 94.1, "type": "post", "x": 135},
		{"t": 99, "type": "fog", "n": 3, "gap": 1.6},
		{"t": 102, "type": "burst", "n": 10, "gap": 0.5},
		{"t": 106, "type": "post", "x": 315, "secs": 9.5, "call": true},
		{"t": 106.1, "type": "post", "x": 135},
		{"t": 108, "type": "riders", "x": 45},
		{"t": 122, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.wasted <= 1 and sim.targets >= 8, "Hit 8 of 9 targets with 1 wrong square or none (%d hit, %d wrong)" % [sim.targets, sim.wasted]]
