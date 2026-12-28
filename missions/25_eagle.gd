extends Mission
## CHAPTER 7, MISSION 3: Air battle, January 1991.
## New skill: identify before you fire. Every plane ahead is a "?" until you keep it in front of you for
## LOOK_TIME seconds, which is longer than a missile needs to lock on. "friend" planes are on your side.


func _init() -> void:
	name = "Air Battle"
	date = "January 1991"
	chapter = 7
	intro = "Hundreds of planes from many countries share the sky over Iraq. In your F-15 Eagle, you fly ahead of the strike planes and stop the MiGs. The hard part is knowing which contacts are MiGs."
	objectives = [
		"Keep at least one of the 3 strike planes safe",
		"Don't shoot down friendly planes",
	]
	guide = [
		["button", "Stay behind a contact until its yellow ring fills. Red means enemy and blue means friend."],
		["mig29", "Line up on an enemy until the corner marks turn green, then press MISSILE."],
		["tornado", "Your missile can lock on before you know who it is. Two friends shot down and the mission fails."],
		["f15e", "The strike planes below can't dodge. Stop the MiGs that slow down in front of them."],
	]
	won_title = "The strike planes made it"
	won_text = "Pilots had to be sure of a target before they could fire, and at close range that often meant seeing it for themselves. F-15Cs shot down more than 30 Iraqi aircraft in the war, and none were lost in air combat."
	goal = "bombers"
	goal_label = "Strike planes"
	jet = true
	identify = true
	missiles = "sparrow"
	bombers = true
	bomber_pic = "f15e"
	bomber_size = 0.62
	formation = [Vector2(-128, 62), Vector2(-52, 112), Vector2(24, 62)]
	bombers_lost = "All 3 strike planes were lost. Identify the planes closest to them first."
	action = "MISSILE"
	plane = "f15"
	handling = 1.35
	start_y = 0.68
	skins = {"scout": "mig29", "twoseater": "mig29"}
	ground = "res://art/ground/iraq"
	ground_loop = Vector2i(3, 10)
	scroll = 110.0
	altitude = 2.4
	bullet_speed = 1.2
	pace = 1.7
	level_notes = [
		"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
		"15% more enemies, which fire 15% faster. No repairs at checkpoints.",
		"30% more enemies, which fire 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 34.0, 70.0]
	hints = [
		{"t": 0.4, "text": "Contacts ahead. You don't know who they are yet."},
		{"t": 4, "text": "Stay behind the ? until its ring fills. Red is an enemy."},
		{"t": 10, "text": "Friends show up in blue. Let them go."},
		{"t": 35, "text": "Friends and MiGs are mixed together now."},
		{"t": 71, "text": "MiGs are carrying missiles. Look first, then fire, then dodge."},
	]
	waves = [
		{"t": 3, "type": "scout", "x": 150, "move": "swoop"},
		{"t": 8, "type": "scout", "x": 230, "move": "swoop", "friend": true},
		{"t": 12, "type": "scout", "x": 140, "move": "raid"},
		{"t": 18, "type": "scout", "move": "crossR", "n": 2, "gap": 1.4, "friend": true},
		{"t": 21, "type": "scout", "x": 220, "move": "raid"},
		{"t": 27, "type": "scout", "x": 180, "move": "swoop", "n": 2, "gap": 1.6},

		{"t": 35, "type": "scout", "move": "crossL", "n": 2, "gap": 1.4},
		{"t": 37, "type": "scout", "x": 180, "move": "swoop", "friend": true},
		{"t": 42, "type": "scout", "x": 180, "move": "raid", "n": 2},
		{"t": 47, "type": "scout", "x": 100, "move": "swoop", "friend": true},
		{"t": 51, "type": "scout", "move": "crossR", "n": 2, "gap": 1.3},
		{"t": 53, "type": "scout", "move": "crossL", "friend": true},
		{"t": 58, "type": "scout", "x": 120, "move": "raid"},
		{"t": 62, "type": "scout", "x": 240, "move": "swoop", "n": 2, "gap": 1.4},

		{"t": 71, "type": "scout", "x": 180, "move": "swoop", "seek": true},
		{"t": 74, "type": "scout", "move": "crossR", "n": 2, "gap": 1.2, "friend": true},
		{"t": 78, "type": "scout", "x": 180, "move": "raid"},
		{"t": 82, "type": "scout", "x": 110, "move": "swoop", "friend": true},
		{"t": 85, "type": "scout", "move": "crossL", "n": 2, "gap": 1.3, "seek": true},
		{"t": 90, "type": "scout", "x": 240, "move": "swoop", "friend": true},
		{"t": 92, "type": "scout", "x": 180, "move": "raid", "n": 2},
		{"t": 98, "type": "scout", "x": 180, "move": "swoop", "n": 2, "gap": 1.3},
		{"t": 110, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.friendly == 0 and sim.progress()[0] == 3, "Bring all 3 strike planes home and never hit a friend (%d home, %d friends hit)" % [sim.progress()[0], sim.friendly]]
