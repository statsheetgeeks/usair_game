extends Mission
## CHAPTER 9, MISSION 3: Two Bases, an invented future.
## New skill: choose when to push forward and when to turn back. The rules are in scripts/open_bases.gd.
## Each wave is a part of the enemy base. guards has the group for each raid on your base. The last one repeats.


func _init() -> void:
	name = "Two Bases"
	date = "The future"
	chapter = 9
	jet = true
	plane = "falcata"
	altitude = 1.3
	intro = "The Space Force runs a ground station in the desert, and the machines have built a base within reach of it. Keep the station standing and destroy theirs. You can't be in both places, but a satellite can help."
	objectives = [
		"Destroy the enemy base: 3 guns, then the core",
		"Keep your own base standing",
	]
	guide = [
		["station", "This is your base, at the bottom of the map. When its arrow flashes red, it is under attack."],
		["turret", "The enemy base is at the top. Its core has a shield until all three guns are gone."],
		["button", "STRIKE: when the satellite is overhead, a button lights up between your thumbs. Its strike always goes to the base you're farther from."],
		["wasp", "Machines leave their base for yours all the time. Shoot them on the way and you save yourself a trip back."],
	]
	won_title = "Their base is gone"
	won_text = "The station tracked one last message from the core. It was calling something much larger."
	goal = "supplies"
	goal_label = "Base destroyed"
	open = Vector2(1440, 1920)
	start = Vector2(720, 1420)
	home = Vector2(720, 1640)
	rules = "bases"
	roam_gap = 15.0
	guns = 2
	ground = "res://art/ground/desert_future"
	level_notes = [
		"Each gun you destroy repairs your plane.",
		"15% more machines, which fire 15% faster and are 15% tougher. Destroying a gun doesn't repair your plane.",
		"30% more machines, which fire 30% faster and are 30% tougher. Destroying a gun doesn't repair your plane.",
	]
	hints = [
		{"t": 0.4, "text": "Your base is below you. Theirs is at the top of the map."},
	]
	guards = [
		[{"type": "wasp", "n": 3}],
		[{"type": "wasp", "n": 3}, {"type": "lancer", "n": 1}],
		[{"type": "wasp", "n": 4}, {"type": "lancer", "n": 1}],
		[{"type": "hive", "n": 1}, {"type": "wasp", "n": 2}],
		[{"type": "wasp", "n": 4}, {"type": "lancer", "n": 2}],
		[{"type": "wasp", "n": 5}, {"type": "lancer", "n": 1}],
	]
	waves = [
		{"t": 0, "type": "turret", "x": 400, "y": 380},
		{"t": 0, "type": "turret", "x": 720, "y": 520},
		{"t": 0, "type": "turret", "x": 1040, "y": 380},
		{"t": 0, "type": "core", "x": 720, "y": 280},
	]


func medal(sim: Sim) -> Array:
	var left: int = maxi(0, sim.station) * 100 / sim.STATION_HP
	return [left >= 50, "Keep your base above half health (it ended at %d%%)" % left]
