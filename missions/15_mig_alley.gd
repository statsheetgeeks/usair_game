extends Mission
## CHAPTER 4, MISSION 3: MiG Alley, 1952.
## New skill: enemies from behind. type = "mig" slides in on your tail and fires. The BRAKE button sends it
## past you, where you can shoot it. Fuel lasts for the flight, and every use of the brake costs a little.
## floor_y keeps the plane far enough up the screen to leave room behind it.


func _init() -> void:
	name = "MiG Alley"
	date = "1952"
	chapter = 4
	intro = "Jets have changed everything. Along the Yalu River, MiG-15s dive on the slower fighter-bombers headed for the front. Your F-86 Sabre has the fuel for about 20 minutes there. Keep the MiGs busy."
	objectives = [
		"Hold off the MiGs until the fighter-bombers are clear",
		"Get home before your fuel runs out",
	]
	guide = [
		["mig15", "MiGs come from behind. Green arrows under your plane mean one is on your tail."],
		["button", "Press BRAKE and it flies past you. Now you're behind it, so line up and fire."],
		["f86", "Slide sideways to spoil its aim while the brake gets ready again."],
		["f84", "Each use of BRAKE burns fuel. The white mark on the fuel bar is what you need to get home."],
	]
	won_title = "Clear skies below"
	won_text = "The Yalu was about 200 miles from the Sabres' bases, so flights took turns to keep the area covered. The fighting there went on until the armistice of July 27, 1953."
	goal = "migs"
	goal_label = "MiGs down"
	plane = "f86"
	handling = 1.35
	start_y = 0.56
	floor_y = 0.66
	brakes = true
	jet = true
	action = "BRAKE"
	fuel = 165.0
	skins = {"scout": "mig15", "mig": "mig15"}
	ground = "res://art/ground/yalu"
	ground_loop = Vector2i(3, 10)
	scroll = 150.0
	altitude = 2.4
	bullet_speed = 1.3
	pace = 2.3
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Fighter-bombers below. Keep the MiGs away from them."},
		{"t": 5.5, "text": "MiG behind you! Press BRAKE and it will fly past.", "keys": "MiG behind you! Press Space and it will fly past."},
		{"t": 41.0, "text": "Now they come in pairs."},
		{"t": 83.0, "text": "Watch your fuel. Save the brake for when you need it."},
	]
	waves = [
		{"t": 1, "type": "friend", "pic": "f84", "x": 90, "y": 0.8, "leave": 3.0, "size": 0.55},
		{"t": 1, "type": "friend", "pic": "f84", "x": 140, "y": 0.86, "leave": 3.0, "size": 0.55},
		{"t": 4, "type": "mig", "x": 180},
		{"t": 14, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 18, "type": "mig", "x": 80},
		{"t": 25, "type": "scout", "move": "crossR", "n": 4, "gap": 0.45},
		{"t": 29, "type": "mig", "x": 280},

		{"t": 41, "type": "friend", "pic": "f84", "x": 260, "y": 0.8, "leave": 3.0, "size": 0.55},
		{"t": 41, "type": "friend", "pic": "f84", "x": 310, "y": 0.86, "leave": 3.0, "size": 0.55},
		{"t": 42, "type": "mig", "x": 180, "n": 2, "gap": 0.6},
		{"t": 52, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 57, "type": "mig", "x": 90},
		{"t": 61, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 67, "type": "mig", "x": 260, "n": 2, "gap": 0.6},
		{"t": 76, "type": "scout", "move": "crossL", "n": 4, "gap": 0.45},

		{"t": 84, "type": "mig", "x": 100, "n": 2, "gap": 0.6},
		{"t": 91, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 95, "type": "mig", "x": 270},
		{"t": 101, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 105, "type": "mig", "x": 180, "n": 2, "gap": 0.6},
		{"t": 112, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 121, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.downed >= 8, "Shoot down 8 of %d MiGs (you got %d)" % [sim.total("mig"), sim.downed]]
