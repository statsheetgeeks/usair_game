extends Mission
## CHAPTER 10, MISSION 1: First Contact, an invented future.
## New skill: get behind enemies whose shields cover only the front. The rules are in scripts/open_contact.gd.
## guards has the groups of each wave. "gap" is how many seconds pass before the next group.


func _init() -> void:
	name = "First Contact"
	date = "The future"
	chapter = 11
	jet = true
	plane = "meridian"
	guns = 2
	open = Vector2(1920, 1920)
	skins = {"wasp": "mite", "lancer": "barb"}
	intro = "The builders of the machines have come, and the first thing in their way is a Space Force station. Its repair crews are still outside. Hold them off until the fleet can launch."
	objectives = [
		"Clear all 5 waves of aliens",
		"Keep the station standing",
	]
	guide = [
		["meridian", "Your Meridian drifts like the training ships, and carries the ability of the one you picked. You can change your pick by flying Space Training again."],
		["shade", "Alien scouts have shields that cover only their front. Drift past one, turn, and fire before it comes around."],
		["pod", "Four repair crews work around the station. You earn a medal if they all make it."],
	]
	won_title = "The station holds"
	won_text = "The fleet is launching. The aliens have cut off the base on the far side of the Moon."
	goal = "supplies"
	goal_label = "Waves"
	start = Vector2(960, 1180)
	home = Vector2(960, 960)
	rules = "contact"
	ground = "res://art/ground/orbit"
	level_notes = [
		"Each wave you clear repairs your ship.",
		"15% more enemies, which fire 15% faster and are 15% tougher. Clearing a wave doesn't repair your ship.",
		"30% more enemies, which fire 30% faster and are 30% tougher. Clearing a wave doesn't repair your ship.",
	]
	hints = [
		{"t": 0.4, "text": "They're coming from every side. Stay close to the station."},
	]
	guards = [
		[{"type": "shade", "n": 2, "from": 270}],
		[{"type": "wasp", "n": 3, "from": 0, "gap": 7}, {"type": "shade", "n": 2, "from": 180}],
		[{"type": "shade", "n": 3, "from": 90, "gap": 9}, {"type": "lancer", "n": 2, "from": 270}],
		[{"type": "wasp", "n": 4, "from": 200, "gap": 8}, {"type": "shade", "n": 3, "from": 340}],
		[{"type": "shade", "n": 3, "from": 270, "gap": 11}, {"type": "lancer", "n": 2, "from": 30, "gap": 8}, {"type": "shade", "n": 2, "from": 150}],
	]


func medal(sim: Sim) -> Array:
	var n: int = sim.pods_left()
	return [n == 4, "Save all 4 repair crews (you saved %d)" % n]
