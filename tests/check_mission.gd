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
	_check_levels()
	_check_markings()
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))


func _check_mission(path: String) -> void:
	if not load(path).can_instantiate():
		_expect(false, "the mission file loads without errors: " + path)
		return
	for level in Sim.LEVELS:
		_fly(path, level)


func _fly(path: String, level: Dictionary) -> void:
	print("%s, %s" % [path, level.name])
	var ended := [""]
	var sim := Sim.new(load(path).new())
	sim.level = level
	var m := sim.mission
	_expect(m.intro != "" and not m.objectives.is_empty() and not m.guide.is_empty(), "the Mission Objective page is filled in")
	for g: Array in m.guide:
		_expect(g.size() == 2 and (g[0] == "button" or ResourceLoader.exists("res://art/sprites/%s.png" % g[0])), "the guide's %s picture exists" % g[0])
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

	if sim.mission.bombs:
		for type: String in ["bunker", "bridge"]:
			sim.reset()
			sim._make({"type": type, "x": 200.0}, 0)
			var f := sim.foes[0]
			f.y = 300.0
			var full := f.hp
			var b := Sim.Shot.new()
			b.x = f.x
			b.y = f.y
			sim.shots.append(b)
			sim._step_shots(TICK)
			_expect(f.hp == full and b.gone, "bullets bounce off a " + type)
			sim._place(f.x, f.y + Sim.BOMB_AHEAD)
			sim.press(true)
			sim.press(false)
			for i in 45:
				sim._step_bombs(TICK)
			_expect(f.gone, "one bomb destroys a " + type)
		sim.start_over()

	if m.unarmed:
		sim.reset()
		for i in 120:
			sim.p.safe = 10.0
			sim.step(TICK)
		_expect(sim.shots.is_empty(), "a plane without guns never fires")
	if m.cargo:
		_check_cargo(sim)
	if m.goal == "loads":
		_check_landing(sim)
	if m.goal == "line":
		_check_line(sim)
	if m.brakes:
		_check_brakes(sim)
	if m.radar:
		_check_radar(sim)
	if m.camera == "button":
		_check_frame(sim)
	if m.throttle:
		_check_throttle(sim)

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


## A load comes down in the circle that was showing when it was dropped, whatever the wind does.
func _check_cargo(sim: Sim) -> void:
	for wind_at: float in [1.0, 3.5, 9.0]:
		sim.reset()
		sim.elapsed = wind_at
		sim._place(180.0, 500.0)
		sim._make({"type": "pocket", "x": 0.0}, 0)
		var k := sim.pockets[0]
		k.x = sim.cargo_mark().x
		k.y = sim.cargo_mark().y
		sim.press(true)
		sim.press(false)
		for i in 180:
			sim.elapsed += TICK
			sim._step_supplies(TICK)
		_expect(k.fed, "a load lands in the circle with a wind of %d" % roundi(sim.gust()))
	sim.start_over()


func _check_radar(sim: Sim) -> void:
	sim.reset()
	sim._place(180.0, 500.0)
	sim._make({"type": "radar", "x": 180.0}, 0)
	var f := sim.foes[0]
	f.y = 420.0
	f.look = -PI / 2.0
	for i in 60:
		sim._step_radar(TICK)
	_expect(sim.p.spotted == 0.0, "the radar sees nothing outside its beam")
	f.look = PI / 2.0
	for i in 70:
		if sim.shells.is_empty():
			sim._step_radar(TICK)
	_expect(sim.shells.size() == 1 and sim.queue.size() == Sim.SAMS - 1, "a second in the beam brings up %d missiles" % Sim.SAMS)
	sim.start_over()


func _check_frame(sim: Sim) -> void:
	for off: float in [0.0, 30.0, 60.0]:
		sim.reset()
		sim._place(180.0, 500.0)
		sim._make({"type": "site", "pic": "site", "x": 180.0 + off}, 0)
		sim.pockets[0].y = 500.0 - Sim.PHOTO_AHEAD
		sim.press(true)
		sim.press(false)
		_expect(sim.supplied == (1 if off < 50.0 else 0) and sim.sharp == (1 if off == 0.0 else 0), "a target %d off the middle: %d photo, %d sharp" % [off, sim.supplied, sim.sharp])
	sim.start_over()


func _check_throttle(sim: Sim) -> void:
	sim.reset()
	sim.press(true)
	for i in 300:
		sim._step_throttle(TICK)
	_expect(sim.p.speed == 1.0, "holding the throttle reaches full speed")
	sim.p.safe = 0.0
	for i in 1200:
		sim._step_throttle(TICK)
	_expect(sim.overheats > 0 and sim.hits > 0, "full speed for too long overheats the engines")
	sim.press(false)
	for i in 900:
		sim._step_throttle(TICK)
	_expect(sim.p.speed == 0.0 and sim.p.heat < 0.6, "letting go slows down and cools off")
	sim.start_over()


func _check_landing(sim: Sim) -> void:
	for off: float in [0.0, 40.0]:
		sim.reset()
		sim._make({"type": "runway", "x": 180.0}, 0)
		for i in 1500:
			sim._place(180.0 + off, 550.0)
			sim._step_runways(TICK)
			sim.ground_speed = sim.mission.scroll
		_expect(sim.loads == (1 if off == 0.0 else 0), "%s runway: %d landed" % ["on the middle of the" if off == 0.0 else "beside the", sim.loads])
	sim.reset()
	sim._place(20.0, 500.0)
	for i in 90:
		sim._keep_inside(TICK)
	_expect(not sim.shells.is_empty(), "guns open up outside the corridor")
	sim.start_over()


func _check_line(sim: Sim) -> void:
	sim.reset()
	for i in Sim.LOST_LIMIT:
		_expect(sim.failed == "", "the mission goes on after %d breaks" % i)
		sim._make({"type": "tank", "x": 180.0, "secs": 1.0}, 0)
		var f: Sim.Foe = sim.foes[-1]
		f.y = 100.0
		for n in 90:
			sim._advance(f, TICK)
	_expect(sim.failed != "", "%d breaks in the line lose the mission" % Sim.LOST_LIMIT)
	sim.retry()
	_expect(sim.broken == 0 and sim.failed == "", "a retry starts with the line whole")
	sim.start_over()


func _check_brakes(sim: Sim) -> void:
	sim.reset()
	sim._make({"type": "mig", "x": 180.0}, 0)
	var f := sim.foes[0]
	for i in 240:
		sim._chase(f, TICK)
	_expect(f.y > sim.p.y and sim.tailed(), "a MiG settles in behind")
	sim.press(true)
	sim.press(false)
	for i in 120:
		sim._chase(f, TICK)
	_expect(f.y < sim.p.y - 60.0, "the brake sends it past")
	var left := sim.p.fuel
	sim.press(true)
	_expect(sim.p.fuel == left, "the brake needs a moment before it works again")
	sim.reset()
	sim.p.fuel = 0.001
	for i in 30:
		sim.step(TICK)
	_expect(sim.failed != "", "running out of fuel loses the mission")
	for cp in sim.mission.checkpoints.size():
		sim.reset(cp, {"fuel": 0.01} if cp else {})
		_expect(sim.p.fuel * sim.mission.fuel > sim.mission.waves[-1].t - sim.time + 5.0, "checkpoint %d leaves enough fuel to get home" % cp)
	sim.start_over()


## Each difficulty changes what the Mission Objective page says it changes, by that much.
func _check_levels() -> void:
	for level in Sim.LEVELS:
		print("difficulty: ", level.name)
		var sim := Sim.new(load("res://missions/01_st_mihiel.gd").new())
		sim.level = level
		for type: String in ["scout", "nest", "twoseater"]:
			var total := 0
			for i in 200:
				total += sim._toughen(type, Enemies.KIND[type].hp)
			var gain: float = total / (200.0 * Enemies.KIND[type].hp)
			_expect(absf(gain - level.tough) < 0.005, "%s hit points average %.2f times Easy" % [type, gain])

		var left := 0
		for i in 2000:
			var f := Sim.Foe.new()
			f.type = "twoseater"
			sim.drops.clear()
			sim.fx.clear()
			sim._kill(f)
			left += sim.drops.size()
		_expect(absf(left / 2000.0 - level.drops) < 0.05, "%d%% of drops appear" % roundi(left / 20.0))

		sim.start_over()
		sim.p.hp = 1
		sim.time = sim.mission.checkpoints[1]
		sim._checkpoints()
		_expect(sim.checkpoint == 1 and sim.p.hp == (Sim.HEALTH if level.repair else 1), "checkpoint leaves %d health" % sim.p.hp)

		# A nest's guns, timed over a minute
		var f := Sim.Foe.new()
		f.type = "nest"
		f.ground = true
		var fired := 0
		for i in 3600:
			f.y = 100.0
			var before := sim.fire.size()
			sim._move(f, TICK)
			fired += sim.fire.size() - before
		var usual: float = 60.0 / 1.9 * level.pace
		_expect(absf(fired - usual) < 2.5, "a gun nest fires %d times a minute" % fired)


func _pilot(sim: Sim, ticks: int) -> void:
	var to := TestPilot.plan(sim, ticks)
	sim.steer = Vector2.ZERO
	var go := (to - Vector2(sim.p.x, sim.p.y)).limit_length(5.0)
	sim._place(sim.p.x + go.x, sim.p.y + go.y)


func _check_markings() -> void:
	print("markings")
	for folder in DirAccess.get_directories_at("res://art/markings"):
		for plane: String in ["player", "wingman", "dh4", "bomber", "p40", "p400", "b26", "b17", "p51", "p47", "p38", "bf109", "fw190", "me110", "zero", "val", "kate", "c54", "c119", "t6", "yak", "f86", "mig15", "f84", "u2", "rf101", "f104", "sr71", "scout", "twoseater", "ace", "balloon"]:
			var mark := "res://art/markings/%s/%s.png" % [folder, plane]
			var fits: bool = ResourceLoader.exists(mark) and load(mark).get_size() == load("res://art/sprites/%s.png" % plane).get_size()
			_expect(fits, "%s markings fit the %s" % [folder, plane])


func _expect(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		_failed += 1
