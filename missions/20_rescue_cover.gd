extends Mission
## CHAPTER 6, MISSION 2: Rescue cover, late 1960s.
## New skill: missiles that lock on, and missiles to dodge. The flight stops over each type = "pocket" while
## the helicopter lifts a crew out. "hunt" planes attack the helicopter once they are inside its ring, and
## planes with "seek" fire a guided missile at you.


func _init() -> void:
	name = "Rescue Cover"
	date = "Late 1960s"
	chapter = 6
	intro = "Three crews are down in the hills of North Vietnam. A rescue helicopter is going in, and it has to hover over each one to lift them out. In your F-4 Phantom, keep the MiGs away from it."
	objectives = [
		"Protect the helicopter until all 3 crews are aboard",
	]
	guide = [
		["hh53", "The helicopter stops over each crew. The green ring fills as they are lifted out. Each crew aboard also repairs some damage."],
		["mig21", "MiGs shoot at it from inside the white ring. Get them before they reach it."],
		["button", "Stay behind a MiG until the corner marks turn green, then press MISSILE. One hit is enough."],
		["sam", "Some MiGs fire missiles at you. They turn slowly, so cut hard to the side when one gets close."],
	]
	won_title = "Three crews are going home"
	won_text = "Air Force rescuers saved 4,120 people in Southeast Asia, 2,780 of them in combat. 71 rescuers were killed. One helicopter crew of six was lost to a MiG in January 1970."
	solemn = true
	goal = "supplies"
	goal_label = "Crews aboard"
	jet = true
	hoist = true
	bombers = true
	roam = true
	formation = [Vector2(0, 0)]
	bomber_pic = "hh53"
	bombers_lost = "The helicopter was shot down. Go first to the MiGs closest to its white ring."
	missiles = "sparrow"
	action = "MISSILE"
	plane = "f4"
	handling = 1.3
	start_y = 0.8
	skins = {"scout": "mig21"}
	ground = "res://art/ground/jungle"
	ground_loop = Vector2i(3, 10)
	scroll = 66.0
	altitude = 1.8
	bullet_speed = 1.15
	pace = 1.8
	level_notes = [
		"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
		"15% more enemies. They fire 15% faster, are 15% tougher, and their missiles turn tighter. No repairs at checkpoints.",
		"30% more enemies. They fire 30% faster, are 30% tougher, and their missiles turn tighter. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 36.0, 74.0]
	hints = [
		{"t": 0.4, "text": "Stay with the helicopter."},
		{"t": 4.5, "text": "Get behind the MiG. When the marks turn green, press MISSILE.", "keys": "Get behind the MiG. When the marks turn green, press Space."},
		{"t": 12.0, "text": "It's hovering. Keep MiGs out of the ring."},
		{"t": 37.0, "text": "These MiGs carry missiles. Dodge to the side."},
		{"t": 75.0, "text": "Last crew. They're coming from every side."},
	]
	waves = [
		{"t": 3, "type": "scout", "x": 180, "move": "swoop", "n": 2, "gap": 1.2, "strength": 8},
		{"t": 5, "type": "pocket", "x": 180},
		{"t": 13, "type": "scout", "x": 100, "move": "hunt", "strength": 8},
		{"t": 17, "type": "scout", "move": "hunt", "from": "right", "strength": 8},
		{"t": 22, "type": "scout", "move": "hunt", "from": "left", "strength": 8},
		{"t": 29, "type": "scout", "x": 180, "move": "vee", "n": 5},

		{"t": 37, "type": "scout", "x": 180, "move": "swoop", "seek": true, "strength": 8},
		{"t": 41, "type": "pocket", "x": 140},
		{"t": 45, "type": "scout", "move": "crossR", "n": 2, "gap": 1.5, "seek": true, "strength": 8},
		{"t": 50, "type": "scout", "x": 260, "move": "hunt", "n": 2, "gap": 0.6, "strength": 8},
		{"t": 55, "type": "scout", "x": 180, "move": "swoop", "seek": true, "strength": 8},
		{"t": 58, "type": "scout", "move": "hunt", "from": "left", "n": 2, "gap": 0.6, "strength": 8},
		{"t": 67, "type": "scout", "move": "crossL", "n": 4, "gap": 0.5},

		{"t": 76, "type": "pocket", "x": 215},
		{"t": 77, "type": "scout", "x": 180, "move": "swoop", "n": 2, "gap": 1.6, "seek": true, "strength": 8},
		{"t": 82, "type": "scout", "move": "hunt", "from": "right", "n": 2, "gap": 0.6, "strength": 8},
		{"t": 87, "type": "scout", "x": 80, "move": "hunt", "n": 2, "gap": 0.6, "strength": 8},
		{"t": 91, "type": "scout", "move": "crossR", "n": 2, "gap": 1.5, "seek": true, "strength": 8},
		{"t": 95, "type": "scout", "x": 290, "move": "hunt", "from": "below", "strength": 8},
		{"t": 98, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 108, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	var left := maxi(0, sim.bombers[0].hp) * 100 / Sim.BOMBER_HP
	return [left >= 50, "Bring the helicopter home with at least half its health (it had %d%%)" % left]
