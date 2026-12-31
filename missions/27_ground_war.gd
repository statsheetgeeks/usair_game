extends Mission
## CHAPTER 7, MISSION 5: Ground offensive, February 24 to 28, 1991.
## New skill: choose targets under time pressure. Four friendly tanks drive below you. Each type = "t72" or
## "spg" fires at them every "secs" seconds, as its ring shows.


func _init() -> void:
	name = "Ground Offensive"
	date = "February 24 to 28, 1991"
	chapter = 7
	intro = "After more than five weeks in the air, the ground war starts. American tanks are racing across the desert, and they won't stop for you. In your A-10, get rid of whatever can hurt them next."
	objectives = [
		"Keep at least one of the 4 tanks moving",
	]
	guide = [
		["m1", "Your tanks keep driving at the bottom of the screen."],
		["t72", "The ring around each enemy tank shows how long until it fires. Go for the shortest one first."],
		["spg", "Artillery takes fewer hits than a tank but fires more often."],
		["nest", "Later, troops fire missiles at you. They turn slowly, so cut to the side."],
		["button", "Your gun handles one at a time. For a second one, wait for the green marks and press MAVERICK."],
	]
	won_title = "Kuwait is free"
	won_text = "The ground offensive ended after 100 hours. A-10 crews claimed 987 tanks and 926 artillery pieces. In one terrible mistake, missiles from A-10s killed nine British soldiers."
	solemn = true
	goal = "bombers"
	goal_label = "Tanks"
	missiles = "maverick"
	jet = true
	bombers = true
	bomber_pic = "m1"
	formation = [Vector2(-112, 186), Vector2(-40, 212), Vector2(40, 212), Vector2(112, 186)]
	bombers_lost = "All 4 tanks were lost. Go first to the enemy with the shortest ring."
	action = "MAVERICK"
	plane = "a10"
	handling = 1.15
	start_y = 0.62
	floor_y = 0.8
	skins = {"scout": "mig29"}
	ground = "res://art/ground/iraq"
	ground_loop = Vector2i(3, 10)
	scroll = 46.0
	altitude = 0.8
	light = Color(0.86, 0.82, 0.78)
	bullet_speed = 1.0
	pace = 1.35
	level_notes = [
		"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
		"15% more enemies, which fire 15% faster. No repairs at checkpoints.",
		"30% more enemies, which fire 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 36.0, 76.0]
	hints = [
		{"t": 0.4, "text": "Your tanks are moving. Clear the way."},
		{"t": 4, "text": "Enemy tank. Destroy it before its ring runs out."},
		{"t": 12, "text": "Two at once. Use a MAVERICK on one of them.", "keys": "Two at once. Use Space to fire a missile at one of them."},
		{"t": 37, "text": "Smoke from burning oil wells. Keep going."},
		{"t": 77, "text": "They're dug in ahead. Shortest ring first."},
	]
	waves = [
		{"t": 3, "type": "t72", "x": 180, "secs": 8},
		{"t": 7, "type": "nest", "x": 280, "squad": false},
		{"t": 11, "type": "t72", "x": 100, "secs": 7.5},
		{"t": 12, "type": "spg", "x": 270, "secs": 6.5},
		{"t": 16, "type": "nest", "x": 190, "squad": false},
		{"t": 20, "type": "t72", "x": 80, "secs": 7.5},
		{"t": 21, "type": "t72", "x": 250, "secs": 8.5},
		{"t": 24, "type": "flak", "x": 300},
		{"t": 27, "type": "nest", "x": 60, "squad": false},
		{"t": 29, "type": "spg", "x": 150, "secs": 6.5},
		{"t": 30, "type": "t72", "x": 280, "secs": 8},

		{"t": 37, "type": "fog", "n": 5, "gap": 2.2},
		{"t": 37, "type": "t72", "x": 110, "secs": 7.5},
		{"t": 38, "type": "t72", "x": 260, "secs": 8.5},
		{"t": 42, "type": "nest", "x": 180, "squad": false, "seek": true},
		{"t": 46, "type": "spg", "x": 60, "secs": 6},
		{"t": 47, "type": "t72", "x": 220, "secs": 7.5},
		{"t": 50, "type": "nest", "x": 120, "squad": false},
		{"t": 52, "type": "spg", "x": 300, "secs": 6},
		{"t": 53, "type": "t72", "x": 130, "secs": 7.5},
		{"t": 56, "type": "flak", "x": 240},
		{"t": 59, "type": "nest", "x": 290, "squad": false},
		{"t": 62, "type": "t72", "x": 70, "secs": 7.5},
		{"t": 63, "type": "spg", "x": 190, "secs": 6},
		{"t": 65, "type": "t72", "x": 290, "secs": 8.5},

		{"t": 76, "type": "t72", "x": 90, "secs": 7.5},
		{"t": 77, "type": "spg", "x": 200, "secs": 6},
		{"t": 78, "type": "t72", "x": 290, "secs": 9},
		{"t": 82, "type": "nest", "x": 60, "squad": false},
		{"t": 84, "type": "nest", "x": 240, "squad": false},
		{"t": 86, "type": "t72", "x": 150, "secs": 7},
		{"t": 87, "type": "spg", "x": 260, "secs": 6},
		{"t": 90, "type": "flak", "x": 100},
		{"t": 93, "type": "nest", "x": 300, "squad": false, "seek": true},
		{"t": 95, "type": "t72", "x": 220, "secs": 7},
		{"t": 96, "type": "t72", "x": 80, "secs": 8.5},
		{"t": 97, "type": "spg", "x": 300, "secs": 6},
		{"t": 99, "type": "nest", "x": 150, "squad": false},
		{"t": 112, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.progress()[0] == 4, "Keep all 4 tanks moving (%d made it)" % sim.progress()[0]]
