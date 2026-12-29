extends Mission
## CHAPTER 10, MISSION 3: One Team, the end of the campaign.
## Everything the player has learned, in two parts: the mothership in space, then the ground. The rules are in
## scripts/open_team.gd. guards has the groups that can come after each goal.


func _init() -> void:
	name = "One Team"
	date = "The future"
	chapter = 11
	jet = true
	plane = "meridian"
	guns = 2
	open = Vector2(1920, 1920)
	skins = {"wasp": "mite", "lancer": "barb"}
	intro = "The mothership is over Earth. The Space Force has two ships left to send with you. Break it open, then follow whatever gets away, all the way down to the ground if you have to."
	objectives = [
		"Destroy the mothership's 4 guns and its core",
		"Follow its landers down and free all 4 squads",
	]
	guide = [
		["meridian", "Your Meridian drifts like the training ships, and carries the ability of the one you picked. You can change your pick by flying Space Training again."],
		["mothership", "Its hull stops bullets, like the Giant's. Circle it to reach the guns on its rim, then attack the core."],
		["frigate", "Two Space Force ships fire at it with you."],
		["falcata", "Down on the ground you fly the Falcata again, which stops when you lift your thumb."],
	]
	won_title = "One team"
	won_text = "In September 1918, a pilot in a wood and canvas plane answered a call from pinned infantry. You just answered the last one. Thank you for flying."
	goal = "supplies"
	goal_label = "Goals"
	start = Vector2(960, 1560)
	rules = "team"
	roam_gap = 11.0
	ground = "res://art/ground/deep"
	ground_down = "res://art/ground/front"
	level_notes = [
		"Every second goal repairs your plane.",
		"15% more enemies, which fire 15% faster and are 15% tougher. Goals don't repair your plane.",
		"30% more enemies, which fire 30% faster and are 30% tougher. Goals don't repair your plane.",
	]
	hints = [
		{"t": 0.4, "text": "It's straight ahead. The fleet is with you."},
	]
	guards = [
		[{"type": "wasp", "n": 2}],
		[{"type": "wasp", "n": 2}, {"type": "shade", "n": 1}],
		[{"type": "shade", "n": 1}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "shade", "n": 1}],
		[{"type": "wasp", "n": 2}, {"type": "shade", "n": 1}],
		[{"type": "wasp", "n": 2}, {"type": "shade", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "shade", "n": 1}],
		[{"type": "wasp", "n": 3}, {"type": "lancer", "n": 2}],
	]


func medal(sim: Sim) -> Array:
	return [sim.tries == 0, "Finish without being shot down (you were shot down %d %s)" % [sim.tries, "time" if sim.tries == 1 else "times"]]
