extends Mission
## MISSION 1: St. Mihiel, September 1918.
## The whole level is the list of waves. Each line says WHEN (t, in seconds), WHAT (type)
## and WHERE (x: 0 = left edge, 360 = right edge). Change a number, press play, and the level changes.
##
## Types: scout, twoseater, ace, balloon, nest (gun nest with a trapped squad), flak (artillery).
## Scouts also take a move (swoop, vee, dive, crossL, crossR), n (how many) and gap (seconds between them).


func _init() -> void:
	name = "St. Mihiel"
	date = "September 12, 1918"
	intro = "Fly a scout biplane in support of the infantry, clear the gun nests and get the squads moving."
	objectives = [
		"Destroy gun nests to free the squads pinned down beside them",
		"Shoot down the enemy ace at the end",
	]
	guide = [
		["player", "Drag anywhere to fly. Your guns fire on their own."],
		["flak", "Artillery marks its target with a red circle. Get out before it bursts."],
		["crate", "Crates widen your fire. A blue cross repairs one hit."],
		["ace", "The ace changes its attack as it takes damage. Dodge first, then shoot."],
	]
	won_title = "The line is moving"
	ground = "res://art/ground/st_mihiel"
	ground_loop = Vector2i(15, 17)
	scroll = 55.0
	checkpoints = [0.0, 50.0, 106.0]
	hints = [
		{ "t": 0.4, "text": "Drag anywhere to fly. Your guns fire on their own.", "keys": "Arrow keys to fly. Your guns fire on their own." },
		{ "t": 5.2, "text": "That gun nest has a squad pinned down. Destroy it." },
		{ "t": 51, "text": "Artillery ahead. Leave the red circles before they burst." },
		{ "t": 106.5, "text": "Enemy ace. Dodge first, then shoot." },
	]
	waves = [
		{ "t": 3, "type": "nest", "x": 180 },
		{ "t": 10, "type": "scout", "x": 180, "move": "swoop", "n": 3, "gap": 0.6 },
		{ "t": 14, "type": "nest", "x": 90 },
		{ "t": 16, "type": "nest", "x": 270 },
		{ "t": 20, "type": "scout", "x": 180, "move": "vee", "n": 5 },
		{ "t": 26, "type": "twoseater", "x": 180 },
		{ "t": 31, "type": "nest", "x": 70 },
		{ "t": 33, "type": "nest", "x": 210 },
		{ "t": 36, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5 },
		{ "t": 40, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5 },
		{ "t": 43, "type": "balloon", "x": 255 },
		{ "t": 44, "type": "nest", "x": 110 },

		{ "t": 52, "type": "scout", "x": 180, "move": "dive", "n": 3, "gap": 0.9 },
		{ "t": 55, "type": "flak", "x": 100 },
		{ "t": 57, "type": "nest", "x": 265 },
		{ "t": 62, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5 },
		{ "t": 67, "type": "twoseater", "x": 100 },
		{ "t": 69, "type": "twoseater", "x": 260 },
		{ "t": 74, "type": "flak", "x": 280 },
		{ "t": 75, "type": "nest", "x": 90 },
		{ "t": 77, "type": "nest", "x": 195 },
		{ "t": 79, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8 },
		{ "t": 84, "type": "balloon", "x": 85 },
		{ "t": 87, "type": "balloon", "x": 275 },
		{ "t": 88, "type": "flak", "x": 180 },
		{ "t": 92, "type": "scout", "move": "crossR", "n": 3, "gap": 0.5 },
		{ "t": 93, "type": "scout", "move": "crossL", "n": 3, "gap": 0.5 },
		{ "t": 95, "type": "nest", "x": 125 },
		{ "t": 97, "type": "nest", "x": 245 },
		{ "t": 108, "type": "ace", "x": 180 },
	]
