extends Mission
## CHAPTER 10, MISSION 2: Dark Side of the Moon, an invented future.
## New skill: use gravity to gain speed. The rules are in scripts/open_moon.gd.
## guards has the groups that can come while no blockade ship is gone, one is gone and so on.


func _init() -> void:
	name = "Dark Side of the Moon"
	date = "The future"
	chapter = 11
	jet = true
	plane = "meridian"
	guns = 2
	open = Vector2(1920, 1920)
	skins = {"wasp": "mite", "lancer": "barb"}
	intro = "The aliens have circled the Moon to starve out the base on its far side. Break their blockade, then bring three supply ships around to the people waiting there."
	objectives = [
		"Destroy the 4 blockade ships",
		"Bring at least 2 of 3 supply ships to the Moon base",
	]
	guide = [
		["meridian", "Your Meridian drifts like the training ships, and carries the ability of the one you picked. You can change your pick by flying Space Training again."],
		["blocker", "The Moon pulls you in, and its pull makes you faster. Dive close and swing around it to reach the next blockade ship."],
		["hauler", "Then stay with the supply ships as they fly around the Moon. Blue arrows point to them."],
		["button", "On Easy, you bounce off the Moon. On Medium and Hard, hitting it at speed costs you a hit."],
	]
	won_title = "The base is supplied"
	won_text = "From the far side of the Moon, the crew saw it first: the mothership, on its way to Earth."
	goal = "supplies"
	goal_label = "Goals"
	start = Vector2(960, 1720)
	rules = "moon"
	roam_gap = 11.0
	ground = "res://art/ground/moon"
	level_notes = [
		"Each blockade ship you destroy repairs your ship.",
		"15% more enemies, which fire 15% faster and are 15% tougher. Destroying a blockade ship doesn't repair your ship.",
		"30% more enemies, which fire 30% faster and are 30% tougher. Destroying a blockade ship doesn't repair your ship.",
	]
	hints = [
		{"t": 0.4, "text": "Four ships circle the Moon. Swing around it to reach them."},
	]
	guards = [
		[{"type": "wasp", "n": 2}],
		[{"type": "wasp", "n": 2}, {"type": "shade", "n": 1}],
		[{"type": "shade", "n": 1}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "shade", "n": 1}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "shade", "n": 1}, {"type": "lancer", "n": 1}],
	]


func medal(sim: Sim) -> Array:
	return [sim.landed == 3, "Bring all 3 supply ships home (you brought %d)" % sim.landed]
