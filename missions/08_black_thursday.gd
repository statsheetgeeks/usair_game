extends Mission
## CHAPTER 3, MISSION 1: Black Thursday, the Schweinfurt raid of October 14, 1943.
## New skill: aim the turrets. The stick points every gun in any direction, even behind.
## move = "tail" comes up from behind the formation. type = "burst" is a flak shell among the planes.


func _init() -> void:
	name = "Black Thursday"
	date = "October 14, 1943"
	chapter = 2
	intro = "Your B-17 is one of 291 bombers sent to the ball bearing factories at Schweinfurt. Fighters can only go with you as far as the German border. After that, the formation is on its own."
	objectives = [
		"Bring at least one of the four bombers around you home",
		"Reach the end of the flight",
	]
	guide = [
		["button", "Push the AIM stick to point your turrets in any direction. They keep firing that way when you let go."],
		["b17", "Stay near the other bombers. Their gunners shoot at enemies close to them."],
		["bf109", "Fighters come from every side, and from behind. Turn your guns to meet them."],
		["flak", "Flak shells burst inside the red circles. Slide out of the way."],
	]
	won_title = "Home, for some"
	won_text = "Sixty bombers were shot down that day, and about 600 men were lost. The raids deep into Germany stopped until fighters could go with the bombers all the way."
	solemn = true
	goal = "bombers"
	goal_label = "Bombers"
	plane = "b17"
	handling = 0.85
	turrets = true
	action = "AIM"
	start_y = 0.62
	bombers = true
	gunners = true
	bomber_pic = "b17"
	bomber_size = 0.78
	formation = [Vector2(-118, 330), Vector2(118, 330), Vector2(-74, 200), Vector2(74, 200)]
	bombers_lost = "Every bomber around you was lost. Aim at the fighters that shoot at them first."
	skins = {"scout": "bf109", "twoseater": "me110"}
	ground = "res://art/ground/schweinfurt"
	ground_loop = Vector2i(3, 10)
	scroll = 40.0
	altitude = 2.2
	light = Color(0.96, 0.96, 0.98)
	bullet_speed = 1.15
	pace = 1.75
	checkpoints = [0.0, 40.0, 80.0]
	hints = [
		{"t": 0.4, "text": "Push the AIM stick to point your guns. Fly with your other thumb.", "keys": "Hold Space to aim your guns at the nearest enemy."},
		{"t": 7.0, "text": "The escort has to turn back here. You're on your own."},
		{"t": 20.5, "text": "Fighters behind you. Turn your guns around."},
		{"t": 41.0, "text": "Flak over the target. Leave the red circles."},
	]
	waves = [
		{"t": 0, "type": "friend", "pic": "p47", "x": 36, "y": 0.3, "leave": 7, "way": -1, "size": 0.85},
		{"t": 0, "type": "friend", "pic": "p47", "x": 324, "y": 0.3, "leave": 7.6, "way": 1, "size": 0.85},
		{"t": 9, "type": "scout", "x": 180, "move": "vee", "n": 3},
		{"t": 13, "type": "scout", "move": "crossR", "n": 3, "gap": 0.7},
		{"t": 20, "type": "scout", "x": 160, "move": "tail", "n": 2, "strength": 7},
		{"t": 26, "type": "scout", "move": "flankL", "n": 2, "gap": 1.2},
		{"t": 30, "type": "scout", "x": 180, "move": "raid", "n": 2, "strength": 7},
		{"t": 35, "type": "twoseater", "x": 180},

		{"t": 42, "type": "burst", "n": 5, "gap": 1.1},
		{"t": 45, "type": "burst", "n": 3, "gap": 1.8},
		{"t": 50, "type": "scout", "x": 150, "move": "tail", "n": 2, "strength": 7},
		{"t": 54, "type": "scout", "move": "crossL", "n": 4, "gap": 0.6},
		{"t": 58, "type": "burst", "n": 4, "gap": 1.0},
		{"t": 62, "type": "scout", "x": 180, "move": "raid", "n": 3, "strength": 7},
		{"t": 67, "type": "scout", "move": "flankR", "n": 3, "gap": 1.1},
		{"t": 72, "type": "twoseater", "x": 110},
		{"t": 73, "type": "twoseater", "x": 250},

		{"t": 82, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.6},
		{"t": 86, "type": "scout", "x": 160, "move": "tail", "n": 3, "strength": 7},
		{"t": 91, "type": "scout", "move": "crossR", "n": 4, "gap": 0.6},
		{"t": 95, "type": "scout", "x": 180, "move": "raid", "n": 3, "strength": 7},
		{"t": 100, "type": "scout", "move": "flankL", "n": 3, "gap": 1.1},
		{"t": 101, "type": "scout", "move": "flankR", "n": 3, "gap": 1.1},
		{"t": 106, "type": "twoseater", "x": 180},
		{"t": 108, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 120, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	var home: int = sim.progress()[0]
	return [home >= 3, "Bring 3 of 4 bombers home (%d made it)" % home]
