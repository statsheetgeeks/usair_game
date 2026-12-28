extends Mission
## MISSION 4: Meuse-Argonne, early November 1918.
## New skill: give a wingman orders. Tap an enemy and the wingman hunts it until it is gone.
## Waves with move = "raid" or at_bombers = true attack the three bombers instead of you.


func _init() -> void:
	name = "Meuse-Argonne"
	date = "Early November 1918"
	intro = "Three Allied day bombers are heading for the last railway line. Clear their path with the help of your wingman."
	objectives = [
		"Bring at least one of the three bombers home",
		"Shoot down the two aces at the end",
	]
	guide = [
		["wingman", "Tap an enemy to send your wingman after it."],
		["scout", "Some planes and guns go for the bombers instead of you. Deal with those first."],
		["ace", "Two aces come together. Send your wingman after one and take the other."],
	]
	won_title = "The guns fall silent"
	won_text = "The fighting stopped at 11 a.m. on November 11, 1918. The first chapter is over, and everyone still flying gets to go home."
	goal = "bombers"
	goal_label = "Bombers"
	start_y = 0.6
	wingman = true
	bombers = true
	ground = "res://art/ground/meuse"
	ground_loop = Vector2i(3, 10)
	bullet_speed = 1.28
	pace = 1.8
	light = Color(0.95, 0.95, 0.92)
	checkpoints = [0.0, 45.0, 92.0]
	hints = [
		{"t": 0.4, "text": "Keep the three bombers behind you safe."},
		{"t": 5.0, "text": "Tap an enemy to send your wingman after it.", "keys": "Click an enemy, or press Space, to send your wingman."},
		{"t": 26.0, "text": "That gun is aiming at the bombers. Send your wingman."},
		{"t": 93.0, "text": "Two aces. Take one each."},
	]
	waves = [
		{"t": 4, "type": "scout", "x": 180, "move": "raid", "n": 2, "strength": 8},
		{"t": 15, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 20, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 25, "type": "flak", "x": 280, "at_bombers": true},
		{"t": 27, "type": "scout", "x": 100, "move": "raid", "n": 2, "strength": 8},
		{"t": 34, "type": "twoseater", "x": 110},
		{"t": 35, "type": "twoseater", "x": 250},
		{"t": 38, "type": "scout", "move": "flankR", "n": 2, "gap": 1.2},
		{"t": 40, "type": "nest", "x": 180, "squad": false},

		{"t": 43, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5},
		{"t": 47, "type": "scout", "x": 180, "move": "raid", "n": 3, "strength": 8},
		{"t": 50, "type": "scout", "x": 180, "move": "dive", "n": 3, "gap": 0.9},
		{"t": 56, "type": "twoseater", "x": 180},
		{"t": 60, "type": "flak", "x": 80, "at_bombers": true},
		{"t": 61, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 64, "type": "scout", "move": "flankL", "n": 3, "gap": 1.2},
		{"t": 66, "type": "scout", "x": 250, "move": "raid", "n": 2, "strength": 8},
		{"t": 72, "type": "flak", "x": 290, "at_bombers": true},
		{"t": 73, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5},
		{"t": 74, "type": "twoseater", "x": 120},
		{"t": 76, "type": "nest", "x": 60, "squad": false},
		{"t": 77, "type": "nest", "x": 220, "squad": false},
		{"t": 80, "type": "scout", "x": 180, "move": "raid", "n": 3, "strength": 8},
		{"t": 84, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 86, "type": "scout", "move": "flankR", "n": 2, "gap": 1.2},
		{"t": 87, "type": "twoseater", "x": 110},
		{"t": 88, "type": "twoseater", "x": 250},

		{"t": 95, "type": "ace", "x": 180, "n": 2, "strength": 130},
	]


func medal(sim: Sim) -> Array:
	var home: int = sim.progress()[0]
	return [home == 3, "Bring all 3 bombers home (%d made it)" % home]
