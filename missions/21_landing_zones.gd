extends Mission
## CHAPTER 6, MISSION 3: Jungle landing zones, 1970.
## New skill: one very large bomb, then a lead to follow. A bomb inside the ring at a type = "pocket" opens a
## landing zone. Two helicopters then come in from the far side and follow you, so stay over the clearing
## until they are down. The last one is a gate: another follows until supplies_needed zones are in use.


func _init() -> void:
	name = "Landing Zones"
	date = "1970"
	chapter = 6
	intro = "Helicopters can't land where the jungle is solid trees. A C-130 can open a space with a single 15,000-pound bomb that comes down on a parachute. Clear the landing zones, then lead the helicopters in."
	objectives = [
		"Get helicopters down in at least 4 of the 6 landing zones",
	]
	guide = [
		["bigbomb", "Orange smoke marks each spot. Press BOMB when the small circle is inside the white ring."],
		["landing", "The blast knocks down the trees but leaves hardly any crater."],
		["huey", "Two helicopters then follow you in. Stay over the clearing until they are down."],
		["c130", "The Hercules is big and slow and has no guns, so start your turns early."],
	]
	won_title = "The helicopters are in"
	won_text = "The bomb was called the BLU-82. First dropped in Vietnam in March 1970, it opened a space about 260 feet across, enough for helicopters to land troops or carry out the wounded."
	goal = "landings"
	goal_label = "Zones in use"
	supplies_needed = 4
	unarmed = true
	helicopters = true
	cargo = "clearing"
	action = "BOMB"
	plane = "c130"
	handling = 0.85
	start_y = 0.68
	ground = "res://art/ground/jungle"
	ground_loop = Vector2i(3, 10)
	scroll = 58.0
	altitude = 1.7
	bullet_speed = 1.1
	pace = 1.4
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more guns, which fire 15% faster. No repairs at checkpoints.",
		"30% more guns, which fire 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 40.0, 78.0]
	hints = [
		{"t": 0.4, "text": "Look for orange smoke in the trees."},
		{"t": 6.0, "text": "Put the small circle in the ring and press BOMB.", "keys": "Put the small circle in the ring and press Space."},
		{"t": 13.0, "text": "Stay over the clearing. The helicopters follow you."},
		{"t": 41.0, "text": "Guns in the trees. Weave, then line up."},
		{"t": 79.0, "text": "Two zones close together. Work fast."},
	]
	waves = [
		{"t": 3, "type": "pocket", "x": 150},
		{"t": 16, "type": "nest", "x": 280, "squad": false},
		{"t": 18, "type": "pocket", "x": 250},
		{"t": 25, "type": "nest", "x": 80, "squad": false},
		{"t": 28, "type": "flak", "x": 200},
		{"t": 33, "type": "nest", "x": 300, "squad": false},

		{"t": 41, "type": "nest", "x": 60, "squad": false},
		{"t": 42, "type": "pocket", "x": 110},
		{"t": 46, "type": "flak", "x": 290},
		{"t": 53, "type": "nest", "x": 170, "squad": false},
		{"t": 56, "type": "pocket", "x": 270},
		{"t": 59, "type": "nest", "x": 90, "squad": false},
		{"t": 64, "type": "flak", "x": 60},
		{"t": 68, "type": "nest", "x": 240, "squad": false},

		{"t": 79, "type": "flak", "x": 300},
		{"t": 80, "type": "pocket", "x": 90},
		{"t": 84, "type": "nest", "x": 200, "squad": false},
		{"t": 88, "type": "nest", "x": 60, "squad": false},
		{"t": 90, "type": "pocket", "x": 245, "gate": true},
		{"t": 95, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.landings >= 5 and sim.wasted == 0, "Use at least 5 zones and miss with no bombs (%d zones, %d missed)" % [sim.landings, sim.wasted]]
