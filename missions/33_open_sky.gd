extends Mission
## CHAPTER 9, MISSION 1: Open Sky, an invented future.
## New skill: fly in every direction. This mission uses the rules in scripts/open_sim.gd. Each wave is a crew
## and its place on the map. guards has one list for the first crew you reach, one for the second and so on.
## "at" is how far the loading is when a group comes, and "from" is its side: 0 right, 90 below, 180 left, 270 above.


func _init() -> void:
	name = "Open Sky"
	date = "The future"
	chapter = 9
	intro = "The sea has covered these islands, and machines that nobody can trace are attacking the rescue crews. Your Falcata can hover, slide sideways and even back away. Reach all three crews, in any order."
	objectives = [
		"Guard all 3 rescue crews while they load",
	]
	guide = [
		["falcata", "Left thumb: slide anywhere on the left side to move. You fly fastest nose first, slower sideways and slowest backward."],
		["button", "Right thumb: slide anywhere on the right side to turn your nose. Your guns fire wherever it points. Lift it, and the nose follows your flight."],
		["cv22", "Yellow arrows at the edge point to the crews. Stay inside a crew's ring until the green circle is full."],
		["lancer", "A red line means a charge is coming. Slide out of it sideways."],
	]
	won_title = "All three crews are out"
	won_text = "The machines carry no flag, no maker's mark and no pilot. Whoever built them is still out there."
	goal = "supplies"
	goal_label = "Crews out"
	jet = true
	open = Vector2(1920, 1920)
	start = Vector2(960, 1000)
	roam_gap = 7.0
	plane = "falcata"
	ground = "res://art/ground/islands"
	altitude = 1.3
	level_notes = [
		"Each crew you load repairs your plane.",
		"15% more machines, which fire 15% faster and are 15% tougher. Loading a crew doesn't repair your plane.",
		"30% more machines, which fire 30% faster and are 30% tougher. Loading a crew doesn't repair your plane.",
	]
	hints = [
		{"t": 0.4, "text": "Left thumb moves. Right thumb turns your nose.", "keys": "Arrow keys move. Hold Space to face the nearest enemy."},
		{"t": 6.0, "text": "Follow a yellow arrow to a crew. Any order is fine."},
	]
	guards = [
		[{"at": 0.02, "type": "wasp", "n": 2, "from": 270}, {"at": 0.3, "type": "wasp", "n": 2, "from": 180}, {"at": 0.55, "type": "lancer", "n": 1, "from": 0}, {"at": 0.72, "type": "wasp", "n": 2, "from": 90}],
		[{"at": 0.02, "type": "wasp", "n": 3, "from": 0}, {"at": 0.25, "type": "lancer", "n": 1, "from": 180}, {"at": 0.45, "type": "wasp", "n": 3, "from": 270}, {"at": 0.65, "type": "lancer", "n": 2, "from": 90}],
		[{"at": 0.02, "type": "hive", "n": 1, "from": 300}, {"at": 0.08, "type": "wasp", "n": 2, "from": 180}, {"at": 0.35, "type": "lancer", "n": 2, "from": 60}, {"at": 0.6, "type": "wasp", "n": 3, "from": 0}, {"at": 0.75, "type": "lancer", "n": 1, "from": 200}],
	]
	waves = [
		{"t": 0, "type": "pocket", "x": 330, "y": 480},
		{"t": 0, "type": "pocket", "x": 1580, "y": 560},
		{"t": 0, "type": "pocket", "x": 880, "y": 1620},
	]


func medal(sim: Sim) -> Array:
	var worst := OpenSim.CREW_HP
	for k in (sim as OpenSim).crews:
		worst = mini(worst, k.hp)
	return [worst >= OpenSim.CREW_HP / 2, "Keep every crew's plane above half health (the worst had %d%%)" % (maxi(0, worst) * 100 / OpenSim.CREW_HP)]
