extends Mission
## CHAPTER 5, MISSION 3: Blackbird, December 22, 1964.
## New skill: fly a difficult new plane. Holding the button speeds up, which heats the engines and makes the
## steering heavier. Each type = "test" is a gate: hold that speed, in Mach numbers, for secs seconds.
## type = "trouble" is an engine that drags the plane to one side: way is -1 for left and 1 for right.


func _init() -> void:
	name = "Blackbird"
	date = "December 22, 1964"
	chapter = 5
	intro = "This is the first flight of the SR-71, built to outrun anything sent after it. Nobody knows yet how it will behave. Take it up over the California desert and find out."
	objectives = [
		"Hold each of the 6 test speeds until the ring fills",
		"Don't let the engines overheat",
	]
	guide = [
		["button", "Hold FASTER to speed up, and let go to slow down. Keep the white line inside the green part of the speed bar."],
		["sr71", "Speed heats the engines, and too much heat costs you a hit. Between tests, slow down to cool off."],
		["storm", "Steer around the storms. The faster you go, the heavier the steering gets."],
		["f104", "If an engine acts up, it drags you to one side. Steer the other way until it clears."],
	]
	won_title = "She flies"
	won_text = "Bob Gilliland took the real SR-71 past 1,000 miles an hour that day. He kept going with a red canopy warning light on, which turned out to be a wiring fault. Later flights went beyond Mach 3."
	goal = "tests"
	goal_label = "Tests done"
	unarmed = true
	jet = true
	throttle = true
	action = "FASTER"
	plane = "sr71"
	start_y = 0.7
	ground = "res://art/ground/mojave"
	ground_loop = Vector2i(3, 10)
	scroll = 110.0
	altitude = 2.6
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more storms, which come 15% faster, and 15% more engine heat. No repairs at checkpoints.",
		"30% more storms, which come 30% faster, and 30% more engine heat. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 34.0, 66.0]
	hints = [
		{"t": 0.4, "text": "Easy does it. Your chase plane is right beside you."},
		{"t": 5.0, "text": "Hold FASTER, then tap it to stay in the green.", "keys": "Hold Space, then tap it to stay in the green."},
		{"t": 20.0, "text": "Storms ahead. Slow down if you need to turn."},
		{"t": 35.0, "text": "Watch the heat. Cool off between tests."},
	]
	waves = [
		{"t": 0.5, "type": "friend", "pic": "f104", "x": 290, "y": 0.66, "leave": 9.0, "way": 1.0},
		{"t": 5, "type": "test", "mach": 0.9, "secs": 3.0, "gate": true},
		{"t": 12, "type": "storm", "x": 90},
		{"t": 14, "type": "storm", "x": 260},
		{"t": 17, "type": "storm", "x": 160, "n": 2, "gap": 2.0},
		{"t": 18, "type": "test", "mach": 1.05, "secs": 3.5, "gate": true},
		{"t": 24, "type": "trouble", "way": -1.0},
		{"t": 27, "type": "storm", "x": 80},
		{"t": 28, "type": "storm", "x": 290},

		{"t": 35, "type": "storm", "x": 200, "n": 2, "gap": 2.2},
		{"t": 36, "type": "test", "mach": 1.2, "secs": 3.5, "gate": true},
		{"t": 38, "type": "storm", "x": 70, "n": 2, "gap": 1.8},
		{"t": 41, "type": "trouble", "way": 1.0},
		{"t": 44, "type": "storm", "x": 280, "n": 2, "gap": 1.6},
		{"t": 50, "type": "storm", "x": 170},
		{"t": 51, "type": "test", "mach": 1.3, "secs": 4.0, "gate": true},
		{"t": 54, "type": "trouble", "way": -1.0},
		{"t": 56, "type": "storm", "x": 90, "n": 2, "gap": 1.6},
		{"t": 58, "type": "storm", "x": 270, "n": 2, "gap": 1.6},

		{"t": 67, "type": "storm", "x": 130, "n": 2, "gap": 1.8},
		{"t": 68, "type": "storm", "x": 310, "n": 2, "gap": 1.8},
		{"t": 69, "type": "test", "mach": 1.4, "secs": 4.0, "gate": true},
		{"t": 72, "type": "trouble", "way": 1.0},
		{"t": 74, "type": "storm", "x": 60, "n": 3, "gap": 1.6},
		{"t": 76, "type": "storm", "x": 230, "n": 3, "gap": 1.6},
		{"t": 84, "type": "storm", "x": 160, "n": 2, "gap": 1.8},
		{"t": 85, "type": "test", "mach": 1.5, "secs": 4.5, "gate": true},
		{"t": 87, "type": "trouble", "way": -1.0},
		{"t": 89, "type": "storm", "x": 280, "n": 2, "gap": 1.6},
		{"t": 95, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.overheats == 0, "Never overheat the engines (it happened %d times)" % sim.overheats]
