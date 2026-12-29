extends Mission
## CHAPTER 3, MISSION 4: Leyte, October to December 1944.
## New skill: intercept fast divers. type = "diver" lines up at the top, shows its path as a red line,
## then dives into the ship farthest up the screen. It has to be shot down on the way.


func _init() -> void:
	name = "Leyte"
	date = "November 1944"
	chapter = 2
	intro = "American troops have landed in the Philippines, and everything they need comes by ship. Enemy pilots have begun crashing their planes into the ships on purpose."
	objectives = [
		"Shoot down diving planes before they reach the ships",
		"Stay in the fight until the ships are through",
	]
	guide = [
		["zero", "A red line shows where a diving plane is headed. Get onto the line and fire up it."],
		["p38", "Your P-38 is quick, and all its guns are in the nose. Aim with the middle of the plane."],
		["ship", "One crash sets a ship on fire. Go for the plane that has already started its dive."],
	]
	won_title = "The supplies get through"
	won_text = "The first 34 P-38s landed on Leyte on October 27, 1944, a week after the troops. Their pilots spent the weeks that followed defending the ships and the men ashore."
	solemn = true
	goal = "ships"
	goal_label = "Ships safe"
	plane = "p38"
	handling = 1.3
	start_y = 0.7
	skins = {"scout": "zero", "twoseater": "kate", "diver": "zero"}
	ground = "res://art/ground/gulf"
	ground_loop = Vector2i(3, 10)
	light = Color(1.0, 0.98, 0.94)
	bullet_speed = 1.28
	pace = 1.85
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Keep the supply ships safe."},
		{"t": 5.0, "text": "The red line shows where that plane is headed. Get in its way."},
		{"t": 43.0, "text": "Watch both sides. There's more than one ship now."},
	]
	waves = [
		{"t": 1, "type": "ship", "x": 180},
		{"t": 6, "type": "diver", "x": 90},
		{"t": 11, "type": "diver", "x": 280},
		{"t": 14, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 18, "type": "ship", "x": 290},
		{"t": 22, "type": "diver", "x": 200},
		{"t": 25, "type": "diver", "x": 90},
		{"t": 28, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 33, "type": "twoseater", "x": 180},

		{"t": 42, "type": "ship", "x": 70},
		{"t": 46, "type": "diver", "x": 260},
		{"t": 48, "type": "ship", "x": 292},
		{"t": 50, "type": "diver", "x": 60},
		{"t": 53, "type": "diver", "x": 180},
		{"t": 55, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 58, "type": "diver", "x": 300},
		{"t": 63, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 68, "type": "twoseater", "x": 110},
		{"t": 69, "type": "twoseater", "x": 250},
		{"t": 73, "type": "scout", "move": "flankR", "n": 3, "gap": 1.1},

		{"t": 84, "type": "ship", "x": 180},
		{"t": 87, "type": "diver", "x": 300},
		{"t": 90, "type": "diver", "x": 60},
		{"t": 92, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 95, "type": "ship", "x": 286},
		{"t": 98, "type": "diver", "x": 120, "n": 2, "gap": 1.8},
		{"t": 103, "type": "diver", "x": 240, "n": 2, "gap": 1.8},
		{"t": 105, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5},
		{"t": 110, "type": "twoseater", "x": 180},
		{"t": 123, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.ships_safe >= 5, "Save 5 of 6 ships (you saved %d)" % sim.ships_safe]
