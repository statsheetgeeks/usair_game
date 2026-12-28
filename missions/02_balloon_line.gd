extends Mission
## MISSION 2: Balloon line, late September 1918.
## New skill: hit and get out. The guns around each balloon get fiercer the longer you stay close.
## A wave with gate = true holds the mission until it is dealt with. A balloon that slips past comes back.


func _init() -> void:
	name = "Balloon line"
	date = "Late September 1918"
	intro = "Enemy balloons are guiding artillery onto our troops. Burn all three before dark."
	objectives = [
		"Burn all three guarded balloons",
	]
	guide = [
		["balloon", "Get inside the ring to burn a balloon. From farther away your bullets do nothing."],
		["flak", "The longer you stay close, the faster its guns fire. Back off when the ring turns red and let them cool down."],
		["player", "If a balloon slips past, you circle around for another pass."],
	]
	won_title = "The sky is blind"
	won_text = "With the balloons gone, the enemy guns can no longer see our troops."
	goal = "balloons"
	goal_label = "Balloons"
	ground = "res://art/ground/balloon_line"
	ground_loop = Vector2i(3, 10)
	bullet_speed = 1.06
	pace = 1.05
	light = Color(0.96, 0.79, 0.76)
	checkpoints = [0.0, 34.0, 66.0]
	hints = [
		{"t": 0.4, "text": "Three balloons to burn before dark."},
		{"t": 14.5, "text": "Get inside the ring to burn it. Get out when the ring turns red."},
		{"t": 34.5, "text": "Balloon guns cool down while you stay away."},
	]
	waves = [
		{"t": 3, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 9, "type": "flak", "x": 270},
		{"t": 14, "type": "balloon", "x": 180, "guarded": true, "strength": 70, "gate": true},

		{"t": 17, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 21, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5},
		{"t": 25, "type": "twoseater", "x": 180},
		{"t": 36, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 41, "type": "flak", "x": 90},
		{"t": 45, "type": "balloon", "x": 250, "guarded": true, "strength": 95, "gate": true},

		{"t": 48, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5},
		{"t": 54, "type": "twoseater", "x": 110},
		{"t": 56, "type": "twoseater", "x": 250},
		{"t": 68, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 73, "type": "flak", "x": 280},
		{"t": 74, "type": "flak", "x": 80},
		{"t": 78, "type": "balloon", "x": 130, "guarded": true, "strength": 120, "gate": true},
		{"t": 78, "type": "scout", "x": 180, "move": "dive", "n": 3, "gap": 2.5},
		{"t": 81, "type": "scout", "x": 180, "move": "swoop", "n": 6, "gap": 0.45},
		{"t": 91, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.passes == 0, "Burn every balloon on the first pass (extra passes: %d)" % sim.passes]
