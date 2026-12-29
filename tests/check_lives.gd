extends SceneTree
## Checks lives, the second chance and where ads play. The saved game is put back at the end.
## Run with: godot --headless --path . --script res://tests/check_lives.gd

var _failed := 0
var _now := 1000000.0


func _initialize() -> void:
	_run.call_deferred()


func _is(what: String, got: Variant, want: Variant) -> void:
	if got != want:
		_failed += 1
		print("FAIL  %s: got %s, not %s" % [what, got, want])


func _settle() -> void:
	for n in 4:
		await process_frame
		await physics_frame


## Fly the mission that is showing until the plane is shot down.
func _crash(game: Node) -> void:
	var sim: Sim = game.sim
	for n in 3000:
		if game.state != game.State.PLAY:
			return
		if sim.dead_for == 0.0:
			sim.p.safe = 0.0
			sim._hurt("nest")
		sim.step(1.0 / 60.0)


func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	var saved := FileAccess.get_file_as_bytes(game.SAVE) if FileAccess.file_exists(game.SAVE) else PackedByteArray()
	root.add_child(game)
	var lives: Lives = game.lives
	lives.clock = func() -> float: return _now
	game.open_all = true
	game.endless = false
	game.ads.test_ads = "watch"
	lives.count = 5
	lives.since = _now

	# Refilling
	lives.lose()
	lives.lose()
	_now += 14 * 60
	lives.refill()
	_is("lives after 14 minutes", [lives.count, lives.text()], [3, "3 of 5 lives. Next one in 1:00."])
	_now += 60
	lives.refill()
	_is("lives after 15 minutes", [lives.count, lives.wait()], [4, 900])
	_now += 86400
	lives.refill()
	_is("lives after a day", [lives.count, lives.text()], [5, "5 of 5 lives."])
	lives.lose()
	_now -= 86400
	_is("turning the clock back never makes the wait longer", [(func() -> int: lives.refill(); return lives.count).call(), lives.wait()], [4, 900])
	lives.count = 5

	for i in game.missions.size():
		var m: Mission = game.missions[i]
		var text := m.won_text.to_lower()
		for word: String in ["killed", "died", "men were lost"]:
			if word in text:
				_is(m.name + " tells of deaths, so it has no ads", m.solemn, true)
		if game.MISSIONS[i] in game.AD_AFTER:
			_is(m.name + " has an ad after it, so it tells of no deaths", m.solemn, false)
			_is(m.name + " ends its chapter", m.chapter != game.missions[i + 1].chapter, true)

	# Easy is free. Medium costs a life, and the second chance gives it back, once a flight.
	for i in game.missions.size():
		var m: Mission = game.missions[i]
		game._on_chosen(i)
		game._on_level_chosen(0)
		game._on_fly()
		_crash(game)
		_is(m.name + ": lives after a loss on Easy", [game.state, lives.count], [game.State.LOST, 5])
		game._on_chosen(i)
		game._on_level_chosen(1)
		game._on_fly()
		_crash(game)
		_is(m.name + ": lives after a loss on Medium", lives.count, 4)
		_is(m.name + ": second chance offered", game.screens._chance.visible, not m.solemn)
		if m.solemn:
			lives.count = 5
			continue
		var before := [game.sim.score, game.sim.time, game.sim.progress()]
		game.screens.second_chance.emit()
		await _settle()
		_is(m.name + ": flying on", [game.state, game.sim.p.hp, lives.count], [game.State.PLAY, Sim.HEALTH, 5])
		_is(m.name + ": nothing was lost", [game.sim.score >= before[0], game.sim.time >= before[1], game.sim.progress()[0] >= before[2][0]], [true, true, true])
		for n in 120:
			game.sim.step(1.0 / 60.0)
		_is(m.name + ": safe for a while", game.sim.p.hp, Sim.HEALTH)
		_crash(game)
		_is(m.name + ": one second chance a flight, and one life in all", [game.screens._chance.visible, lives.count], [false, 4])
		lives.count = 5

	# Out of lives
	game._on_chosen(0)
	game._on_level_chosen(1)
	lives.count = 1
	game._on_fly()
	_crash(game)
	_is("no lives left", [lives.count, game.screens._again.text], [0, "Watch an ad for a life"])
	game.ads.test_ads = "skip"
	game.screens.again.emit()
	await _settle()
	_is("closing the ad early gives nothing", [lives.count, game.state], [0, game.State.LOST])
	game.ads.test_ads = "none"
	game._show_lives()
	_is("no ad to offer", [game.screens._again.disabled, game.screens._again.text], [true, "No lives left"])
	game.ads.test_ads = "watch"
	game.screens.again.emit()
	await _settle()
	_is("the ad gives a life", [lives.count, game.state, game.screens._again.text], [1, game.State.LOST, "Fly again"])
	lives.count = 0
	game._on_chosen(0)
	game._on_level_chosen(0)
	await _settle()
	_is("Easy without lives", [game.may_fly(), game.screens._fly.disabled], [true, false])
	game._on_level_chosen(1)
	game.endless = true
	_is("endless lives", game.may_fly(), true)
	game.endless = false

	# Ads between chapters: the first time a mission is finished on each difficulty
	game.open_all = false
	lives.count = 5
	for i in game.missions.size():
		for l in 3:
			game.medals[i][l] = [l == 0, false, false]
	for file: String in game.MISSIONS:
		var i: int = game.MISSIONS.find(file)
		for go in 3:
			game._on_chosen(i)
			game._on_level_chosen(1 if go > 0 else 0)
			game.ads.shown.clear()
			game._on_fly()
			game._on_won()
			var due: bool = go == 1 and file in game.AD_AFTER
			_is("%s: told about an ad, visit %d" % [file, go], game.screens._ad_note.visible, due)
			game.screens.next.emit()
			if due:
				await _settle()
			_is("%s: ads, visit %d" % [file, go], game.ads.shown, ["break"] if due else [])
			_is(file + ": moved on", game.state in [game.State.BRIEF, game.State.CLOSING], true)

	if saved:
		FileAccess.open(game.SAVE, FileAccess.WRITE).store_buffer(saved)
	else:
		DirAccess.remove_absolute(game.SAVE)
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))
