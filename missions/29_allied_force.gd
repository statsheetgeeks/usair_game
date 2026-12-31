extends Mission
## CHAPTER 7, MISSION 7: Allied Force, March 24, 1999.
## New skill: refuel in the air. type = "tanker" is a gate: hold the box behind it until the ring fills. Fuel
## lasts only until the next tanker. bomb_wait is short, so one pass can hit several targets.


func _init() -> void:
	name = "Allied Force"
	date = "March 24, 1999"
	chapter = 7
	intro = "Serbian forces are driving ethnic Albanians from their homes in Kosovo, and peace talks have failed. Your B-2 takes off from Missouri for a 30-hour round trip. You'll need fuel on the way, and then several targets in one pass."
	objectives = [
		"Refuel behind each tanker",
		"Destroy at least 8 of the 12 targets",
	]
	guide = [
		["kc135", "Fly into the box behind the tanker and stay there while it drifts. The green ring shows how full you are."],
		["b2", "The white mark on the FUEL bar is what you need to reach the next tanker or home."],
		["command", "Bombs reload fast. Press BOMB again and again to hit every target in a group."],
		["button", "Your bomb doors stay open for a moment, and radar can see you while they are. Strike, then slip away."],
	]
	won_title = "The long way home"
	won_text = "NATO's bombing lasted 78 days, until Serbian forces agreed to leave Kosovo. B-2s destroyed a third of the targets hit in the first eight weeks. Human Rights Watch counted about 500 civilians killed by NATO's bombs."
	solemn = true
	goal = "targets"
	goal_label = "Targets hit"
	supplies_needed = 8
	jet = true
	unarmed = true
	bombs = true
	bomb_wait = 0.4
	stealth = true
	radar = true
	fuel = 88.0
	action = "BOMB"
	plane = "b2"
	handling = 0.95
	start_y = 0.76
	ground = "res://art/ground/serbia"
	ground_loop = Vector2i(3, 10)
	scroll = 70.0
	altitude = 2.2
	light = Color(0.5, 0.56, 0.8)
	pace = 1.6
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more radars and shells, radar spots you 15% sooner, and tankers drift 15% faster. No repairs at checkpoints.",
		"30% more radars and shells, radar spots you 30% sooner, and tankers drift 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 40.0, 80.0]
	hints = [
		{"t": 0.4, "text": "Tanker ahead. Fly into the box behind it and hold steady."},
		{"t": 9, "text": "Full tank. Now stay out of the radar beams."},
		{"t": 14, "text": "Three targets close together. Press BOMB for each one.", "keys": "Three targets close together. Press Space for each one."},
		{"t": 41, "text": "Second tanker. Fill up again."},
		{"t": 81, "text": "Last group, and the most radars. Strike and get away."},
	]
	waves = [
		{"t": 3, "type": "tanker", "gate": true},
		{"t": 8, "type": "radar", "x": 280, "start": 2.0, "turn": -0.8},
		{"t": 14, "type": "command", "x": 90},
		{"t": 15.2, "type": "command", "x": 180},
		{"t": 15.5, "type": "radar", "x": 60, "start": 0.2, "turn": 0.8},
		{"t": 16.4, "type": "command", "x": 265},
		{"t": 21, "type": "radar", "x": 80, "start": 0.5, "turn": 0.8},
		{"t": 24, "type": "radar", "x": 250, "start": 2.0, "turn": -0.8},
		{"t": 24, "type": "burst", "n": 4, "gap": 0.9},
		{"t": 29, "type": "radar", "x": 270, "start": 2.4, "turn": -0.8},
		{"t": 33, "type": "burst", "n": 3, "gap": 0.9},

		{"t": 41, "type": "tanker", "gate": true},
		{"t": 46, "type": "radar", "x": 90, "start": 0.3, "turn": 0.9},
		{"t": 51, "type": "command", "x": 265},
		{"t": 52.4, "type": "command", "x": 180},
		{"t": 53.8, "type": "command", "x": 100},
		{"t": 54, "type": "radar", "x": 280, "start": 2.4, "turn": -0.8},
		{"t": 55.2, "type": "command", "x": 190},
		{"t": 57, "type": "radar", "x": 70, "start": 0.4, "turn": 0.9},
		{"t": 60, "type": "radar", "x": 280, "start": 2.2, "turn": -0.9},
		{"t": 63, "type": "burst", "n": 4, "gap": 0.8},
		{"t": 68, "type": "radar", "x": 130, "start": 0.8, "turn": 0.9},

		{"t": 80, "type": "radar", "x": 280, "start": 1.6, "turn": -0.9},
		{"t": 82, "type": "burst", "n": 4, "gap": 0.8},
		{"t": 86, "type": "command", "x": 80},
		{"t": 87.2, "type": "command", "x": 150},
		{"t": 88.4, "type": "command", "x": 220},
		{"t": 89.6, "type": "command", "x": 290},
		{"t": 90, "type": "radar", "x": 120, "start": 0.4, "turn": 1.0},
		{"t": 92, "type": "burst", "n": 6, "gap": 0.7},
		{"t": 94, "type": "radar", "x": 90, "start": 0.6, "turn": 1.0},
		{"t": 97, "type": "radar", "x": 270, "start": 2.4, "turn": -1.0},
		{"t": 103, "type": "command", "x": 180, "gate": true},
		{"t": 107, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.targets >= 11, "Destroy 11 of 12 targets (you got %d)" % sim.targets]
