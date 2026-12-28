extends Mission
## CHAPTER 3, MISSION 2: Escort to Berlin, March 1944.
## New skill: protect something that moves. The bombers wander across the screen inside a ring, and
## attackers (move = "hunt") only shoot once they are inside it. from is top, left, right or below.


func _init() -> void:
	name = "Escort to Berlin"
	date = "March 8, 1944"
	chapter = 2
	intro = "After the losses over Schweinfurt, the bombers have a new escort. Your P-51 can fly all the way to Berlin and back. This time, no crew has to go alone."
	objectives = [
		"Bring at least one of the three bombers home",
		"Reach the end of the flight",
	]
	guide = [
		["b17", "The bombers keep moving, so stay with them."],
		["fw190", "Attackers shoot at the bombers once they are inside the white ring. Stop them before they reach it."],
		["p51", "Your guns point straight ahead. Drop below an attacker to line up on it."],
		["flak", "Flak shells burst inside the red circles. Slide out of the way, and don't lead them to the bombers."],
	]
	won_title = "All the way and back"
	won_text = "On March 8, 1944, 174 P-51s flew with the bombers to Berlin. With fighters beside them the whole way, the crews had a better chance of coming home."
	goal = "bombers"
	goal_label = "Bombers"
	plane = "p51"
	handling = 1.15
	start_y = 0.8
	bombers = true
	roam = true
	bomber_pic = "b17"
	bomber_size = 0.6
	formation = [Vector2(0, -34), Vector2(-44, 22), Vector2(44, 22)]
	bombers_lost = "All three bombers were lost. Go for the planes nearest the white ring first."
	skins = {"scout": "fw190", "twoseater": "me110"}
	ground = "res://art/ground/berlin"
	ground_loop = Vector2i(3, 10)
	scroll = 40.0
	altitude = 2.2
	light = Color(0.93, 0.95, 1.0)
	bullet_speed = 1.24
	pace = 1.8
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Stay with the bombers. They won't hold still."},
		{"t": 5.0, "text": "Stop attackers before they get inside the white ring."},
		{"t": 41.0, "text": "Berlin ahead, with flak around it."},
	]
	waves = [
		{"t": 4, "type": "scout", "x": 180, "move": "hunt", "strength": 7},
		{"t": 10, "type": "scout", "x": 90, "move": "hunt", "n": 2, "gap": 1.0, "strength": 7},
		{"t": 17, "type": "scout", "move": "hunt", "from": "left", "strength": 7},
		{"t": 19, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 24, "type": "scout", "move": "hunt", "from": "right", "n": 2, "gap": 0.8, "strength": 7},
		{"t": 31, "type": "twoseater", "x": 120},
		{"t": 33, "type": "scout", "x": 240, "move": "hunt", "n": 2, "gap": 1.0, "strength": 7},

		{"t": 42, "type": "burst", "n": 4, "gap": 1.3},
		{"t": 44, "type": "burst", "n": 4, "gap": 1.3},
		{"t": 48, "type": "scout", "move": "hunt", "from": "left", "n": 2, "gap": 0.8, "strength": 7},
		{"t": 54, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 58, "type": "scout", "x": 80, "move": "hunt", "n": 3, "gap": 0.9, "strength": 7},
		{"t": 65, "type": "twoseater", "x": 110},
		{"t": 66, "type": "twoseater", "x": 250},
		{"t": 70, "type": "scout", "x": 300, "move": "hunt", "from": "below", "strength": 7},
		{"t": 74, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5},

		{"t": 84, "type": "scout", "move": "hunt", "from": "left", "n": 2, "gap": 0.8, "strength": 7},
		{"t": 86, "type": "scout", "move": "hunt", "from": "right", "n": 2, "gap": 0.8, "strength": 7},
		{"t": 93, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 97, "type": "burst", "n": 4, "gap": 1.2},
		{"t": 99, "type": "twoseater", "x": 180},
		{"t": 101, "type": "scout", "x": 120, "move": "hunt", "n": 3, "gap": 0.8, "strength": 7},
		{"t": 108, "type": "scout", "move": "hunt", "from": "right", "n": 2, "gap": 0.8, "strength": 7},
		{"t": 121, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	var home: int = sim.progress()[0]
	return [home == 3, "Bring all 3 bombers home (%d made it)" % home]
