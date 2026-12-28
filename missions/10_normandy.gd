extends Mission
## CHAPTER 3, MISSION 3: Normandy, June 1944.
## New skill: rockets and bombs. Bullets bounce off strongpoints (type = "bunker"), and only a bomb
## can bring down a bridge. Bridges and trucks place themselves on the road, so they need no x.


func _init() -> void:
	name = "Normandy"
	date = "June 1944"
	chapter = 2
	intro = "The troops are off the beaches, but the roads inland are blocked. Fly low in your P-47, clear the way ahead of them, and cut the bridges that bring up enemy reinforcements."
	objectives = [
		"Destroy the last bridge on the road",
		"Knock out strongpoints and free the squads they have pinned down",
	]
	guide = [
		["button", "Tap for two rockets. Hold until the circle is over the target, then let go to drop a bomb."],
		["bunker", "Bullets bounce off strongpoints. Use rockets or a bomb."],
		["bridge", "Only a bomb can bring down a bridge."],
		["truck", "Trucks don't shoot back. Your guns are enough."],
	]
	won_title = "The road is open"
	won_text = "American fighter-bombers went after bridges, rail lines and roads all summer, so that enemy reinforcements were slow to reach the battle. The troops moved inland, one hedgerow at a time."
	goal = "targets"
	goal_label = "Targets"
	plane = "p47"
	handling = 1.0
	ordnance = true
	action = "ROCKET\nBOMB"
	altitude = 0.6
	start_y = 0.74
	skins = {"scout": "bf109", "twoseater": "me110"}
	ground = "res://art/ground/normandy"
	ground_loop = Vector2i(3, 10)
	light = Color(0.95, 0.97, 0.97)
	bullet_speed = 1.2
	pace = 1.25
	checkpoints = [0.0, 42.0, 84.0]
	hints = [
		{"t": 0.4, "text": "Follow the road inland."},
		{"t": 7.5, "text": "Strongpoint ahead. Tap the red button for rockets.", "keys": "Strongpoint ahead. Tap Space for rockets."},
		{"t": 20.0, "text": "Hold the button until the circle is on the bridge. Then let go.", "keys": "Hold Space until the circle is on the bridge. Then let go."},
	]
	waves = [
		{"t": 5, "type": "nest", "x": 90},
		{"t": 9, "type": "bunker", "x": 255},
		{"t": 14, "type": "truck", "n": 3, "gap": 1.1},
		{"t": 21, "type": "bridge"},
		{"t": 25, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 30, "type": "flak", "x": 80},
		{"t": 32, "type": "bunker", "x": 280},
		{"t": 36, "type": "nest", "x": 100},

		{"t": 44, "type": "bunker", "x": 100},
		{"t": 45, "type": "nest", "x": 265},
		{"t": 50, "type": "truck", "n": 4, "gap": 1.1},
		{"t": 53, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 57, "type": "flak", "x": 290},
		{"t": 60, "type": "bridge"},
		{"t": 65, "type": "twoseater", "x": 180},
		{"t": 68, "type": "bunker", "x": 270},
		{"t": 70, "type": "bunker", "x": 85},
		{"t": 75, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},

		{"t": 86, "type": "nest", "x": 80},
		{"t": 87, "type": "nest", "x": 280},
		{"t": 91, "type": "bunker", "x": 110},
		{"t": 93, "type": "truck", "n": 5, "gap": 1.0},
		{"t": 96, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5},
		{"t": 100, "type": "flak", "x": 290},
		{"t": 101, "type": "flak", "x": 70},
		{"t": 105, "type": "bunker", "x": 260},
		{"t": 110, "type": "bridge", "gate": true},
		{"t": 114, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	var all := sim.progress()
	return [all[0] >= all[1] - 1, "Destroy %d of %d targets (you got %d)" % [all[1] - 1, all[1], all[0]]]
