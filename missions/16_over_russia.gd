extends Mission
## CHAPTER 5, MISSION 1: Over Russia, April 9, 1960.
## New skill: stay out of sight. type = "radar" sweeps a beam round: start is where it points first, as an
## angle, and turn how fast it goes, negative for the other way. A second in the beam brings up missiles.
## type = "site" is a target. The camera works by itself while the plane is over it.


func _init() -> void:
	name = "Over Russia"
	date = "April 9, 1960"
	chapter = 5
	intro = "Is the Soviet Union building more missiles than America knows about? The only way to find out is to look. Your U-2 has no guns, just a camera and more height than any fighter can reach."
	objectives = [
		"Photograph at least 4 of the 6 sites",
		"Stay out of the radar beams",
	]
	guide = [
		["pad", "Fly over a site and stay above it until the ring fills. The camera works by itself."],
		["radar", "Radar beams sweep around in circles. Wait for one to pass, then slip in behind it."],
		["sam", "About a second in a beam gives the radar a fix, and missiles climb to meet you. Leave the red circles."],
		["u2", "The U-2 turns slowly on its long wings, so plan your path early."],
	]
	won_title = "Home with the pictures"
	won_text = "This flight got through, although Soviet radar followed it. On May 1, 1960, a missile brought down the next U-2. Its pilot, Francis Gary Powers, was captured, and flights over the Soviet Union stopped."
	goal = "photos"
	goal_label = "Photos"
	supplies_needed = 4
	unarmed = true
	jet = true
	camera = "auto"
	radar = true
	plane = "u2"
	handling = 0.75
	start_y = 0.76
	ground = "res://art/ground/steppe"
	ground_loop = Vector2i(3, 10)
	scroll = 46.0
	altitude = 3.0
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more radars, which turn 15% faster and spot you 15% sooner. No repairs at checkpoints.",
		"30% more radars, which turn 30% faster and spot you 30% sooner. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 40.0, 82.0]
	hints = [
		{"t": 0.4, "text": "Nobody knows you're here. Keep it that way."},
		{"t": 6.0, "text": "Fly over the site and stay above it until the ring fills."},
		{"t": 15.0, "text": "Radar ahead. Follow behind the beam, not in front of it."},
		{"t": 42.0, "text": "Fighters are trying to reach you, but they can't climb this high."},
	]
	waves = [
		{"t": 4, "type": "site", "pic": "pad", "x": 200},
		{"t": 14, "type": "radar", "x": 100, "turn": 0.9},
		{"t": 20, "type": "site", "pic": "airbase", "x": 230},
		{"t": 22, "type": "radar", "x": 300, "turn": -0.9, "start": 2.0},
		{"t": 31, "type": "radar", "x": 150, "turn": 1.0, "start": 3.0},

		{"t": 41, "type": "friend", "pic": "mig15", "x": 90, "y": 0.95, "leave": 1.0, "way": 1.0, "size": 0.45},
		{"t": 42, "type": "friend", "pic": "mig15", "x": 140, "y": 1.0, "leave": 1.4, "way": 1.0, "size": 0.45},
		{"t": 42, "type": "radar", "x": 250, "turn": -1.0},
		{"t": 46, "type": "site", "pic": "pad", "x": 130},
		{"t": 48, "type": "radar", "x": 60, "turn": 1.0, "start": 1.5},
		{"t": 56, "type": "radar", "x": 200, "turn": 1.1, "start": 3.0},
		{"t": 63, "type": "site", "pic": "airbase", "x": 270},
		{"t": 65, "type": "radar", "x": 130, "turn": -1.1},
		{"t": 73, "type": "radar", "x": 290, "turn": 1.1, "start": 2.0},

		{"t": 84, "type": "friend", "pic": "mig15", "x": 280, "y": 0.95, "leave": 1.0, "way": -1.0, "size": 0.45},
		{"t": 84, "type": "radar", "x": 90, "turn": 1.1},
		{"t": 85, "type": "radar", "x": 280, "turn": -1.1, "start": 1.0},
		{"t": 90, "type": "site", "pic": "pad", "x": 185},
		{"t": 95, "type": "radar", "x": 180, "turn": 1.2, "start": 3.0},
		{"t": 101, "type": "radar", "x": 60, "turn": -1.2},
		{"t": 103, "type": "radar", "x": 310, "turn": 1.2, "start": 2.0},
		{"t": 106, "type": "site", "pic": "airbase", "x": 170, "gate": true},
		{"t": 111, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.supplied >= 6, "Photograph all 6 sites (you got %d)" % sim.supplied]
