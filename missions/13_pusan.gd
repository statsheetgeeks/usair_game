extends Mission
## CHAPTER 4, MISSION 1: Pusan, August 1950.
## New skill: answer calls for help. Each type = "tank" drives at a group of troops, and secs is how long
## they can hold. Several come at once, so the order matters. Three breaks between checkpoints lose the mission.


func _init() -> void:
	name = "Pusan"
	date = "August 1950"
	chapter = 4
	intro = "American and South Korean troops hold one last corner of Korea around the port of Pusan. Tanks are pushing at the line in several places at once. A spotter plane marks each one with smoke."
	objectives = [
		"Stop the tanks before they break through",
		"Don't let the line break in 3 places between checkpoints",
	]
	guide = [
		["tank", "Each tank is closing in on the troops below it. Fly behind it and keep firing."],
		["soldier", "The ring around the troops shows how long they can hold. Red means help is needed now."],
		["t6", "The yellow spotter plane marks trouble with orange smoke. When there's more than one, choose who can't wait."],
		["p51", "Your Mustang is quick but thin-skinned. Keep moving between calls."],
	]
	won_title = "The line holds"
	won_text = "General Walton Walker, who commanded the troops, said that without the air support from the Fifth Air Force, \"we would not have been able to stay in Korea.\""
	goal = "line"
	goal_label = "Troops helped"
	plane = "p51"
	handling = 1.15
	start_y = 0.76
	skins = {"scout": "yak"}
	ground = "res://art/ground/naktong"
	ground_loop = Vector2i(3, 10)
	scroll = 38.0
	bullet_speed = 1.22
	pace = 1.8
	checkpoints = [0.0, 38.0, 80.0]
	hints = [
		{"t": 0.4, "text": "Watch for orange smoke. That's a call for help."},
		{"t": 6.5, "text": "Stop the tank before the ring runs out."},
		{"t": 19.0, "text": "Two calls. Help the one with less time first."},
		{"t": 40.0, "text": "They're coming across the river. Keep choosing."},
	]
	waves = [
		{"t": 3, "type": "friend", "pic": "t6", "x": 250, "y": 0.9, "leave": 5.0, "way": 1.0},
		{"t": 5, "type": "tank", "x": 180, "secs": 15},
		{"t": 12, "type": "nest", "x": 300, "squad": false},
		{"t": 18, "type": "tank", "x": 80, "secs": 15},
		{"t": 18.4, "type": "tank", "x": 280, "secs": 10},
		{"t": 28, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 31, "type": "flak", "x": 60},

		{"t": 40, "type": "friend", "pic": "t6", "x": 100, "y": 0.9, "leave": 5.0, "way": -1.0},
		{"t": 41, "type": "tank", "x": 290, "secs": 16},
		{"t": 41.4, "type": "tank", "x": 70, "secs": 10},
		{"t": 50, "type": "nest", "x": 180, "squad": false},
		{"t": 53, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 57, "type": "tank", "x": 180, "secs": 9},
		{"t": 57.5, "type": "tank", "x": 300, "secs": 13},
		{"t": 58, "type": "tank", "x": 60, "secs": 17},
		{"t": 71, "type": "flak", "x": 250},
		{"t": 72, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},

		{"t": 82, "type": "friend", "pic": "t6", "x": 250, "y": 0.9, "leave": 5.0, "way": 1.0},
		{"t": 83, "type": "tank", "x": 60, "secs": 13},
		{"t": 83.4, "type": "tank", "x": 200, "secs": 17},
		{"t": 83.8, "type": "tank", "x": 310, "secs": 10},
		{"t": 92, "type": "nest", "x": 110, "squad": false},
		{"t": 95, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 100, "type": "tank", "x": 290, "secs": 13},
		{"t": 100.4, "type": "tank", "x": 160, "secs": 17},
		{"t": 100.8, "type": "tank", "x": 50, "secs": 9},
		{"t": 108, "type": "flak", "x": 230},
		{"t": 122, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.held >= 12, "Help 12 of 14 groups of troops (you helped %d)" % sim.held]
