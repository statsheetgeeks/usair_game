extends SceneTree
## Plays every mission by computer, without a screen, and checks the rules still hold.
## Run with: godot --headless --path . --script res://tests/check_mission.gd

const TICK := 1.0 / 60.0

var _failed := 0


func _initialize() -> void:
	for file in DirAccess.get_files_at("res://missions"):
		if file.ends_with(".gd"):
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

	# Sweeping across the screen while nothing can hurt the plane should finish the mission
	var ticks := 0
	while ended[0] == "" and ticks < 60 * 600:
		sim.p.safe = 10.0
		sim.p.x = 180.0 + 140.0 * sin(ticks * 0.0117)
		sim.p.y = sim.height * 0.8
		sim.step(TICK)
		ticks += 1
	_expect(ended[0] == "won", "the mission can be finished")
	_expect(sim.next_wave == sim.mission.waves.size(), "every wave appears")
	_expect(sim.freed <= sim.mission.squads(), "no squad is counted twice")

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
	_expect(sim.p.hp == Sim.ARMOUR and sim.hits == 3, "a retry repairs the plane and remembers the hits")

	# Upgrades and repairs never go past their limits
	for kind: String in ["repair", "crate"]:
		for i in 6:
			var d := Sim.Drop.new()
			d.kind = kind
			d.x = sim.p.x
			d.y = sim.p.y
			sim.drops.append(d)
	sim.step(TICK)
	_expect(sim.p.hp == Sim.ARMOUR and sim.p.gun == Sim.MAX_GUN, "armour and guns stay within their limits")


func _check_markings() -> void:
	print("markings")
	for folder in DirAccess.get_directories_at("res://art/markings"):
		for plane: String in ["player", "scout", "twoseater", "ace", "balloon"]:
			var mark := "res://art/markings/%s/%s.png" % [folder, plane]
			var fits: bool = ResourceLoader.exists(mark) and load(mark).get_size() == load("res://art/sprites/%s.png" % plane).get_size()
			_expect(fits, "%s markings fit the %s" % [folder, plane])


func _expect(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		_failed += 1
