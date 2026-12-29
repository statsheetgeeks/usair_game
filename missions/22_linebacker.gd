extends Mission
## CHAPTER 6, MISSION 4: Linebacker II, December 1972.
## New skill: leave a trail. Three B-52s follow a set route behind you. type = "danger" is a stretch of that
## route within reach of missiles, "long" units from end to end. Holding CHAFF fills it with a cloud that
## hides the bombers. A full load lasts 5 seconds, so it can't cover everything.


func _init() -> void:
	name = "Linebacker II"
	date = "December 1972"
	chapter = 6
	intro = "Peace talks have broken down, and B-52s are flying to Hanoi at night. The city has some of the strongest missile defenses in the world. Fly ahead of the bombers and drop chaff, strips of foil that hide them from radar."
	objectives = [
		"Keep at least one B-52 safe to the target",
		"Cover the red stretches of the route with chaff",
	]
	guide = [
		["b52", "The B-52s follow the same path you do. In the red stretches, missiles can reach them."],
		["button", "Hold CHAFF while you fly along a red stretch. The bombers are hidden while they are inside the cloud."],
		["chaff", "Gaps leave them exposed. A full load lasts 5 seconds, so let go outside the red and it refills."],
		["sam", "Missiles come up at you as well. When a red circle appears, get out of it."],
	]
	won_title = "The peace talks resume"
	won_text = "15 B-52s were lost in 11 nights of bombing. North Vietnam counted 1,624 civilians killed. A peace agreement was signed on January 27, 1973, and 591 American prisoners of war came home."
	solemn = true
	goal = "bombers"
	goal_label = "B-52s safe"
	jet = true
	chaff = true
	bombers = true
	formation = [Vector2(0, 176), Vector2(-46, 104), Vector2(46, 104)]
	bomber_pic = "b52"
	bomber_size = 0.56
	bombers_lost = "All three B-52s were lost. Hold CHAFF in the red stretches so that no gaps are left in the cloud."
	action = "CHAFF"
	plane = "f4"
	handling = 1.25
	start_y = 0.5
	floor_y = 0.68
	skins = {"scout": "mig21"}
	ground = "res://art/ground/delta"
	ground_loop = Vector2i(3, 10)
	scroll = 80.0
	altitude = 2.4
	light = Color(0.36, 0.42, 0.66)
	bullet_speed = 1.2
	pace = 1.9
	level_notes = [
		"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
		"15% more enemies and missiles. Enemies fire 15% faster and are 15% tougher. No repairs at checkpoints.",
		"30% more enemies and missiles. Enemies fire 30% faster and are 30% tougher. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "The B-52s are behind you. Lead them in."},
		{"t": 5.0, "text": "Red stretch ahead. Hold CHAFF and fly down the middle.", "keys": "Red stretch ahead. Hold Space and fly down the middle."},
		{"t": 41.0, "text": "Missiles! Leave the red circles, then get back on the route."},
		{"t": 83.0, "text": "Hanoi ahead. Save your chaff for the red."},
	]
	waves = [
		{"t": 4, "type": "danger", "long": 220},
		{"t": 14, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 17, "type": "danger", "long": 260},
		{"t": 25, "type": "sam"},
		{"t": 28, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 31, "type": "danger", "long": 240},

		{"t": 42, "type": "sam", "n": 2, "gap": 1.2},
		{"t": 44, "type": "danger", "long": 300},
		{"t": 49, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 56, "type": "danger", "long": 280},
		{"t": 60, "type": "sam", "n": 3, "gap": 1.0},
		{"t": 66, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 69, "type": "danger", "long": 320},

		{"t": 83, "type": "danger", "long": 300},
		{"t": 86, "type": "sam", "n": 3, "gap": 0.9},
		{"t": 93, "type": "scout", "move": "crossL", "n": 5, "gap": 0.45},
		{"t": 95, "type": "danger", "long": 340},
		{"t": 101, "type": "sam", "n": 4, "gap": 0.8},
		{"t": 107, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5},
		{"t": 109, "type": "danger", "long": 340},
		{"t": 114, "type": "sam", "n": 3, "gap": 0.8},
		{"t": 124, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.progress()[0] == 3, "Bring all three B-52s through (%d made it)" % sim.progress()[0]]
