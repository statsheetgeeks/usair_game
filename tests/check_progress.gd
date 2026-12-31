extends SceneTree
## Checks the order missions unlock in and where the Play and Next buttons lead. The saved game is put back at the end.
## Run with: godot --headless --path . --script res://tests/check_progress.gd

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _is(what: String, got: Variant, want: Variant) -> void:
	if got != want:
		_failed += 1
		print("FAIL  %s: got %s, not %s" % [what, got, want])


func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	var saved := FileAccess.get_file_as_bytes(game.SAVE) if FileAccess.file_exists(game.SAVE) else PackedByteArray()
	root.add_child(game)
	var last: int = game.story() - 1
	for i in game.missions.size():
		for l in 3:
			game.medals[i][l] = [false, false, false]
	game.open_all = false
	game.level = 0
	_is("missions open in a new game", range(last + 1).filter(func(i: int) -> bool: return game.open_levels(i) > 0), [0])

	# Fly the whole story with the Play button once and the Next button after that
	game.screens.play.emit()
	for l in 3:
		for i in last + 1:
			var here := "mission %d on %s" % [i + 1, Sim.LEVELS[l].name]
			_is("next up", game.next_up(), [i, l])
			_is(here + " is open", game.open_levels(i) > l, true)
			_is(here + " is showing", [game.current, Sim.LEVELS.find(game.sim.level), game.state], [i, l, game.State.BRIEF])
			game._on_fly()
			game.sim.hits = 3
			game._on_won()
			_is("difficulties open after " + here, game.open_levels(i), mini(l + 2, 3))
			game.screens.next.emit()
			if game.state == game.State.CLOSING:
				game.screens.next.emit()
	_is("the first objective left", game.next_up()[1], 0)

	# A mission that was finished out of order stays open, and so does the one after it
	for i in game.missions.size():
		for l in 3:
			game.medals[i][l] = [i == 20 and l == 0, false, false]
	_is("missions open after an old save", range(last + 1).filter(func(i: int) -> bool: return game.open_levels(i) > 0), [0, 20, 21])
	game.open_all = true
	_is("missions open for testing", range(last + 1).all(func(i: int) -> bool: return game.open_levels(i) == 3), true)

	# The trial is open from the start, on its own difficulties, and never changes what Play leads to
	game.open_all = false
	for i in game.missions.size():
		game.medals[i] = [[false, false, false], [false, false, false], [false, false, false]]
	_is("the trial is open in a new game", game.open_levels(last + 1), 1)
	game.screens.trial_opened.emit()
	game._on_fly()
	game._on_won()
	_is("the trial opens Medium", game.open_levels(last + 1), 2)
	_is("the story after the trial", game.next_up(), [0, 0])
	game.screens.next.emit()
	_is("Next after the trial", game.current, 0)

	if saved:
		FileAccess.open(game.SAVE, FileAccess.WRITE).store_buffer(saved)
	else:
		DirAccess.remove_absolute(game.SAVE)
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))
