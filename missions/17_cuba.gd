extends Mission
## CHAPTER 5, MISSION 2: Cuban Missile Crisis, October 26, 1962.
## New skill: frame a target at high speed. An arrow at the top shows where the next type = "site" will
## appear. There is one pass at each, except the last, which is a gate.


func _init() -> void:
	name = "Cuban Missile Crisis"
	date = "October 26, 1962"
	chapter = 5
	intro = "Soviet nuclear missiles are being set up in Cuba, 90 miles from Florida. President Kennedy needs to know how soon they could be ready. Go in low and fast, and bring back pictures."
	objectives = [
		"Photograph at least 5 of the 8 missile sites",
	]
	guide = [
		["site", "Yellow arrows at the top show where the next site will appear. Move there right away."],
		["button", "Press PHOTO when the site is inside the frame. You get one pass at each."],
		["rf101", "The closer the site is to the cross in the middle, the sharper the picture."],
		["flak", "Guns fire as you pass. Flying at treetop height, you're gone before most of them can aim."],
	]
	won_title = "The pictures are in"
	won_text = "The next day, Major Rudolf Anderson was killed when his U-2 was shot down over Cuba. On October 28, the Soviet Union agreed to remove the missiles. RF-101s kept flying to make sure it did."
	solemn = true
	goal = "photos"
	goal_label = "Photos"
	supplies_needed = 5
	unarmed = true
	jet = true
	camera = "button"
	action = "PHOTO"
	plane = "rf101"
	handling = 1.15
	start_y = 0.76
	ground = "res://art/ground/cuba"
	ground_loop = Vector2i(3, 10)
	scroll = 185.0
	altitude = 0.35
	bullet_speed = 1.35
	pace = 4.0
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more guns, which fire 15% faster. No repairs at checkpoints.",
		"30% more guns, which fire 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 34.0, 68.0]
	hints = [
		{"t": 0.4, "text": "Cross the beach low and fast."},
		{"t": 5.0, "text": "Yellow arrows: that's where the site will appear."},
		{"t": 7.5, "text": "Press PHOTO when the site is in the frame.", "keys": "Press Space when the site is in the frame."},
		{"t": 35.0, "text": "They know you're here. Keep moving between pictures."},
	]
	waves = [
		{"t": 2, "type": "friend", "pic": "rf101", "x": 70, "y": 0.82, "leave": 4.0, "way": -1.0},
		{"t": 6, "type": "site", "pic": "site", "x": 210},
		{"t": 12, "type": "nest", "x": 90, "squad": false},
		{"t": 14, "type": "nest", "x": 280, "squad": false},
		{"t": 16, "type": "site", "pic": "site", "x": 110},
		{"t": 20, "type": "flak", "x": 250},
		{"t": 22, "type": "nest", "x": 60, "squad": false},
		{"t": 25, "type": "site", "pic": "site", "x": 275},
		{"t": 28, "type": "nest", "x": 170, "squad": false},

		{"t": 35, "type": "nest", "x": 60, "squad": false},
		{"t": 36, "type": "nest", "x": 300, "squad": false},
		{"t": 39, "type": "site", "pic": "site", "x": 80},
		{"t": 42, "type": "flak", "x": 200},
		{"t": 44, "type": "nest", "x": 300, "squad": false},
		{"t": 48, "type": "site", "pic": "site", "x": 290},
		{"t": 50, "type": "nest", "x": 120, "squad": false},
		{"t": 52, "type": "flak", "x": 60},
		{"t": 56, "type": "site", "pic": "site", "x": 150},
		{"t": 58, "type": "nest", "x": 270, "squad": false},
		{"t": 60, "type": "nest", "x": 70, "squad": false},

		{"t": 69, "type": "flak", "x": 280},
		{"t": 70, "type": "nest", "x": 80, "squad": false},
		{"t": 72, "type": "nest", "x": 200, "squad": false},
		{"t": 74, "type": "site", "pic": "site", "x": 295},
		{"t": 77, "type": "flak", "x": 100},
		{"t": 78, "type": "nest", "x": 230, "squad": false},
		{"t": 80, "type": "nest", "x": 60, "squad": false},
		{"t": 82, "type": "nest", "x": 310, "squad": false},
		{"t": 85, "type": "site", "pic": "site", "x": 90, "gate": true},
		{"t": 88, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.sharp >= 5, "Take 5 perfectly sharp pictures (you took %d)" % sim.sharp]
