extends Mission
## BONUS: Space training, between the two futures.
## New skill: drift. The rules are in scripts/open_training.gd, and how each ship flies is in scripts/open_space.gd.
## Each course has its rings in order, how many rocks drift around, and how many practice drones come after the rings.


func _init() -> void:
	name = "Space Training"
	date = "The future"
	chapter = 10
	intro = "The Giant's signal is still traveling. Whatever hears it, the Space Force wants to be ready. Test three prototype ships in orbit, then pick the one whose ability your next ship, the Meridian, will carry. Nothing here shoots back."
	objectives = [
		"Fly all 3 ships through their courses",
		"Pick the ship you want",
	]
	guide = [
		["dart", "Nothing slows you down in space. Lift your left thumb and you keep drifting. Push the other way to stop."],
		["button", "Each ship has its own ability, on the button between your thumbs."],
		["bulwark", "Rocks cost you a hit. Only the Bulwark's shield can smash them."],
		["target", "After the rings, clear the practice drones. They run away, but they don't shoot."],
	]
	won_title = "You're ready"
	won_text = "Far beyond the Moon, something has started to answer the signal."
	goal = "supplies"
	goal_label = "Ships tested"
	jet = true
	open = Vector2(1920, 1920)
	start = Vector2(960, 1180)
	home = Vector2(960, 960)
	rules = "training"
	guns = 2
	plane = "dart"
	ground = "res://art/ground/orbit"
	level_notes = [
		"Finishing a course repairs your ship.",
		"15% more rocks and practice drones. They move 15% faster, and the drones are 15% tougher. Finishing a course doesn't repair your ship.",
		"30% more rocks and practice drones. They move 30% faster, and the drones are 30% tougher. Finishing a course doesn't repair your ship.",
	]
	courses = [
		{"rocks": 8, "targets": 3,
			"hint": "Dart: fast. BOOST throws you the way your nose points.",
			"hunt": "Now clear the practice drones.",
			"gates": [Vector2(960, 760), Vector2(1240, 420), Vector2(1620, 560), Vector2(1660, 1020), Vector2(1380, 1440), Vector2(900, 1600), Vector2(420, 1380), Vector2(300, 880)]},
		{"rocks": 34, "targets": 4,
			"hint": "Bulwark: tough. Its SHIELD smashes rocks for a few seconds.",
			"hunt": "Clear the drones. With the shield up, you can ram them.",
			"gates": [Vector2(560, 700), Vector2(860, 360), Vector2(1340, 440), Vector2(1560, 860), Vector2(1240, 1260), Vector2(720, 1420)]},
		{"rocks": 12, "targets": 8,
			"hint": "Shepherd: leads drones. SEND them at the two closest targets.",
			"hunt": "Eight targets. Let your drones do some of the work.",
			"gates": [Vector2(1080, 1240), Vector2(1460, 1000), Vector2(1200, 640), Vector2(760, 600), Vector2(480, 960)]},
	]


func medal(sim: Sim) -> Array:
	var limit := 180
	var n := ceili(sim.flown)
	return [n <= limit, "Fly the three courses in %d seconds (you took %d)" % [limit, n]]
