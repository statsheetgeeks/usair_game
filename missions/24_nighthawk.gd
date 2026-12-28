extends Mission
## CHAPTER 7, MISSION 2: Opening night, January 17, 1991.
## New skill: striking gives you away. Radar sees the plane only inside a beam, but each bomb leaves the
## doors open for BAY_TIME seconds, and then any radar close by sees it from every side.


func _init() -> void:
	name = "Opening Night"
	date = "January 17, 1991"
	chapter = 7
	intro = "Iraq invaded Kuwait in August. Tonight the war to free it begins. Baghdad is ringed with radar, guns and missiles, and the F-117 stealth fighter is the only plane going downtown. Break the command centers so that the planes behind you can get through."
	objectives = [
		"Destroy at least 5 of the 8 command centers",
	]
	guide = [
		["f117", "Radar can hardly see you, except inside a beam. Fly around the beams."],
		["command", "Press BOMB when the circle is over a command center."],
		["button", "Each bomb leaves your doors open while the red ring lasts. Any radar nearby will see you, so get away from it."],
		["sam", "When the RADAR FIX bar fills up, missiles come. Leave the red circles."],
	]
	won_title = "Every one came back"
	won_text = "36 F-117s flew that night. They hit about 31 percent of all the targets, and every one of them returned safely. The air war went on for more than five weeks before the ground offensive."
	goal = "targets"
	goal_label = "Targets hit"
	supplies_needed = 5
	jet = true
	unarmed = true
	bombs = true
	stealth = true
	radar = true
	action = "BOMB"
	plane = "f117"
	handling = 1.0
	start_y = 0.8
	ground = "res://art/ground/baghdad"
	ground_loop = Vector2i(3, 10)
	scroll = 70.0
	altitude = 1.6
	light = Color(0.42, 0.48, 0.74)
	pace = 1.6
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more radars and shells, and radar spots you 15% sooner. No repairs at checkpoints.",
		"30% more radars and shells, and radar spots you 30% sooner. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 36.0, 72.0]
	hints = [
		{"t": 0.4, "text": "Stay out of the radar beams."},
		{"t": 5, "text": "Command center ahead. Press BOMB when the circle is over it.", "keys": "Command center ahead. Press Space when the circle is over it."},
		{"t": 10, "text": "Doors open! Get away from radar until they close."},
		{"t": 37, "text": "The whole city is shooting. They can't see you, but keep clear of the circles."},
		{"t": 73, "text": "More radars. Pick your moment to strike."},
	]
	waves = [
		{"t": 4, "type": "command", "x": 190},
		{"t": 10, "type": "radar", "x": 90, "start": 0.4, "turn": 0.7},
		{"t": 15, "type": "command", "x": 270},
		{"t": 18, "type": "radar", "x": 230, "start": 2.6, "turn": -0.7},
		{"t": 22, "type": "radar", "x": 210, "start": 0.6, "turn": 0.7},
		{"t": 23, "type": "command", "x": 90},
		{"t": 26, "type": "burst", "n": 3, "gap": 1.0},
		{"t": 29, "type": "radar", "x": 280, "start": 1.5, "turn": 0.8},

		{"t": 37, "type": "radar", "x": 80, "start": 0.2, "turn": 0.8},
		{"t": 39, "type": "command", "x": 230},
		{"t": 39.5, "type": "radar", "x": 110, "start": 0.4, "turn": 0.8},
		{"t": 42, "type": "burst", "n": 4, "gap": 0.9},
		{"t": 47, "type": "radar", "x": 270, "start": 2.0, "turn": -0.8},
		{"t": 51, "type": "command", "x": 110},
		{"t": 51.5, "type": "radar", "x": 250, "start": 2.4, "turn": -0.8},
		{"t": 56, "type": "radar", "x": 150, "start": 0.0, "turn": 0.9},
		{"t": 59, "type": "burst", "n": 4, "gap": 0.8},
		{"t": 63, "type": "command", "x": 285},

		{"t": 73, "type": "radar", "x": 90, "start": 1.0, "turn": 0.9},
		{"t": 76, "type": "radar", "x": 290, "start": 2.2, "turn": -0.9},
		{"t": 78, "type": "command", "x": 185},
		{"t": 79, "type": "radar", "x": 60, "start": 0.2, "turn": 0.9},
		{"t": 82, "type": "burst", "n": 5, "gap": 0.8},
		{"t": 86, "type": "radar", "x": 180, "start": 0.6, "turn": 0.9},
		{"t": 92, "type": "command", "x": 80, "gate": true},
		{"t": 96, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.targets >= 7, "Destroy 7 of 8 command centers (you got %d)" % sim.targets]
