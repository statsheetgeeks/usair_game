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
	var sim := OpenSim.pick(load(path).new())
	sim.level = level
	var m := sim.mission
	_expect(m.intro != "" and not m.objectives.is_empty() and not m.guide.is_empty(), "the Mission Objective page is filled in")
	for g: Array in m.guide:
		_expect(g.size() == 2 and (g[0] == "button" or ResourceLoader.exists("res://art/sprites/%s.png" % g[0])), "the guide's %s picture exists" % g[0])
	sim.lost.connect(func(_blame: String) -> void: ended[0] = "lost")
	sim.won.connect(func() -> void: ended[0] = "won")

	# A pilot who can't be hurt should be able to finish the mission and earn its special medal. The computer
	# isn't a perfect shot, so it gets a few tries at the medal, with the same luck in every test run.
	var ticks := 0
	for go in 6:
		seed(go)
		sim.start_over()
		ended[0] = ""
		ticks = 0
		while ended[0] == "" and ticks < 60 * 600:
			sim.p.safe = 10.0
			_pilot(sim, ticks)
			sim.step(TICK)
			ticks += 1
		if ended[0] != "won" or sim.mission.medal(sim)[0]:
			break
	_expect(ended[0] == "won", "the mission can be finished (%d seconds)" % (ticks / 60))
	_expect(sim.next_wave == sim.mission.waves.size(), "every wave appears")
	var done := sim.progress()
	_expect(done[0] <= done[1], "progress never passes its total (%d of %d)" % done)
	if sim.mission.goal != "squads" or sim.mission.careful:
		_expect(sim.mission.medal(sim)[0], "the special medal can be earned: " + sim.mission.medal(sim)[1])

	# Someone who misses everything until the last gate still gets as many tries as it takes
	if m.missiles == "shrike" or m.helicopters:
		sim.start_over()
		ended[0] = ""
		ticks = 0
		while ended[0] == "" and ticks < 60 * 600:
			sim.p.safe = 10.0
			if not sim.gate.is_empty():
				_pilot(sim, ticks)
			sim.step(TICK)
			ticks += 1
		_expect(ended[0] == "won" and sim.progress()[0] >= m.supplies_needed, "a slow start can still be made up (%d of %d)" % sim.progress())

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

	if sim is DeepSim:
		_check_deep(sim)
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
			if m.orbit:
				sim._place(sim.field().x, 640.0)
				sim._circle(5.0)
				f.x = sim.bomb_mark().x
				f.y = sim.bomb_mark().y
			sim._drop_bomb()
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
	if sim is OpenSim:
		_check_open(sim)
	if m.grid:
		_check_calls(sim)
	if m.share:
		_check_marks(sim)
	if m.drones > 0:
		_check_drones(sim)
	if m.stealth and m.bombs:
		_check_doors(sim)
	if m.identify:
		_check_friends(sim)
	if m.goal == "scuds":
		_check_scuds(sim)
	if m.count("homes") > 0:
		_check_homes(sim)
	if m.count("tanker") > 0:
		_check_tanker(sim)
	if m.missiles in ["shrike", "sparrow"]:
		_check_missiles(sim)
	if m.hoist:
		_check_hoist(sim)
	if m.helicopters:
		_check_helicopters(sim)
	if m.chaff:
		_check_chaff(sim)

	# Upgrades and repairs never go past their limits
	for kind: String in ["repair", "crate"]:
		for i in 6:
			if sim is DeepSim:
				(sim as DeepSim)._new(kind, (sim as DeepSim).at.x, (sim as DeepSim).at.y, 0.5)
				continue
			var d := Sim.Drop.new()
			d.kind = kind
			d.x = sim.p.x
			d.y = sim.p.y
			sim.drops.append(d)
	sim.step(TICK)
	_expect(sim.p.hp == Sim.HEALTH and sim.p.gun == Sim.MAX_GUN, "health and guns stay within their limits")


## A load comes down in the circle that was showing when it was dropped, whatever the wind does.
## Missions flown from behind the plane
func _check_deep(s: DeepSim) -> void:
	# The plane goes on for as long as it is pushed, the same way at any number of pictures a second
	var went := []
	for rate: float in [30.0, 60.0, 120.0]:
		s.start_over()
		s.next_wave = s.mission.waves.size()
		s.at = Vector2(-20, 14)
		s.stick = Vector2(1, 0)
		var least := INF
		for i in int(rate):
			var before := s.at.x
			s.step(1.0 / rate)
			if i > rate * 0.5:
				least = minf(least, (s.at.x - before) * rate)
		s.stick = Vector2.ZERO
		went.append(s.at.x)
		_expect(least > 20.0, "a held thumb keeps the plane going at %d pictures a second (slowest %.1f)" % [rate, least])
	_expect(absf(went[0] - went[2]) < 0.6, "the plane goes as far at 30 pictures a second as at 120: %s" % [went])

	# A torpedo hits only when it is ready and aimed ahead of the carrier. A carrier that is missed comes again.
	for aimed: bool in [false, true]:
		s.start_over()
		s.next_wave = s.mission.waves.size()
		s._appear({"type": "carrier", "x": 180}, 0)
		s.flat_top.z = 500.0
		s.flat_top.x = 0.0
		s.flat_top.cool = 99.0
		s.press(true)
		s.press(false)
		_expect(s.fish.is_empty(), "no torpedo without a steady run")
		s.press(true)
		for i in 160:
			s.step(TICK)
		_expect(s.at.y < 6.0 and s.p.steady >= 1.0, "holding the button flies a low, steady run")
		s.at.x = s.flat_top.x + (s.flat_top.way * 26.0 if aimed else 90.0)
		s.press(false)
		_expect(s.fish.size() == 1, "letting go drops the torpedo")
		s.stick = Vector2(0, -1)
		for i in 60 * 10:
			s.p.safe = 1.0
			s.step(TICK)
		s.stick = Vector2.ZERO
		_expect(s.runs == (1 if aimed else 0) and s.wasted == (0 if aimed else 1), "a torpedo %s" % ("aimed ahead turns her away" if aimed else "that goes wide does nothing"))
		_expect((s.flat_top == null) == aimed, "a carrier that is missed comes again")

	# Ships hurt a low plane and not a high one
	for high: bool in [false, true]:
		s.start_over()
		s.next_wave = s.mission.waves.size()
		var ship := s._new("destroyer", 0.0, 0.0, 30.0)
		ship.cool = 99.0
		s.at = Vector2(0, 14.0 if high else 4.0)
		s.p.hp = 3
		for i in 60:
			s.p.safe = 0.0
			s.step(TICK)
		_expect(s.p.hp == (3 if high else 2), "flying %s a ship" % ("over" if high else "into"))

	# A second chance clears the danger, and every checkpoint leads to the end
	s.p.hp = 0
	s.fly_on()
	_expect(s.p.hp == 3 and s.bolts.is_empty(), "a second chance repairs the plane")
	for cp in s.mission.checkpoints.size():
		var ended := [false]
		var done := func() -> void: ended[0] = true
		s.won.connect(done)
		s.reset(cp)
		var ticks := 0
		while not ended[0] and ticks < 60 * 300:
			s.p.safe = 9.0
			_pilot(s, ticks)
			s.step(TICK)
			ticks += 1
		s.won.disconnect(done)
		_expect(ended[0], "checkpoint %d leads to the end" % cp)
	s.start_over()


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


## A site can only be hit while its radar is on, a plane only once it is locked on, and both kinds of
## missile fired at you can be dodged.
func _check_missiles(sim: Sim) -> void:
	sim.reset()
	sim._place(180.0, 600.0)
	sim.press(true)
	sim.press(false)
	_expect(sim.seekers.is_empty(), "no missile without a target")
	if sim.mission.missiles == "shrike":
		sim._make({"type": "samsite", "x": 180.0}, 0)
		var f := sim.foes[0]
		f.y = 600.0 - Sim.BAIT_RANGE - 20.0
		for i in 120:
			sim._bait(f, TICK)
		_expect(f.left == 0.0, "a site stays dark outside its ring")
		f.y = 480.0
		for i in 120:
			sim._bait(f, TICK)
		_expect(f.left > 0.0 and not sim.seekers.is_empty(), "inside the ring its radar comes on and it fires")
		sim.seekers.clear()
	else:
		sim._make({"type": "scout", "x": 180.0, "strength": 8}, 0)
		sim.foes[0].y = 300.0
		for i in 60:
			sim._lock_on(TICK)
		_expect(sim.p.lock >= 1.0, "a missile locks on to a plane ahead")
	sim.press(true)
	sim.press(false)
	for i in 120:
		sim._step_seekers(TICK)
	_expect(sim.foes[0].gone, "one missile destroys it")
	for dodge: bool in [false, true]:
		sim.reset()
		sim._place(180.0, 600.0)
		var from := Sim.Foe.new()
		from.x = 180.0
		from.y = 250.0
		sim.p.safe = 0.0
		sim._launch_at_you(from)
		for i in 300:
			if dodge and sim.seekers.size() > 0 and sim.seekers[0].y > 520.0:
				sim._place(minf(330.0, sim.p.x + 4.0), 600.0)
			sim._step_seekers(TICK)
		_expect((sim.p.hp < Sim.HEALTH) != dodge, "a guided missile %s" % ("can be dodged" if dodge else "hits a plane that flies straight on"))
	sim.start_over()


## An open map: faster nose first, no way off the map, and crews that load only while they are guarded.
func _check_open(s: OpenSim) -> void:
	if s is SpaceSim:
		if s.mission.rules in ["training", "contact"]:   # the others have something in the way
			_check_drift(s)
		match s.mission.rules:
			"training": _check_training(s)
			"contact": _check_contact(s)
			"moon": _check_moon(s)
			"team": _check_team(s)
		return
	var far := {}
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		s.start_over()
		s.roam_wait = 999.0
		s.stick = Vector2.UP
		s.move = way
		var from := Vector2(s.p.x, s.p.y)
		for i in 60:
			s.step(TICK)
		far[way] = from.distance_to(Vector2(s.p.x, s.p.y))
	_expect(far[Vector2.UP] > far[Vector2.RIGHT] and far[Vector2.RIGHT] > far[Vector2.DOWN] and far[Vector2.DOWN] > 40.0, "it flies %d ahead, %d sideways and %d backward in a second" % far.values())
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
		s.start_over()
		s.move = way
		for i in 60 * 14:
			s.p.safe = 9.0
			s.step(TICK)
		_expect(Rect2(Vector2.ZERO, s.mission.open).has_point(Vector2(s.p.x, s.p.y)), "the plane can't leave the map")
		var on := Vector2(s.p.x, s.p.y) - s.cam
		_expect(on.x > 20.0 and on.x < Sim.W - 20.0 and on.y > 60.0 and on.y < s.height - 60.0, "and it stays on the screen in the corner")
	s.start_over()
	s.stick = Vector2.ZERO
	s.move = Vector2.RIGHT
	for i in 60:
		s.step(TICK)
	_expect(absf(angle_difference(s.p.aim, PI / 2.0)) < 0.1, "with one thumb, the nose follows the flight")
	match s.mission.rules:
		"siege":
			_check_siege(s)
			return
		"bases":
			_check_bases(s)
			return
		"giant":
			_check_giant(s)
			return
	s.start_over()
	s.move = Vector2.ZERO
	var k := s.crews[1]
	s._place(k.x + OpenSim.HOVER + 30.0, k.y)
	s._step_crews(1.0)
	_expect(k.film == 0.0, "a crew doesn't load while you are away")
	s._place(k.x + 60.0, k.y)
	for i in ceili(OpenSim.LOAD_TIME) + 1:
		s._step_crews(1.0)
	_expect(k.fed and s.supplied == 1, "it loads while you hover, and any crew can be first")
	s.retry()
	_expect(s.crews[1].fed and not s.crews[0].fed and s.supplied == 1 and Vector2(s.p.x, s.p.y).distance_to(Vector2(k.x, k.y)) < 90.0, "a retry keeps the crews that are out")
	for i in OpenSim.CREW_HP:
		s._hit_crew(s.crews[0])
	_expect(s.failed != "", "losing a crew fails the mission")
	s.start_over()


## Towers stop shots and planes, a charge into one destroys the machine, and a retry keeps what you have won.
func _check_siege(s: Variant) -> void:
	s.start_over()
	for t: Rect2 in s.towers:
		for o: Rect2 in s.towers:
			_expect_quiet(t == o or not t.grow(24.0).intersects(o.grow(24.0)), "there is room to fly between the towers")
		for f: Sim.Foe in s.foes:
			_expect_quiet(not t.grow(50.0).has_point(Vector2(f.x, f.y)), "no tower stands on a stronghold")
	var t: Rect2 = s.towers[0]
	s._place(t.get_center().x, t.end.y + 60.0)
	s.move = Vector2.UP
	s.stick = Vector2.UP
	for i in 90:
		s.p.safe = 9.0
		s.step(TICK)
	_expect(s.p.y >= t.end.y + 19.0, "a tower stops the plane")
	var shot := Sim.Shot.new()
	shot.x = t.get_center().x
	shot.y = t.end.y + 4.0
	shot.vy = -300.0
	s.fire.append(shot)
	for i in 6:
		s._step_open_shots(TICK)
	_expect(shot.gone, "and it stops bullets")
	var ram: Sim.Foe = s._machine("lancer", Vector2(t.get_center().x, t.end.y + 40.0), 0)
	ram.volleys = 2
	ram.wait = 0.8
	ram.look = 0.0
	for i in 20:
		if not ram.gone:
			s._think(ram, TICK)
	_expect(ram.gone and s.crashed == 1, "a machine that charges into one is destroyed")
	var fort: Sim.Foe = s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "fort")[2]
	s._harm(fort, 999)
	s.retry()
	_expect(s.supplied == 1 and s.foes.size() == 3, "a retry keeps the strongholds that are gone")
	s.start_over()
	_expect(s.supplied == 0 and s.foes.size() == 4, "and starting over brings them back")


## The shield, the strike in both directions, and losing the base
func _check_bases(s: Variant) -> void:
	s.start_over()
	var c: Sim.Foe = s.core()
	s._harm(c, 20)
	_expect(c.hp == c.max_hp, "the core can't be hurt while its guns stand")
	s.use_button()
	_expect(s.passes == 0, "there is no strike before the satellite arrives")
	s.orbit = 0.0
	s._place(s.home().x, s.home().y - 120.0)
	var before: float = s.theirs()
	s.use_button()
	_expect(s.theirs() < before and s.orbit > 20.0, "from home, the strike hits their base")
	s.orbit = 0.0
	var wasp: Sim.Foe = s._machine("wasp", s.home() + Vector2(100, 0), 0)
	s._place(c.x, c.y + 200.0)
	s.use_button()
	_expect(wasp.gone, "from their base, it clears machines around yours")
	s.start_over()
	s._harm(s.foes[0], 999)
	s.station = 5
	s._save()
	s.retry()
	_expect(s.supplied == 1 and s.station == s.STATION_HP / 2, "a retry keeps the gun that is gone, and your base gets half its health")
	for i in s.STATION_HP:
		var b := Sim.Shot.new()
		b.x = s.home().x
		b.y = s.home().y
		s._reach(b)
	_expect(s.failed != "", "losing your base fails the mission")
	s.start_over()


## The hull stops bullets and the plane, and a pilot who stands still is caught by the beam.
func _check_giant(s: Variant) -> void:
	s.start_over()
	_expect(s._in_tower(s.at) and not s._in_tower(s.at + Vector2(170, 0)), "the hull stops bullets")
	s.move = (s.at - Vector2(s.p.x, s.p.y)).normalized()
	for i in 240:
		s.p.safe = 9.0
		s.step(TICK)
	_expect(Vector2(s.p.x, s.p.y).distance_to(s.at) > s.HULL, "and the plane")
	for i in 2:
		s._harm(s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "engine" and not f.gone)[0], 999)
	s.beam_wait = 0.0
	s.move = Vector2.ZERO
	for i in 60 * 5:
		s.p.safe = 9.0
		s._goals(TICK)
	_expect(s.touched == 1, "the beam reaches a plane that stays put, once")
	s._save()
	s.retry()
	_expect(s.supplied == 2 and s.foes.size() == 4, "a retry keeps the engines that are out")
	_expect(s._beam_speed() * 260.0 < OpenSim.SIDEWAYS, "you can slide sideways faster than the beam turns")
	s.start_over()


## In space the ship keeps going when the thumb lifts, and pushing back stops it.
func _check_drift(s: SpaceSim) -> void:
	s.start_over()
	s.stick = Vector2.UP
	s.move = Vector2.UP
	for i in 60:
		s.p.safe = 9.0
		s.step(TICK)
	var going := s.speed.length()
	s.move = Vector2.ZERO
	for i in 120:
		s.p.safe = 9.0
		s.step(TICK)
	_expect(going > 120.0 and s.speed.length() > going * 0.6, "it keeps drifting: %d, and %d two seconds later" % [going, s.speed.length()])
	s.move = Vector2.DOWN
	var ticks := 0
	while s.speed.y < 0.0 and ticks < 300:
		s.p.safe = 9.0
		s.step(TICK)
		ticks += 1
	_expect(ticks < 90, "and pushing back stops it (%.1f seconds)" % (ticks / 60.0))
	s.start_over()
	s.speed = Vector2(900, 900)
	for i in 300:
		s.p.safe = 9.0
		s.step(TICK)
	_expect(Rect2(Vector2.ZERO, s.mission.open).has_point(Vector2(s.p.x, s.p.y)), "it can't drift off the map")
	s.start_over()


## Each ship's own ability, the rings in order, and the choice at the end
func _check_training(s: Variant) -> void:
	s.start_over()
	s.rocks.clear()
	s.stick = Vector2.UP
	s.step(TICK)
	s.use_button()
	_expect(s.speed.length() > 250.0 and not s.button().ready, "the fast ship's boost works, and then recharges")
	s.start_over()
	var gates: Array = s.course().gates
	s._place(gates[1].x, gates[1].y)
	s._goals(TICK)
	_expect(s.gate_at == 0, "rings only count in order")
	s._place(gates[0].x, gates[0].y)
	s._goals(TICK)
	_expect(s.gate_at == 1, "and the next one counts when you fly through it")
	s.supplied = 1
	s._begin()
	s.p.safe = 0.0
	s.rocks.clear()
	s._add_rock(Vector2(s.p.x, s.p.y), 24.0)
	s.use_button()
	s._step_rocks(TICK)
	_expect(s.p.hp == Sim.HEALTH and s.rocks.is_empty(), "the shield smashes a rock and saves the ship")
	s.shield = 0.0
	s._add_rock(Vector2(s.p.x, s.p.y), 24.0)
	s._step_rocks(TICK)
	_expect(s.p.hp == Sim.HEALTH - 1, "without the shield, a rock costs one hit")
	s.supplied = 2
	s._begin()
	s.gate_at = s.course().gates.size()
	s._goals(TICK)
	var there: Sim.Foe = s.foes[0]
	s._place(there.x, there.y + 200.0)
	s.use_button()
	for i in 240:
		s._step_mates(TICK)
	_expect(there.gone or s.foes[0].hp < s.foes[0].max_hp, "the drones attack the closest target")
	s._save()
	s.retry()
	_expect(s.supplied == 2 and s.ship == "shepherd", "a retry starts from the ship you were testing")
	s.supplied = 3
	s._begin()
	s.speed = Vector2.ZERO
	s._place(s.parked(1).x, s.parked(1).y)
	for i in 120:
		s._goals(TICK)
	_expect(s.picked == "shield" and s.won_for > 0.0, "stopping at a ship picks it")
	s.start_over()


## A scout's shield stops shots from the front only, and the station and its crews can be lost.
func _check_contact(s: Variant) -> void:
	s.start_over()
	var f: Sim.Foe = s._machine("shade", Vector2(400, 400), 0)
	f.ang = 0.0
	for from: Array in [[Vector2(0, -40), 520.0, true], [Vector2(0, 40), -520.0, false]]:
		var b := Sim.Shot.new()
		b.x = f.x + from[0].x
		b.y = f.y + from[0].y
		b.vy = from[1]
		_expect(s._deflects(f, b) == from[2], "a shot from %s" % ("the front bounces off" if from[2] else "behind gets through"))
	for i in s.POD_HP:
		var b := Sim.Shot.new()
		b.x = s.pods[0].x
		b.y = s.pods[0].y
		s._reach(b)
	_expect(s.pods_left() == 3 and s.failed == "", "a repair crew can be lost")
	s._save()
	s.retry()
	_expect(s.pods_left() == 3, "and a retry doesn't bring it back")
	for i in s.STATION_HP:
		var b := Sim.Shot.new()
		b.x = s.mission.home.x
		b.y = s.mission.home.y
		s._reach(b)
	_expect(s.failed != "", "losing the station fails the mission")
	s.start_over()


## The Moon pulls, speeds you up and can be hit, and the supply ships find their way around it.
func _check_moon(s: Variant) -> void:
	s.start_over()
	s.foes.clear()
	s._place(s.moon().x, s.moon().y + 420.0)
	s.speed = Vector2.ZERO
	s.move = Vector2.ZERO
	for i in 60:
		s._steer(TICK)
	_expect(s.p.y < s.moon().y + 410.0, "the Moon pulls you in (%d in a second)" % (s.moon().y + 420.0 - s.p.y))
	s.p.safe = 0.0
	s.speed = Vector2(0, -420)
	for i in 90:
		s._steer(TICK)
	_expect(s.p.hp == Sim.HEALTH - (0 if s.level.repair else 1) and Vector2(s.p.x, s.p.y).distance_to(s.moon()) > s.MOON, "hitting it at speed %s" % ("only bounces you on Easy" if s.level.repair else "costs one hit"))
	var clear := true
	for i in 3:
		for q in 100:
			clear = clear and s.route(i, q / 100.0).distance_to(s.moon()) >= s.MOON
	_expect(clear, "the supply ships' route stays off the Moon")
	s._convoy()
	for n in 2:
		var h: Variant = s.haulers[n]
		h.way = 0.3
		s._move_haulers(0.0)
		for i in s.HAULER_HP:
			var b := Sim.Shot.new()
			b.x = h.x
			b.y = h.y
			s._reach(b)
		_expect((s.failed != "") == (n == 1), "losing %d supply ship%s %s the mission" % [n + 1, "s" if n else "", "fails" if n else "doesn't fail"])
	s.start_over()


## Both parts, and retries in each
func _check_team(s: Variant) -> void:
	s.start_over()
	for i in 2:
		s._harm(s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "node" and not f.gone)[0], 9999)
	s.retry()
	_expect(s.supplied == 2 and not s.air and s.ship == "meridian", "a retry in space keeps the guns that are gone")
	for i in 2:
		s._harm(s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "node" and not f.gone)[0], 9999)
	s._harm(s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "mind")[0], 9999)
	for i in 60 * 4:
		s.step(TICK)
	_expect(s.air and s.ship == "falcata" and s.button().is_empty() and s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "lander").size() == 3, "then it goes down to the ground, with three squads to free")
	s._harm(s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "lander")[1], 9999)
	s.retry()
	_expect(s.air and s.foes.size() == 2 and s.freed_squads.size() == 1, "a retry on the ground stays there and keeps the squad that is free")
	for i in 2:
		s._harm(s.foes.filter(func(f: Sim.Foe) -> bool: return f.type == "lander" and not f.gone)[0], 9999)
	_expect(s.foes.any(func(f: Sim.Foe) -> bool: return f.type == "lander" and f.i == 3 and not f.gone), "the last call for help comes after the other squads are free")
	s.start_over()


func _expect_quiet(ok: bool, what: String) -> void:
	if not ok:
		_expect(false, what)


## No bomb falls until the team confirms the square, and a correction cancels it.
func _check_calls(sim: Sim) -> void:
	sim.reset()
	sim._make({"type": "post", "x": 135.0, "call": true, "fix": true, "secs": 12.0}, 0)
	sim._make({"type": "post", "x": 315.0}, 0)
	var a: Sim.Foe = sim.foes[0]
	var b: Sim.Foe = sim.foes[1]
	a.y += 270.0
	b.y += 270.0
	_expect(sim.square(135.0, a.y).begins_with("B") and sim.square(315.0, b.y) == "D" + sim.square(135.0, a.y).substr(1), "posts in one row share its number")
	var press := func(f: Sim.Foe) -> void:
		sim._place(f.x, f.y + Sim.BOMB_AHEAD)
		sim.press(true)
		sim.press(false)
	press.call(b)
	press.call(b)
	_expect(sim.wasted == 2 and sim.bombs.is_empty(), "the wrong square is never confirmed or bombed")
	press.call(a)
	_expect(a.known >= 1.0 and sim.bombs.is_empty(), "the first press only confirms")
	for i in int(Sim.FIX_TIME * 60) + 5:
		sim._step_call(TICK)
	_expect(sim.called() == b and b.known == 0.0, "a correction names the other post and cancels the clearance")
	press.call(b)
	_expect(sim.bombs.is_empty(), "the corrected square must be confirmed too")
	press.call(b)
	_expect(sim.bombs.size() == 1, "then a bomb can be released")
	sim.reset()
	for i in Sim.LOST_LIMIT:
		sim._make({"type": "post", "x": 135.0, "call": true, "secs": 0.5}, 0)
		sim.foes[-1].y = 200.0
		for n in 60:
			sim._step_call(TICK)
	_expect(sim.failed != "", "%d calls that go unanswered fail the mission" % Sim.LOST_LIMIT)
	sim.start_over()


func _check_marks(sim: Sim) -> void:
	sim.reset()
	sim._make({"type": "technical", "x": 180.0, "secs": 9.0}, 0)
	sim.foes[0].y = 200.0
	sim._place(330.0, 200.0 + Sim.BOMB_AHEAD)
	for i in 90:
		sim._step_marks(TICK)
	_expect(sim.seekers.is_empty(), "a threat outside the circle isn't marked")
	sim._place(180.0, 200.0 + Sim.BOMB_AHEAD)
	for i in 90:
		sim._step_marks(TICK)
	_expect(sim.seekers.size() == 1, "a marked threat draws one missile from a strike plane")
	for i in 120:
		sim._step_seekers(TICK)
	_expect(sim.foes[0].gone, "and that missile destroys it")
	sim.start_over()


func _check_drones(sim: Sim) -> void:
	sim.reset()
	sim._place(180.0, 500.0)
	sim._make({"type": "radar", "x": 180.0, "start": PI / 2.0, "turn": 0.0}, 0)
	var f: Sim.Foe = sim.foes[0]
	f.y = 360.0
	_expect(sim.lit(f, sim.p.x, sim.p.y), "a radar can see the plane in its beam")
	sim.press(true)
	sim.press(false)
	sim.press(true)
	sim.press(false)
	_expect(sim.fleet.filter(func(d: Sim.Drone) -> bool: return d.mark != null).size() == 1, "only one drone goes to each target")
	for i in 240:
		sim._step_drones(TICK)
		sim._step_seekers(TICK)
	_expect(f.gone and sim.fleet.all(func(d: Sim.Drone) -> bool: return d.mark == null), "the drone destroys it and comes back")
	sim.start_over()


## Radar sees a stealth plane beside its beam only while the bomb doors are open.
func _check_doors(sim: Sim) -> void:
	sim.reset()
	sim._place(180.0, 500.0)
	sim._make({"type": "radar", "x": 180.0}, 0)
	sim.foes[0].y = 420.0
	sim.foes[0].look = -PI / 2.0
	_expect(not sim.lit(sim.foes[0], sim.p.x, sim.p.y), "closed doors keep the plane hidden")
	sim.press(true)
	sim.press(false)
	_expect(sim.lit(sim.foes[0], sim.p.x, sim.p.y), "dropping a bomb gives it away")
	sim.start_over()


func _check_friends(sim: Sim) -> void:
	sim.reset()
	for i in Sim.FRIENDS_LOST:
		_expect(sim.failed == "", "the mission goes on after %d friends are hit" % i)
		sim._make({"type": "scout", "x": 180.0, "friend": true}, 0)
		var f: Sim.Foe = sim.foes[-1]
		f.y = 200.0
		sim._attack(f)
		sim._kill(f)
	_expect(sim.fire.is_empty(), "friends never shoot")
	_expect(sim.failed != "", "shooting down %d friends fails the mission" % Sim.FRIENDS_LOST)
	sim.start_over()


func _check_scuds(sim: Sim) -> void:
	sim.reset()
	for i in Sim.LOST_LIMIT:
		sim._make({"type": "scud", "x": 180.0, "secs": 1.0}, 0)
		var f: Sim.Foe = sim.foes[-1]
		f.y = 100.0
		for n in 90:
			if not f.gone:
				sim._ready_scud(f, TICK)
	_expect(sim.failed != "", "%d launches fail the mission" % Sim.LOST_LIMIT)
	sim.start_over()


func _check_homes(sim: Sim) -> void:
	for off: float in [30.0, 80.0]:
		sim.reset()
		sim._make({"type": "homes", "x": 180.0}, 0)
		sim.extras[0].y = 300.0
		sim._place(180.0 + off, 300.0 + Sim.BOMB_AHEAD)
		sim.press(true)
		sim.press(false)
		for i in 45:
			sim._step_bombs(TICK)
		_expect(sim.friendly == (1 if off < Sim.HOME_REACH else 0), "a bomb %d from the homes damages them %d times" % [off, sim.friendly])
	sim.start_over()


func _check_tanker(sim: Sim) -> void:
	sim.reset()
	sim.p.fuel = 0.3
	sim._make({"type": "tanker"}, 0)
	for i in 60 * 12:
		if sim.tanker:
			sim._place(sim.tanker.x, sim.tanker.y + Sim.TANKER_BACK)
		sim._step_extras(TICK)
	_expect(sim.p.fuel == 1.0 and sim.tanker == null, "holding behind the tanker fills the tank")
	for cp in sim.mission.checkpoints.size():
		sim.reset(cp, {"fuel": 0.01} if cp else {})
		_expect(sim.p.fuel > sim.fuel_need(), "checkpoint %d leaves enough fuel" % cp)
	sim.start_over()


func _check_hoist(sim: Sim) -> void:
	sim.reset()
	sim._make({"type": "pocket", "x": 140.0}, 0)
	sim.next_wave = sim.mission.waves.size()
	var stopped := false
	for i in 60 * 30:
		sim.p.safe = 10.0
		sim.step(TICK)
		stopped = stopped or sim.hover == 1.0 and sim.ground_speed == 0.0
	_expect(stopped and sim.supplied == 1 and sim.hover == 0.0, "the helicopter stops, lifts the crew out and flies on")
	sim._hit_bomber(sim.bombers[0], 99)
	_expect(sim.failed != "", "losing the helicopter loses the mission")
	sim.start_over()


func _check_helicopters(sim: Sim) -> void:
	for follow: bool in [true, false]:
		sim.reset()
		sim._make({"type": "pocket", "x": 90.0}, 0)
		var k := sim.pockets[0]
		k.y = sim.height * 0.5
		sim._place(90.0, k.y + 20.0)
		k.fed = true
		sim._send_helos()
		for i in 600:
			sim._place(90.0 if follow else 330.0, minf(k.y - 98.0, sim.height - 60.0))
			k.y += 58.0 * TICK
			sim._step_helos(TICK)
		_expect(sim.landings == (1 if follow else 0), "helicopters %s" % ("land where you lead them" if follow else "don't land if you fly off"))
	sim.start_over()


func _check_chaff(sim: Sim) -> void:
	for laid: bool in [true, false]:
		sim.reset()
		var e := Sim.Extra.new()
		e.kind = "danger"
		e.y = sim.bombers[0].y
		e.size = 150.0
		sim.extras.append(e)
		sim._step_bombers(TICK)
		if laid:
			for b in sim.bombers:
				var c := Sim.Extra.new()
				c.kind = "chaff"
				c.x = sim.corridor(b.y)
				c.y = b.y
				sim.extras.append(c)
		for i in 600:
			sim._step_danger(TICK)
			sim._step_shells(TICK)
			sim.shells = sim.shells.filter(func(s: Sim.Shell) -> bool: return not s.gone)
		var hurt := sim.bombers.any(func(b: Sim.Bomber) -> bool: return b.hp < Sim.BOMBER_HP)
		_expect(hurt != laid, "bombers %s" % ("are safe inside the chaff" if laid else "are hit without it"))
	sim.start_over()
	sim.press(true)
	for i in 360:
		sim._lay_chaff(TICK)
	_expect(sim.p.chaff == 0.0, "a load of chaff runs out")
	sim.press(false)
	for i in 450:
		sim._lay_chaff(TICK)
	_expect(sim.p.chaff == 1.0, "and refills")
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

		for file in DirAccess.get_files_at("res://missions"):
			if not file.ends_with(".gd"):
				continue
			var s := Sim.new(load("res://missions/" + file).new())
			s.level = level
			var usual := 0
			var added := 0
			for i in s.mission.waves.size():
				if Sim.MORE.any(func(types: Array) -> bool: return s.mission.waves[i].type in types) and not s.mission.waves[i].get("friend", false):
					usual += s.mission.waves[i].get("n", 1)
					added += s.extra[i]
			_expect(absf(added - usual * level.more) <= 2.0, "%s: %d enemies and %d more" % [file, usual, added])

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
	if sim is DeepSim:
		DeepPilot.fly(sim, ticks)
		return
	if sim is OpenSim:
		TestPilot.roam(sim)
		return
	var to := TestPilot.plan(sim, ticks)
	sim.steer = Vector2.ZERO
	var go := (to - Vector2(sim.p.x, sim.p.y)).limit_length(5.0)
	sim._place(sim.p.x + go.x, sim.p.y + go.y)


func _check_markings() -> void:
	print("markings")
	for folder in DirAccess.get_directories_at("res://art/markings"):
		for plane: String in ["player", "wingman", "dh4", "bomber", "p40", "p400", "b26", "b17", "p51", "p47", "p38", "bf109", "fw190", "me110", "zero", "val", "kate", "c54", "c119", "t6", "yak", "f86", "mig15", "f84", "u2", "rf101", "f104", "sr71", "f105", "f4", "mig21", "c130", "b52", "ac130", "f15", "f15e", "tornado", "mig29", "a10", "f16", "f22", "f35", "cv22", "kc135", "scout", "twoseater", "ace", "balloon"]:
			var mark := "res://art/markings/%s/%s.png" % [folder, plane]
			var fits: bool = ResourceLoader.exists(mark) and load(mark).get_size() == load("res://art/sprites/%s.png" % plane).get_size()
			_expect(fits, "%s markings fit the %s" % [folder, plane])


func _expect(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		_failed += 1
