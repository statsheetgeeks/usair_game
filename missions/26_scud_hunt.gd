extends Mission
## CHAPTER 7, MISSION 4: Scud hunt, January to February 1991.
## New skill: search in the dark. The ground shows only inside the night camera's circle. type = "scud" is a
## launcher that fires after "secs" seconds on the screen, and "decoy" is a truck that looks like one.


func _init() -> void:
	name = "Scud Hunt"
	date = "January to February 1991"
	chapter = 7
	intro = "Iraq is firing Scud missiles at cities in Israel and Saudi Arabia. The launchers are trucks that hide by day and move at night. Sweep the desert with your F-15E's night camera and stop them before they launch."
	objectives = [
		"Destroy at least 6 of the 10 launchers",
		"Don't let 3 Scuds launch between checkpoints",
	]
	guide = [
		["f15e", "You can only see the ground inside the camera's circle. Sweep from side to side."],
		["scud", "The ring around a launcher shows how long until it fires. Put it in the middle and press BOMB."],
		["decoy", "Fuel trucks and decoys look much the same. A launcher has a white missile with a red tip."],
		["nest", "Guns shoot at the sound of your engines. Watch for their bullets in the dark."],
	]
	won_title = "A quiet night, for now"
	won_text = "Aircrews reported about 80 launchers destroyed, but a later Air Force study couldn't confirm any. The hunt still kept launchers moving and hiding. On February 25, a Scud hit a barracks in Dhahran, Saudi Arabia, and killed 28 Americans."
	solemn = true
	goal = "scuds"
	goal_label = "Launchers"
	supplies_needed = 6
	jet = true
	unarmed = true
	bombs = true
	bomb_wait = 1.1
	night_view = true
	action = "BOMB"
	plane = "f15e"
	handling = 1.3
	start_y = 0.76
	ground = "res://art/ground/iraq"
	ground_loop = Vector2i(3, 10)
	scroll = 58.0
	altitude = 1.6
	light = Color(0.62, 0.72, 0.8)
	bullet_speed = 1.05
	pace = 1.5
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more guns, which fire 15% faster, and launchers are ready 15% sooner. No repairs at checkpoints.",
		"30% more guns, which fire 30% faster, and launchers are ready 30% sooner. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 36.0, 74.0]
	hints = [
		{"t": 0.4, "text": "Sweep the camera from side to side."},
		{"t": 4, "text": "Launcher somewhere ahead. Find it and press BOMB.", "keys": "Launcher somewhere ahead. Find it and press Space."},
		{"t": 14, "text": "That one may be a decoy. Look for the red tip."},
		{"t": 37, "text": "Two at a time now. Go for the one with less time."},
		{"t": 75, "text": "Guns below. Keep moving."},
	]
	waves = [
		{"t": 3, "type": "scud", "x": 140, "secs": 12},
		{"t": 12, "type": "decoy", "x": 240},
		{"t": 17, "type": "scud", "x": 270, "secs": 12},
		{"t": 22, "type": "nest", "x": 80, "squad": false},
		{"t": 27, "type": "scud", "x": 90, "secs": 12},
		{"t": 29, "type": "decoy", "x": 280},

		{"t": 37, "type": "scud", "x": 110, "secs": 12},
		{"t": 40, "type": "scud", "x": 270, "secs": 14},
		{"t": 42, "type": "nest", "x": 60, "squad": false},
		{"t": 45, "type": "nest", "x": 190, "squad": false},
		{"t": 48, "type": "decoy", "x": 80},
		{"t": 53, "type": "scud", "x": 240, "secs": 11.5},
		{"t": 57, "type": "nest", "x": 90, "squad": false},
		{"t": 60, "type": "decoy", "x": 290},
		{"t": 64, "type": "scud", "x": 130, "secs": 11.5},

		{"t": 74, "type": "nest", "x": 280, "squad": false},
		{"t": 76, "type": "scud", "x": 80, "secs": 11.5},
		{"t": 78, "type": "decoy", "x": 200},
		{"t": 80, "type": "nest", "x": 300, "squad": false},
		{"t": 82, "type": "nest", "x": 120, "squad": false},
		{"t": 87, "type": "scud", "x": 280, "secs": 11.5},
		{"t": 90, "type": "flak", "x": 100},
		{"t": 93, "type": "decoy", "x": 170},
		{"t": 95, "type": "nest", "x": 290, "squad": false},
		{"t": 99, "type": "scud", "x": 150, "secs": 12, "gate": true},
		{"t": 103, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.stopped >= 9, "Destroy 9 of 10 launchers (you got %d)" % sim.stopped]
