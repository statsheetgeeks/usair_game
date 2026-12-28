extends Mission
## MISSION 3: The Lost Battalion, October 6, 1918.
## New skill: drop supplies on a target. Hold the button to fly low and slow, let go to drop.
## A pocket is a group of the trapped men. The last one is a gate: it comes round again until
## enough supplies have arrived. Nests here have squad = false, so nobody is pinned beside them.


func _init() -> void:
	name = "The Lost Battalion"
	date = "October 6, 1918"
	intro = "Hundreds of Americans are cut off in the Argonne Forest without food or ammunition. Find them under the trees and drop supplies in a heavy two-seat DH-4."
	objectives = [
		"Find the cut-off soldiers under the trees",
		"Drop supplies to at least 3 of the 5 groups",
	]
	guide = [
		["soldier", "Mirror flashes among the trees show where the men are."],
		["button", "Hold DROP to fly low. Let go when the circle is over the men."],
		["nest", "Ground guns fire faster while you fly low, so don't stay down."],
		["dh4", "Your observer shoots at planes beside and behind you."],
	]
	won_title = "They can hold on"
	won_text = "Relief reached the battalion on the evening of October 7. The next day about 190 men walked out, and 260 more were carried to safety."
	goal = "supplies"
	goal_label = "Supplied"
	start_y = 0.66
	plane = "dh4"
	handling = 0.8
	rear_gunner = true
	supplies = true
	action = "DROP"
	supplies_needed = 3
	ground = "res://art/ground/argonne"
	ground_loop = Vector2i(3, 10)
	bullet_speed = 1.12
	pace = 1.5
	light = Color(0.93, 0.95, 0.97)
	checkpoints = [0.0, 42.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Look for mirror flashes among the trees."},
		{"t": 6.0, "text": "Hold DROP to fly low. Let go when the circle is over the men.", "keys": "Hold Space to fly low. Let go when the circle is over the men."},
		{"t": 19.5, "text": "Your observer shoots at planes beside and behind you."},
		{"t": 43.0, "text": "Ground guns fire faster when you fly low."},
	]
	waves = [
		{"t": 5, "type": "pocket", "x": 180},
		{"t": 15, "type": "nest", "x": 90, "squad": false},
		{"t": 19, "type": "scout", "move": "flankL", "n": 2, "gap": 1.4},
		{"t": 25, "type": "pocket", "x": 265},
		{"t": 27, "type": "nest", "x": 130, "squad": false},
		{"t": 34, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 37, "type": "scout", "move": "flankL", "n": 2, "gap": 1.0},

		{"t": 45, "type": "nest", "x": 60, "squad": false},
		{"t": 46, "type": "nest", "x": 200, "squad": false},
		{"t": 48, "type": "pocket", "x": 115},
		{"t": 55, "type": "scout", "move": "flankR", "n": 3, "gap": 1.3},
		{"t": 60, "type": "twoseater", "x": 180},
		{"t": 63, "type": "scout", "move": "crossL", "n": 3, "gap": 0.5},
		{"t": 66, "type": "nest", "x": 290, "squad": false},
		{"t": 68, "type": "pocket", "x": 215},
		{"t": 69, "type": "nest", "x": 110, "squad": false},
		{"t": 75, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.6},

		{"t": 84, "type": "scout", "move": "flankL", "n": 2, "gap": 1.4},
		{"t": 85, "type": "scout", "move": "flankR", "n": 2, "gap": 1.4},
		{"t": 88, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 91, "type": "twoseater", "x": 110},
		{"t": 92, "type": "twoseater", "x": 255},
		{"t": 97, "type": "nest", "x": 80, "squad": false},
		{"t": 98, "type": "nest", "x": 280, "squad": false},
		{"t": 100, "type": "pocket", "x": 180, "gate": true},
		{"t": 103, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.supplied >= 5, "Supply all 5 groups (you supplied %d)" % sim.supplied]
