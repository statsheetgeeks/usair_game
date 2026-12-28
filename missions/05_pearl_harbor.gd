extends Mission
## CHAPTER 2, MISSION 1: Pearl Harbor, December 7, 1941.
## New skill: limited ammunition. The guns fire only when an enemy is ahead, and each load runs out.
## Hold LAND over a grass strip to rearm. If the guns run dry, another strip always comes along.
## Dive bombers (type = "val", move = "bomb") go for the ships in the harbor.


func _init() -> void:
	name = "Pearl Harbor"
	date = "December 7, 1941"
	chapter = 1
	intro = "The harbor is under attack. You're one of the few pilots to get off the ground, from a small grass strip."
	objectives = [
		"Stop the dive bombers before they reach the ships",
		"Stay in the fight until the raid is over",
	]
	guide = [
		["p40", "Your guns fire only when an enemy is straight ahead, and your ammunition runs out."],
		["button", "Fly over a grass strip and hold LAND to rearm. Landing also repairs one hit."],
		["val", "Dive bombers go for the ships. Shoot them down before the other planes."],
	]
	won_title = "You got up there"
	won_text = "George Welch and Kenneth Taylor took off from a grass strip that morning in two P-40s, and landed to rearm so they could keep fighting."
	goal = "ships"
	goal_label = "Ships safe"
	plane = "p40"
	handling = 1.05
	ammo = 65
	action = "LAND"
	start_y = 0.68
	skins = {"scout": "zero", "twoseater": "kate"}
	ground = "res://art/ground/oahu"
	ground_loop = Vector2i(3, 10)
	light = Color(1.0, 0.97, 0.92)
	bullet_speed = 1.18
	pace = 1.35
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Stop the dive bombers before they reach the ships."},
		{"t": 6.0, "text": "Your guns fire only when an enemy is ahead. Watch your ammo."},
		{"t": 17.5, "text": "Fly over the grass strip and hold LAND to rearm.", "keys": "Fly over the grass strip and hold Space to rearm."},
	]
	waves = [
		{"t": 1, "type": "ship", "x": 292},
		{"t": 3, "type": "val", "x": 180, "move": "bomb"},
		{"t": 7, "type": "val", "x": 110, "move": "bomb"},
		{"t": 9, "type": "scout", "x": 150, "move": "swoop", "n": 3, "gap": 0.6},
		{"t": 13, "type": "ship", "x": 300},
		{"t": 15, "type": "val", "x": 240, "move": "bomb", "n": 2, "gap": 1.4},
		{"t": 16, "type": "strip", "x": 84},
		{"t": 19, "type": "val", "x": 130, "move": "bomb", "n": 2, "gap": 1.5},
		{"t": 27, "type": "twoseater", "x": 160},
		{"t": 33, "type": "scout", "x": 180, "move": "vee", "n": 5},

		{"t": 42, "type": "ship", "x": 286},
		{"t": 44, "type": "val", "x": 90, "move": "bomb", "n": 2, "gap": 1.6},
		{"t": 47, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 52, "type": "strip", "x": 84},
		{"t": 55, "type": "ship", "x": 304},
		{"t": 57, "type": "val", "x": 200, "move": "bomb", "n": 4, "gap": 1.3},
		{"t": 63, "type": "twoseater", "x": 120},
		{"t": 65, "type": "twoseater", "x": 235},
		{"t": 68, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 73, "type": "strip", "x": 84},

		{"t": 84, "type": "ship", "x": 290},
		{"t": 86, "type": "val", "x": 120, "move": "bomb", "n": 4, "gap": 1.2},
		{"t": 88, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5},
		{"t": 95, "type": "strip", "x": 84},
		{"t": 97, "type": "ship", "x": 300},
		{"t": 99, "type": "val", "x": 180, "move": "bomb", "n": 5, "gap": 1.1},
		{"t": 101, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5},
		{"t": 107, "type": "twoseater", "x": 110},
		{"t": 108, "type": "twoseater", "x": 230},
		{"t": 120, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.ships_safe >= 5, "Save 5 of 6 ships (you saved %d)" % sim.ships_safe]
