extends Mission
## CHAPTER 8, MISSION 3: an invented mission in the present day.
## New skill: lead drone wingmen. The button sends one of two drones at the nearest danger on the ground. Radars
## turn to follow a drone that comes close, and then the drone destroys them.


func _init() -> void:
	name = "The Quiet Way Home"
	date = "Present day"
	chapter = 8
	intro = "This mission is invented, and so is its place. A rescue team is aboard a slow transport with a long way to go. In your F-35, stay off the radar and let your two drones clear the way."
	objectives = [
		"Bring the team's transport home",
	]
	guide = [
		["drone", "Press DRONE to send one at the nearest danger. A radar turns to follow it, and then it strikes."],
		["f35", "Radar only sees you inside a beam. Send a drone, then slip past while it looks away."],
		["technical", "The ring shows how long until a gun truck fires at the transport. The transport can't dodge."],
		["cv22", "You have two drones, and each needs a moment after a strike. Don't send both too early."],
	]
	won_title = "Everyone is home"
	won_text = "No drone wingman like these is in regular service yet. The Air Force is testing the first ones and hopes to have 500 by 2032. People still argue about how much a machine should be allowed to decide in war."
	goal = "bombers"
	goal_label = "Transport"
	jet = true
	unarmed = true
	stealth = true
	radar = true
	drones = 2
	bombers = true
	bomber_pic = "cv22"
	bomber_size = 0.9
	formation = [Vector2(-40, 84)]
	bombers_lost = "The transport was lost. Send a drone at the gun truck with the shortest ring before it fires."
	action = "DRONE"
	plane = "f35"
	handling = 1.35
	start_y = 0.66
	floor_y = 0.78
	ground = "res://art/ground/highland"
	ground_loop = Vector2i(3, 10)
	scroll = 62.0
	altitude = 1.7
	light = Color(0.62, 0.68, 0.86)
	bullet_speed = 1.15
	pace = 1.5
	level_notes = [
		"Checkpoints repair your plane.",
		"15% more dangers. Guns fire 15% faster, and radar spots you 15% sooner. No repairs at checkpoints.",
		"30% more dangers. Guns fire 30% faster, and radar spots you 30% sooner. No repairs at checkpoints.",
	]
	checkpoints = [0.0, 38.0, 78.0]
	hints = [
		{"t": 0.4, "text": "The team is aboard. Clear the way home."},
		{"t": 4, "text": "Radar ahead. Press DRONE to draw it away.", "keys": "Radar ahead. Press Space to send a drone."},
		{"t": 12, "text": "A gun truck. Send a drone before its ring runs out."},
		{"t": 39, "text": "Two at once. Send a drone at each."},
		{"t": 79, "text": "Last ridge. Keep one drone ready."},
	]
	waves = [
		{"t": 3, "type": "radar", "x": 180, "start": 1.2, "turn": 0.8},
		{"t": 11, "type": "technical", "x": 100, "secs": 9},
		{"t": 17, "type": "radar", "x": 270, "start": 2.6, "turn": -0.8},
		{"t": 22, "type": "technical", "x": 220, "secs": 8},
		{"t": 25, "type": "nest", "x": 80, "squad": false},
		{"t": 29, "type": "radar", "x": 120, "start": 0.8, "turn": 0.9},
		{"t": 32, "type": "technical", "x": 290, "secs": 8},

		{"t": 39, "type": "technical", "x": 80, "secs": 8},
		{"t": 40, "type": "radar", "x": 260, "start": 2.4, "turn": -0.8},
		{"t": 45, "type": "nest", "x": 180, "squad": false, "seek": true},
		{"t": 50, "type": "technical", "x": 280, "secs": 7.5},
		{"t": 51, "type": "technical", "x": 110, "secs": 8.5},
		{"t": 57, "type": "radar", "x": 90, "start": 0.6, "turn": 0.9},
		{"t": 59, "type": "radar", "x": 280, "start": 2.4, "turn": -0.9},
		{"t": 65, "type": "technical", "x": 190, "secs": 7.5},
		{"t": 68, "type": "nest", "x": 70, "squad": false},

		{"t": 78, "type": "radar", "x": 180, "start": 1.4, "turn": 1.0},
		{"t": 79.5, "type": "technical", "x": 80, "secs": 7.5},
		{"t": 84, "type": "technical", "x": 280, "secs": 7},
		{"t": 87, "type": "nest", "x": 120, "squad": false, "seek": true},
		{"t": 91, "type": "radar", "x": 270, "start": 2.2, "turn": -1.0},
		{"t": 92.5, "type": "technical", "x": 130, "secs": 7.5},
		{"t": 98, "type": "technical", "x": 220, "secs": 7},
		{"t": 99, "type": "radar", "x": 70, "start": 0.6, "turn": 1.0},
		{"t": 103, "type": "nest", "x": 300, "squad": false, "seek": true},
		{"t": 105, "type": "technical", "x": 110, "secs": 7},
		{"t": 118, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	var left := maxi(0, sim.bombers[0].hp) * 100 / Sim.BOMBER_HP
	return [left >= 70, "Bring the transport home with at least 70%% of its health (it had %d%%)" % left]
