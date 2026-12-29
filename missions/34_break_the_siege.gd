extends Mission
## CHAPTER 9, MISSION 2: Break the Siege, an invented future.
## New skill: slide out from behind a tower to fire, and back into cover. The rules are in scripts/open_siege.gd.
## Each wave is a stronghold. guards has one list for the first stronghold you attack, one for the second and so on.
## "at" is how much of the stronghold is gone when a group comes, and "from" is its side: 0 right, 90 below, 180 left, 270 above.


func _init() -> void:
	name = "Break the Siege"
	date = "The future"
	chapter = 9
	jet = true
	plane = "falcata"
	altitude = 1.3
	intro = "The machines have taken a city and dug in. This time you attack. Destroy their four strongholds, in any order, and use the towers for cover. Each one you break frees a district, but the rest send out more defenders."
	objectives = [
		"Destroy all 4 strongholds",
	]
	guide = [
		["falcata", "The controls are the same as in Open Sky: left thumb moves, right thumb turns your nose."],
		["fort", "A stronghold glows before it fires. Slide behind a tower, wait for the burst to end, then slide out and shoot while it reloads."],
		["lancer", "Nothing gets through a tower. Stand in front of one when a machine charges, then slide away, and it crashes."],
		["button", "Yellow arrows at the edge point to the strongholds that are left."],
	]
	won_title = "The city is free"
	won_text = "One stronghold was still sending orders. They lead to a base in the desert."
	goal = "supplies"
	goal_label = "Strongholds"
	open = Vector2(1920, 1920)
	start = Vector2(960, 960)
	rules = "siege"
	roam_gap = 7.0
	ground = "res://art/ground/city"
	level_notes = [
		"Each stronghold you destroy repairs your plane.",
		"15% more machines, which fire 15% faster and are 15% tougher. Destroying a stronghold doesn't repair your plane.",
		"30% more machines, which fire 30% faster and are 30% tougher. Destroying a stronghold doesn't repair your plane.",
	]
	hints = [
		{"t": 0.4, "text": "Attack! Follow a yellow arrow to a stronghold."},
	]
	towers = [
		Rect2(300, 72, 120, 96), Rect2(72, 300, 96, 120), Rect2(548, 298, 104, 124), Rect2(298, 548, 124, 104),
		Rect2(545, 545, 110, 110), Rect2(75, 555, 90, 90), Rect2(1500, 72, 120, 96), Rect2(1268, 298, 104, 124),
		Rect2(1752, 300, 96, 120), Rect2(1498, 548, 124, 104), Rect2(1265, 545, 110, 110), Rect2(1755, 555, 90, 90),
		Rect2(298, 1268, 124, 104), Rect2(72, 1500, 96, 120), Rect2(548, 1498, 104, 124), Rect2(300, 1752, 120, 96),
		Rect2(545, 1265, 110, 110), Rect2(75, 1275, 90, 90), Rect2(1498, 1268, 124, 104), Rect2(1268, 1498, 104, 124),
		Rect2(1752, 1500, 96, 120), Rect2(1500, 1752, 120, 96), Rect2(1265, 1265, 110, 110), Rect2(1755, 1275, 90, 90),
		Rect2(790, 75, 100, 90), Rect2(1035, 305, 90, 110), Rect2(785, 1515, 110, 90), Rect2(1035, 1750, 90, 100),
		Rect2(70, 790, 100, 100), Rect2(1750, 1030, 100, 100), Rect2(78, 1025, 84, 110), Rect2(1758, 785, 84, 110),
		Rect2(798, 318, 84, 84), Rect2(1038, 1518, 84, 84),
	]
	guards = [
		[{"at": 0.0, "type": "wasp", "n": 2, "from": 0}, {"at": 0.45, "type": "lancer", "n": 1, "from": 180}],
		[{"at": 0.0, "type": "wasp", "n": 2, "from": 90}, {"at": 0.3, "type": "lancer", "n": 1, "from": 0}, {"at": 0.65, "type": "wasp", "n": 2, "from": 270}],
		[{"at": 0.0, "type": "lancer", "n": 1, "from": 270}, {"at": 0.25, "type": "wasp", "n": 3, "from": 180}, {"at": 0.6, "type": "lancer", "n": 2, "from": 60}],
		[{"at": 0.0, "type": "wasp", "n": 3, "from": 0}, {"at": 0.2, "type": "lancer", "n": 2, "from": 200}, {"at": 0.45, "type": "wasp", "n": 3, "from": 90}, {"at": 0.7, "type": "lancer", "n": 2, "from": 300}],
	]
	waves = [
		{"t": 0, "type": "fort", "x": 360, "y": 360},
		{"t": 0, "type": "fort", "x": 1560, "y": 360},
		{"t": 0, "type": "fort", "x": 360, "y": 1560},
		{"t": 0, "type": "fort", "x": 1560, "y": 1560},
	]


func medal(sim: Sim) -> Array:
	var n: int = sim.crashed
	return [n >= 2, "Make 2 charging machines crash into towers (you made %d)" % n]
