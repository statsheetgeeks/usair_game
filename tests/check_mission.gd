extends SceneTree
## Plays every mission by computer, without a screen, and checks the rules still hold.
## Run with: godot --headless --path . --script res://tests/check_mission.gd

const TICK := 1.0 / 60.0

var _failed := 0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()   # add "-- 05" to check just one mission
	for file in DirAccess.get_files_at("res://missions"):
		if file.ends_with(".gd") and (only.is_empty() or file.begins_with(only[0])):
			_check_mission("res://missions/" + file)
	_check_markings()
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))


func _check_mission(path: String) -> void:
	print(path)
	var ended := [""]
	var sim := Sim.new(load(path).new())
	sim.lost.connect(func(_blame: String) -> void: ended[0] = "lost")
	sim.won.connect(func() -> void: ended[0] = "won")

	# A pilot who can't be hurt should be able to finish the mission and earn its special medal
	var ticks := 0
	while ended[0] == "" and ticks < 60 * 600:
		sim.p.safe = 10.0
		_pilot(sim, ticks)
		sim.step(TICK)
		ticks += 1
	_expect(ended[0] == "won", "the mission can be finished (%d seconds)" % (ticks / 60))
	_expect(sim.next_wave == sim.mission.waves.size(), "every wave appears")
	var done := sim.progress()
	_expect(done[0] <= done[1], "progress never passes its total (%d of %d)" % done)
	if sim.mission.goal != "squads" or sim.mission.careful:
		_expect(sim.mission.medal(sim)[0], "the special medal can be earned: " + sim.mission.medal(sim)[1])

	# Three hits and the plane is down, and never sooner
	sim.start_over()
	ended[0] = ""
	for hit in 3:
		_expect(sim.dead_for == 0.0, "still flying after %d hits" % hit)
		sim.p.safe = 0.0
		sim._hurt("ram")
	_expect(sim.dead_for > 0.0, "3 hits bring the plane down")
	for i in 120:
		if ended[0] == "":
			sim.step(TICK)
	_expect(ended[0] == "lost", "being shot down ends the attempt")
	sim.retry()
	_expect(sim.p.hp == Sim.HEALTH and sim.hits == 3, "a retry repairs the plane and remembers the hits")

	# Upgrades and repairs never go past their limits
	for kind: String in ["repair", "crate"]:
		for i in 6:
			var d := Sim.Drop.new()
			d.kind = kind
			d.x = sim.p.x
			d.y = sim.p.y
			sim.drops.append(d)
	sim.step(TICK)
	_expect(sim.p.hp == Sim.HEALTH and sim.p.gun == Sim.MAX_GUN, "health and guns stay within their limits")


func _pilot(sim: Sim, ticks: int) -> void:
	var to := TestPilot.plan(sim, ticks)
	sim.steer = Vector2.ZERO
	var go := (to - Vector2(sim.p.x, sim.p.y)).limit_length(5.0)
	sim._place(sim.p.x + go.x, sim.p.y + go.y)


func _check_markings() -> void:
	print("markings")
	for folder in DirAccess.get_directories_at("res://art/markings"):
		for plane: String in ["player", "wingman", "dh4", "bomber", "p40", "p400", "b26", "zero", "val", "kate", "scout", "twoseater", "ace", "balloon"]:
			var mark := "res://art/markings/%s/%s.png" % [folder, plane]
			var fits: bool = ResourceLoader.exists(mark) and load(mark).get_size() == load("res://art/sprites/%s.png" % plane).get_size()
			_expect(fits, "%s markings fit the %s" % [folder, plane])


func _expect(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		_failed += 1
