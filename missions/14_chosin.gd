extends Mission
## CHAPTER 4, MISSION 2: Chosin, December 7, 1950.
## New skill: heavy drops in a crosswind. The wind swings from side to side, pushes the plane and carries
## each load. The circle already allows for it, so the job is to bring the circle over the marked spot.
## The last drop zone is a gate: it comes round again until there are enough sections for the bridge.


func _init() -> void:
	name = "Chosin"
	date = "December 7, 1950"
	chapter = 4
	intro = "Thousands of Marines and soldiers are fighting their way out of the frozen mountains. The only road crosses a gap where the bridge has been blown up. Drop them a new one, piece by piece."
	objectives = [
		"Land at least 4 of the 8 bridge sections",
	]
	guide = [
		["section", "Press DROP when the circle is over the orange panels. Each section hangs under two parachutes."],
		["button", "The wind moves the circle and pushes your plane. Watch the arrow, and steer against it."],
		["dropzone", "Missed? If the panels are still ahead, wait for the circle to turn green and drop again."],
		["nest", "Guns on the slopes fire at you. The C-119 is slow, so start moving early."],
	]
	won_title = "The road is open"
	won_text = "Eight C-119s each dropped one section. One was wrecked and one fell into enemy hands, but engineers needed only four. The column crossed the gap and reached the coast."
	goal = "supplies"
	goal_label = "Sections"
	supplies_needed = 4
	unarmed = true
	cargo = "section"
	wind = 52.0
	action = "DROP"
	plane = "c119"
	handling = 0.8
	start_y = 0.76
	ground = "res://art/ground/chosin"
	ground_loop = Vector2i(3, 10)
	scroll = 48.0
	altitude = 1.1
	light = Color(0.9, 0.95, 1.0)
	bullet_speed = 1.2
	pace = 2.0
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more guns, which fire 15% faster, and 15% more wind. No repairs at checkpoints.",
		"30% more guns, which fire 30% faster, and 30% more wind. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 36.0, 78.0]
	hints = [
		{"t": 0.4, "text": "The wind pushes your plane. Steer against it."},
		{"t": 6.0, "text": "Orange panels ahead. Press DROP when the circle is over them.", "keys": "Orange panels ahead. Press Space when the circle is over them."},
		{"t": 20.0, "text": "Guns on the slopes. Keep moving between drops."},
		{"t": 38.0, "text": "Snow is closing in."},
	]
	waves = [
		{"t": 5, "type": "pocket", "x": 180},
		{"t": 17, "type": "nest", "x": 60, "squad": false},
		{"t": 20, "type": "pocket", "x": 210},
		{"t": 27, "type": "nest", "x": 310, "squad": false},
		{"t": 28, "type": "nest", "x": 50, "squad": false},

		{"t": 38, "type": "fog", "n": 6, "gap": 1.1},
		{"t": 39, "type": "nest", "x": 300, "squad": false},
		{"t": 42, "type": "pocket", "x": 150},
		{"t": 49, "type": "flak", "x": 60},
		{"t": 55, "type": "pocket", "x": 220},
		{"t": 57, "type": "nest", "x": 90, "squad": false},
		{"t": 64, "type": "nest", "x": 310, "squad": false},
		{"t": 67, "type": "pocket", "x": 165},
		{"t": 69, "type": "nest", "x": 50, "squad": false},

		{"t": 79, "type": "fog", "n": 10, "gap": 1.0},
		{"t": 80, "type": "flak", "x": 300},
		{"t": 82, "type": "nest", "x": 60, "squad": false},
		{"t": 84, "type": "pocket", "x": 205},
		{"t": 91, "type": "nest", "x": 310, "squad": false},
		{"t": 95, "type": "pocket", "x": 150},
		{"t": 97, "type": "flak", "x": 50},
		{"t": 102, "type": "nest", "x": 300, "squad": false},
		{"t": 106, "type": "pocket", "x": 180, "gate": true},
		{"t": 109, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.wasted <= 2 and sim.supplied >= 6, "Land 6 sections and lose no more than 2 (landed %d, lost %d)" % [sim.supplied, sim.wasted]]
