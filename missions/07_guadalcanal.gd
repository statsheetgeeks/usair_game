extends Mission
## CHAPTER 2, MISSION 3: Guadalcanal, September 14, 1942.
## New skill: fire close to friendly troops. The guns fire only while FIRE is held, and three bursts
## into the Marines end the mission. On nests, side and below place the Marines next to the gun:
## side is left (-) or right (+), below is how far toward you they are.


func _init() -> void:
	name = "Guadalcanal"
	date = "September 14, 1942"
	chapter = 1
	intro = "The Marines have held the ridge all night. At first light, knock out the guns right in front of them."
	objectives = [
		"Knock out the guns in front of the Marines' line",
		"Hold on until the end of the attack",
	]
	guide = [
		["button", "Your guns fire only while you hold FIRE. Let go to stop."],
		["soldier", "Look for the Marines' helmets close to the guns. Never fire with them straight ahead."],
		["nest", "If Marines are in front of a gun, move sideways until your line to the gun is clear."],
	]
	won_title = "The ridge holds"
	won_text = "Three P-400s made the real attack at dawn, at treetop height. The Marines kept the ridge, and with it the airfield."
	goal_label = "Relieved"
	plane = "p400"
	handling = 1.05
	hold_fire = true
	careful = true
	action = "FIRE"
	altitude = 0.55
	start_y = 0.68
	skins = {"scout": "zero", "twoseater": "kate"}
	ground = "res://art/ground/ridge"
	ground_loop = Vector2i(3, 10)
	daybreak = true
	light = Color(0.56, 0.6, 0.78)
	light_end = Color(1.0, 0.95, 0.86)
	bullet_speed = 1.22
	pace = 1.35
	checkpoints = [0.0, 40.0, 80.0]
	hints = [
		{"t": 0.4, "text": "Hold FIRE to shoot. Let go to stop.", "keys": "Hold Space to shoot. Let go to stop."},
		{"t": 5.0, "text": "Your bullets can hit the Marines here. Line up on the gun, not on them."},
		{"t": 19.0, "text": "Marines in front of the gun. Come at it from the side."},
	]
	waves = [
		{"t": 4, "type": "nest", "x": 200, "side": -56, "below": 10},
		{"t": 10, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 15, "type": "marines", "x": 90},
		{"t": 17, "type": "nest", "x": 215, "side": -24, "below": 62},
		{"t": 22, "type": "nest", "x": 120, "side": 52, "below": 0},
		{"t": 26, "type": "flak", "x": 280},
		{"t": 28, "type": "scout", "x": 180, "move": "swoop", "n": 4, "gap": 0.5},
		{"t": 34, "type": "twoseater", "x": 180},

		{"t": 42, "type": "nest", "x": 130, "side": 46, "below": 20},
		{"t": 43, "type": "nest", "x": 262, "side": -40, "below": 30},
		{"t": 48, "type": "marines", "x": 200},
		{"t": 50, "type": "scout", "move": "crossR", "n": 4, "gap": 0.5},
		{"t": 54, "type": "flak", "x": 80},
		{"t": 56, "type": "nest", "x": 190, "side": 22, "below": 64},
		{"t": 61, "type": "scout", "x": 180, "move": "dive", "n": 4, "gap": 0.8},
		{"t": 67, "type": "nest", "x": 95, "side": 50, "below": 8},
		{"t": 69, "type": "twoseater", "x": 240},

		{"t": 82, "type": "nest", "x": 180, "side": -48, "below": 14},
		{"t": 84, "type": "marines", "x": 250},
		{"t": 86, "type": "nest", "x": 110, "side": -20, "below": 62},
		{"t": 88, "type": "nest", "x": 270, "side": 44, "below": 18},
		{"t": 90, "type": "scout", "x": 180, "move": "swoop", "n": 5, "gap": 0.5},
		{"t": 95, "type": "flak", "x": 180},
		{"t": 97, "type": "nest", "x": 235, "side": -46, "below": 24},
		{"t": 99, "type": "nest", "x": 105, "side": 44, "below": 24},
		{"t": 101, "type": "twoseater", "x": 180},
		{"t": 104, "type": "scout", "x": 180, "move": "vee", "n": 5},
		{"t": 115, "type": "end"},
	]


func medal(sim: Sim) -> Array:
	return [sim.friendly == 0, "Never hit the Marines (you hit them %d times)" % sim.friendly]
