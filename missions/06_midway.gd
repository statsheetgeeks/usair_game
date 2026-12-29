extends Mission
## CHAPTER 2, MISSION 2: Midway, June 4, 1942.
## New skill: hold a steady torpedo run. Hold the button and stop moving sideways until the lines meet,
## then let go. Each carrier is a gate: it stays until a good run makes it turn away.


func _init() -> void:
	name = "Midway"
	date = "June 4, 1942"
	chapter = 1
	intro = "Four Army B-26s are sent against the enemy carriers with torpedoes, a job they were never built for. Skim the sea, hold your line and make the carriers turn away."
	objectives = [
		"Make all three enemy carriers turn away with torpedo runs",
	]
	guide = [
		["button", "Hold TORPEDO and stop moving sideways until the two lines meet. Then let go to drop."],
		["carrier", "The carrier keeps moving, so aim a little ahead of her."],
		["torpedo", "Missed? Line up again. A carrier stays until a torpedo run turns her away."],
		["b26", "You can still move up and down during a run. Your gunners cover the sides and rear."],
	]
	won_title = "You held your line"
	won_text = "Two of the four B-26s made it back to Midway, both too badly damaged to fly again. Navy dive bombers struck the carriers later that morning."
	solemn = true
	goal = "runs"
	goal_label = "Good runs"
	plane = "b26"
	handling = 0.8
	rear_gunner = true
	torpedoes = true
	action = "TORPEDO"
	altitude = 0.4
	start_y = 0.66
	skins = {"scout": "zero"}
	ground = "res://art/ground/pacific"
	ground_loop = Vector2i(3, 10)
	bullet_speed = 1.12
	pace = 1.1
	checkpoints = [0.0, 32.0, 66.0]
	hints = [
		{"t": 0.4, "text": "Stay low. The enemy fleet is ahead."},
		{"t": 18.0, "text": "Hold TORPEDO and keep still until the lines meet. Then let go.", "keys": "Hold Space and keep still until the lines meet. Then let go."},
		{"t": 33.0, "text": "She keeps moving, so aim a little ahead of her."},
	]
	waves = [
		{"t": 3, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 7, "type": "destroyer", "x": 90},
		{"t": 12, "type": "scout", "move": "flankR", "n": 2, "gap": 1.3},
		{"t": 18, "type": "carrier", "x": 180, "gate": true},

		{"t": 20, "type": "scout", "x": 180, "move": "dive", "n": 3, "gap": 0.9},
		{"t": 34, "type": "destroyer", "x": 270},
		{"t": 38, "type": "scout", "move": "flankL", "n": 3, "gap": 1.2},
		{"t": 43, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 48, "type": "destroyer", "x": 70},
		{"t": 51, "type": "carrier", "x": 190, "gate": true},
		{"t": 51, "type": "scout", "move": "flankR", "n": 2, "gap": 2.0},

		{"t": 55, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 68, "type": "destroyer", "x": 60},
		{"t": 69, "type": "destroyer", "x": 300},
		{"t": 74, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 80, "type": "scout", "move": "flankL", "n": 2, "gap": 1.3},
		{"t": 84, "type": "carrier", "x": 170, "gate": true},
		{"t": 84, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 2.2},
		{"t": 87, "type": "scout", "move": "flankR", "n": 3, "gap": 1.2},
		{"t": 88, "type": "scout", "move": "flankL", "n": 3, "gap": 1.2},
		{"t": 100, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.wasted == 0, "Drop no torpedo wide (went wide: %d)" % sim.wasted]
