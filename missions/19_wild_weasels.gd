extends Mission
## CHAPTER 6, MISSION 1: Wild Weasels, 1966 to 1967.
## New skill: bait. A type = "samsite" stays dark until you fly inside its ring. Then its radar comes on, it
## fires two guided missiles, and FIRE sends a missile of your own down the radar beam. The last site is a
## gate: another one follows until supplies_needed are destroyed.


func _init() -> void:
	name = "Wild Weasels"
	date = "1966 to 1967"
	chapter = 6
	intro = "Missile batteries around Hanoi hide until a target comes close. Two-seat F-105Fs called Wild Weasels fly in first and tempt them into switching on their radar. The strike planes are right behind you."
	objectives = [
		"Destroy at least 5 of the 7 missile sites",
	]
	guide = [
		["samsite", "Fly inside a site's ring and its radar comes on. Bullets can't hurt a site."],
		["button", "While the green ring lasts, press FIRE. Your missile follows the radar back to the site."],
		["sam", "The site fires at you too. Its missiles turn slowly, so let one get close, then cut hard to the side."],
		["f105", "Once a site goes dark, your missile has nothing to follow. Fly back inside the ring."],
	]
	won_title = "The strike planes get through"
	won_text = "This was among the most dangerous flying of the war. Of the 16 airmen in the first eight F-105F crews at Takhli, four were killed, two were captured and two were wounded."
	solemn = true
	goal = "sites"
	goal_label = "Sites destroyed"
	supplies_needed = 5
	jet = true
	missiles = "shrike"
	action = "FIRE"
	plane = "f105"
	handling = 1.2
	start_y = 0.8
	skins = {"scout": "mig21"}
	ground = "res://art/ground/delta"
	ground_loop = Vector2i(3, 10)
	scroll = 74.0
	altitude = 1.6
	bullet_speed = 1.2
	pace = 1.7
	level_notes = [
		"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
		"15% more enemies. They fire 15% faster, are 15% tougher, and their missiles turn tighter. No repairs at checkpoints.",
		"30% more enemies. They fire 30% faster, are 30% tougher, and their missiles turn tighter. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 38.0, 76.0]
	hints = [
		{"t": 0.4, "text": "Strike planes behind you. Clear the way."},
		{"t": 4.5, "text": "Fly inside the ring to bait the site."},
		{"t": 8.0, "text": "Radar on! Press FIRE, then dodge.", "keys": "Radar on! Press Space, then dodge."},
		{"t": 39.0, "text": "MiGs. Keep moving between sites."},
		{"t": 77.0, "text": "Two sites cover each other here."},
	]
	waves = [
		{"t": 1, "type": "friend", "pic": "f105", "x": 70, "y": 0.86, "leave": 3.0, "way": -1.0, "size": 0.7},
		{"t": 1, "type": "friend", "pic": "f105", "x": 290, "y": 0.86, "leave": 3.0, "way": 1.0, "size": 0.7},
		{"t": 4, "type": "samsite", "x": 180},
		{"t": 13, "type": "nest", "x": 80, "squad": false},
		{"t": 15, "type": "nest", "x": 280, "squad": false},
		{"t": 18, "type": "samsite", "x": 100},
		{"t": 25, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 30, "type": "flak", "x": 270},

		{"t": 39, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 43, "type": "samsite", "x": 260},
		{"t": 48, "type": "nest", "x": 70, "squad": false},
		{"t": 52, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 57, "type": "samsite", "x": 110},
		{"t": 61, "type": "flak", "x": 290},
		{"t": 66, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},

		{"t": 78, "type": "samsite", "x": 80},
		{"t": 80, "type": "samsite", "x": 285},
		{"t": 88, "type": "scout", "move": "crossL", "n": 5, "gap": 0.45},
		{"t": 92, "type": "nest", "x": 100, "squad": false},
		{"t": 93, "type": "flak", "x": 260},
		{"t": 98, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 104, "type": "samsite", "x": 180, "gate": true},
		{"t": 106, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.sites >= 7, "Destroy all 7 missile sites (you got %d)" % sim.sites]
