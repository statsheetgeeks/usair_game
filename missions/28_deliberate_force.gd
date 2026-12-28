extends Mission
## CHAPTER 7, MISSION 6: Deliberate Force, August to September 1995.
## New skill: strict limits on fire. type = "homes" is a group of houses. A bomb within HOME_REACH of its
## middle damages them, so the circle has to touch the target from the far side.


func _init() -> void:
	name = "Deliberate Force"
	date = "August to September 1995"
	chapter = 7
	intro = "For more than three years, Bosnian Serb guns have shelled towns the UN had promised to protect. After a shell kills 38 people at a market in Sarajevo, NATO strikes back. Many of the targets are close to people's homes."
	objectives = [
		"Destroy at least 6 of the 9 command posts",
		"Keep your bombs away from the homes",
	]
	guide = [
		["command", "Press BOMB when the circle touches a command post. It doesn't need to be in the middle."],
		["homes", "Homes have a blue ring. If your circle touches a roof, the bomb will hit it. Come at the target from the far side."],
		["nest", "Troops fire missiles from the shoulder. They turn slowly, so cut to the side."],
		["f16", "If there's no safe angle, don't drop. Another post will come."],
	]
	won_title = "The guns are pulled back"
	won_text = "NATO flew 3,515 sorties, and about 7 in 10 of its bombs were guided. One French plane was shot down. The strikes ended on September 20, and a peace agreement was signed on December 14, 1995."
	goal = "targets"
	goal_label = "Posts hit"
	supplies_needed = 6
	jet = true
	unarmed = true
	bombs = true
	action = "BOMB"
	plane = "f16"
	handling = 1.25
	start_y = 0.78
	ground = "res://art/ground/bosnia"
	ground_loop = Vector2i(3, 10)
	scroll = 66.0
	altitude = 1.5
	bullet_speed = 1.1
	pace = 1.5
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more guns, which fire 15% faster. No repairs at checkpoints.",
		"30% more guns, which fire 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 38.0, 76.0]
	hints = [
		{"t": 0.4, "text": "Look for the blue rings. Those are homes."},
		{"t": 4, "text": "Press BOMB when the circle touches the command post.", "keys": "Press Space when the circle touches the command post."},
		{"t": 11, "text": "Homes next to this one. Bomb from the far side."},
		{"t": 39, "text": "Missiles from the ground. Cut to the side."},
		{"t": 77, "text": "Homes on both sides. Line up with care."},
	]
	waves = [
		{"t": 3, "type": "command", "x": 180},
		{"t": 11, "type": "command", "x": 130},
		{"t": 11, "type": "homes", "x": 218},
		{"t": 16, "type": "nest", "x": 280, "squad": false},
		{"t": 21, "type": "command", "x": 250},
		{"t": 21, "type": "homes", "x": 162},
		{"t": 26, "type": "flak", "x": 90},
		{"t": 31, "type": "command", "x": 100},
		{"t": 32.2, "type": "homes", "x": 100},

		{"t": 39, "type": "nest", "x": 280, "squad": false, "seek": true},
		{"t": 43, "type": "command", "x": 200},
		{"t": 43, "type": "homes", "x": 112},
		{"t": 48, "type": "nest", "x": 70, "squad": false},
		{"t": 51.8, "type": "homes", "x": 120},
		{"t": 53, "type": "command", "x": 120},
		{"t": 53, "type": "homes", "x": 208},
		{"t": 57, "type": "nest", "x": 60, "squad": false, "seek": true},
		{"t": 60, "type": "flak", "x": 300},
		{"t": 64, "type": "command", "x": 270},
		{"t": 64, "type": "homes", "x": 182},

		{"t": 76, "type": "nest", "x": 60, "squad": false},
		{"t": 80, "type": "command", "x": 180},
		{"t": 80, "type": "homes", "x": 86},
		{"t": 80, "type": "homes", "x": 274},
		{"t": 85, "type": "nest", "x": 300, "squad": false, "seek": true},
		{"t": 88, "type": "flak", "x": 60},
		{"t": 91, "type": "nest", "x": 180, "squad": false},
		{"t": 95, "type": "nest", "x": 80, "squad": false, "seek": true},
		{"t": 100, "type": "command", "x": 230, "gate": true},
		{"t": 100, "type": "homes", "x": 142},
		{"t": 104, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.friendly == 0 and sim.targets >= 6, "No damage to any homes (your bombs hit them %d times)" % sim.friendly]
