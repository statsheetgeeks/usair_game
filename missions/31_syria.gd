extends Mission
## CHAPTER 8, MISSION 2: Syria, September 2014.
## New skill: share what you see. Threats show as "?" until they stay inside the circle for MARK_TIME seconds.
## Then the nearest strike plane fires at them. Each "technical" shoots at those planes every "secs" seconds.


func _init() -> void:
	name = "Shared Eyes"
	date = "September 2014"
	chapter = 8
	intro = "The Islamic State has seized cities across Syria and Iraq. On the first night of strikes in Syria, the F-22 flies its first combat mission. It sees threats before anyone else. Point them out to the planes behind you, then hit the command posts."
	objectives = [
		"Destroy at least 4 of the 6 command posts",
		"Keep at least one of the 3 strike planes safe",
	]
	guide = [
		["technical", "Each ? is a threat. Keep it inside your circle for a moment to mark it, and a strike plane fires at it."],
		["f16", "The ring around a threat shows how long until it shoots at your strike planes. Mark the shortest one first."],
		["command", "Command posts are your job. Press BOMB when the circle is over one."],
		["nest", "Troops with shoulder missiles aim at you. Mark them fast, and cut to the side."],
	]
	won_title = "All targets reported"
	won_text = "F-22s hit an Islamic State command building that night and covered other planes. Elsewhere, villagers told Human Rights Watch that American cruise missiles killed at least 7 civilians. The campaign lasted years, and many more civilians were killed."
	solemn = true
	goal = "targets"
	goal_label = "Posts hit"
	supplies_needed = 4
	jet = true
	unarmed = true
	bombs = true
	share = true
	bombers = true
	bomber_pic = "f16"
	bomber_size = 0.7
	formation = [Vector2(-128, 62), Vector2(-52, 112), Vector2(24, 62)]
	bombers_lost = "All 3 strike planes were lost. Mark the threat with the shortest ring first."
	action = "BOMB"
	plane = "f22"
	handling = 1.4
	start_y = 0.68
	floor_y = 0.8
	ground = "res://art/ground/baghdad"
	ground_loop = Vector2i(3, 10)
	scroll = 58.0
	altitude = 2.0
	light = Color(0.55, 0.6, 0.82)
	bullet_speed = 1.1
	pace = 1.4
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more threats, which fire 15% faster. No repairs at checkpoints.",
		"30% more threats, which fire 30% faster. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 36.0, 74.0]
	hints = [
		{"t": 0.4, "text": "Your strike planes are behind you. Find what threatens them."},
		{"t": 4, "text": "Keep the ? inside your circle until it's marked."},
		{"t": 11, "text": "A command post. Press BOMB when the circle is over it.", "keys": "A command post. Press Space when the circle is over it."},
		{"t": 37, "text": "Shoulder missiles. Mark them, then cut to the side."},
		{"t": 75, "text": "The last posts are well guarded. Shortest ring first."},
	]
	waves = [
		{"t": 3, "type": "technical", "x": 180, "secs": 9},
		{"t": 12, "type": "command", "x": 240},
		{"t": 15, "type": "technical", "x": 110, "secs": 8},
		{"t": 17, "type": "technical", "x": 280, "secs": 9},
		{"t": 21, "type": "flak", "x": 180},
		{"t": 25, "type": "command", "x": 80},
		{"t": 27, "type": "nest", "x": 250, "squad": false},
		{"t": 29, "type": "technical", "x": 160, "secs": 7.5},

		{"t": 37, "type": "technical", "x": 90, "secs": 8},
		{"t": 39, "type": "nest", "x": 260, "squad": false, "seek": true},
		{"t": 43, "type": "technical", "x": 200, "secs": 7.5},
		{"t": 46, "type": "command", "x": 130},
		{"t": 48, "type": "technical", "x": 290, "secs": 7.5},
		{"t": 54, "type": "nest", "x": 200, "squad": false, "seek": true},
		{"t": 57, "type": "technical", "x": 110, "secs": 7},
		{"t": 60, "type": "command", "x": 270},
		{"t": 62, "type": "flak", "x": 60},
		{"t": 65, "type": "technical", "x": 180, "secs": 7},

		{"t": 75, "type": "technical", "x": 280, "secs": 7.5},
		{"t": 76.5, "type": "technical", "x": 90, "secs": 7},
		{"t": 80, "type": "nest", "x": 180, "squad": false, "seek": true},
		{"t": 84, "type": "command", "x": 90},
		{"t": 85, "type": "technical", "x": 250, "secs": 7},
		{"t": 90, "type": "technical", "x": 300, "secs": 6.5},
		{"t": 92, "type": "nest", "x": 70, "squad": false, "seek": true},
		{"t": 94, "type": "technical", "x": 200, "secs": 6.5},
		{"t": 98, "type": "command", "x": 190, "gate": true},
		{"t": 100, "type": "technical", "x": 80, "secs": 7},
		{"t": 104, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	var home := sim.bombers.filter(func(b: Sim.Bomber) -> bool: return not b.gone).size()
	return [home == 3 and sim.targets >= 5, "Hit 5 of 6 command posts and bring all 3 strike planes home (%d hit, %d home)" % [sim.targets, home]]
