extends Mission
## CHAPTER 7, MISSION 1: Panama, December 20, 1989.
## New skill: side guns. The ground stands still while the plane circles the airfield. Its guns point out of
## its left side, always toward the middle. Guns with a "y" appear beside the airfield, 0 = top of the
## screen. type = "clear" waits until all of them are out, and "jump" is a transport with paratroopers.


func _init() -> void:
	name = "Panama"
	date = "December 20, 1989"
	chapter = 7
	intro = "Army Rangers are about to parachute onto an airfield held by Panama's defense forces. Your AC-130 gunship has cannons on its left side only. Circle the field and knock out the guns before each jump."
	objectives = [
		"Destroy the guns around the airfield before each of the 3 jumps",
	]
	guide = [
		["ac130", "Your plane drifts around the field with its left side facing in. Drag to move it. Its guns fire out of that side."],
		["nest", "Put the plane so that a gun is between you and the middle of the field, or just past the middle."],
		["bunker", "Bullets bounce off strongpoints. Press HOWITZER when the circle is over one."],
		["flak", "Shells burst inside the red circles. Move out of them."],
	]
	won_title = "The Rangers are on the ground"
	won_text = "The invasion was meant to remove Panama's leader, Manuel Noriega, who surrendered on January 3, 1990. 23 American troops were killed. The Pentagon counted 202 Panamanian civilians killed, and other estimates are higher."
	solemn = true
	goal = "guns"
	goal_label = "Guns out"
	orbit = true
	bombs = true
	action = "HOWITZER"
	plane = "ac130"
	handling = 0.95
	start_y = 0.8
	ground = "res://art/ground/panama"
	ground_loop = Vector2i(3, 10)
	scroll = 0.0
	altitude = 1.8
	light = Color(0.5, 0.56, 0.78)
	bullet_speed = 1.0
	pace = 1.35
	level_notes = [
		"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
		"15% more guns, which fire 15% faster and are 15% tougher. No repairs at checkpoints.",
		"30% more guns, which fire 30% faster and are 30% tougher. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 24.0, 50.0]
	hints = [
		{"t": 0.4, "text": "Your guns point left, toward the airfield. Drag to move around it."},
		{"t": 9, "text": "Strongpoints. Press HOWITZER when the circle is over one.", "keys": "Strongpoints. Press Space when the circle is over one."},
		{"t": 25, "text": "More guns are opening up. Clear them all."},
		{"t": 51, "text": "Last jump. They're firing from every side."},
	]
	waves = [
		{"t": 2.5, "type": "nest", "x": 110, "y": 0.3, "squad": false},
		{"t": 5, "type": "nest", "x": 250, "y": 0.62, "squad": false},
		{"t": 9, "type": "bunker", "x": 180, "y": 0.28},
		{"t": 13, "type": "flak", "x": 262, "y": 0.36, "squad": false},
		{"t": 16, "type": "nest", "x": 96, "y": 0.6, "squad": false},
		{"t": 18, "type": "clear", "gate": true},
		{"t": 18.5, "type": "jump", "x": 180},

		{"t": 25, "type": "nest", "x": 250, "y": 0.27, "squad": false},
		{"t": 26, "type": "nest", "x": 100, "y": 0.4, "squad": false},
		{"t": 29, "type": "bunker", "x": 180, "y": 0.66},
		{"t": 32, "type": "flak", "x": 96, "y": 0.64, "squad": false},
		{"t": 35, "type": "nest", "x": 262, "y": 0.5, "squad": false},
		{"t": 38, "type": "flak", "x": 255, "y": 0.66, "squad": false},
		{"t": 40, "type": "nest", "x": 170, "y": 0.24, "squad": false},
		{"t": 42, "type": "clear", "gate": true},
		{"t": 42.5, "type": "jump", "x": 180},

		{"t": 51, "type": "flak", "x": 100, "y": 0.28, "squad": false},
		{"t": 52, "type": "nest", "x": 262, "y": 0.32, "squad": false},
		{"t": 54, "type": "nest", "x": 96, "y": 0.5, "squad": false},
		{"t": 57, "type": "bunker", "x": 180, "y": 0.26},
		{"t": 58, "type": "bunker", "x": 180, "y": 0.68},
		{"t": 61, "type": "flak", "x": 262, "y": 0.6, "squad": false},
		{"t": 64, "type": "nest", "x": 104, "y": 0.68, "squad": false},
		{"t": 66, "type": "nest", "x": 256, "y": 0.44, "squad": false},
		{"t": 68, "type": "flak", "x": 180, "y": 0.46, "squad": false},
		{"t": 70, "type": "clear", "gate": true},
		{"t": 70.5, "type": "jump", "x": 180},
		{"t": 72, "type": "jump", "x": 150},
		{"t": 77, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.elapsed <= 105.0, "Clear the airfield in 1:45 or less" + (" (it took %d:%02d)" % [int(sim.elapsed) / 60, int(sim.elapsed) % 60] if sim.won_for > 0.0 else "")]
