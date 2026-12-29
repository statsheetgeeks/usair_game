extends SceneTree
## Checks that messages stay clear of the score in every mission, with and without a camera cutout.
## Run with: godot --headless --path . --script res://tests/check_layout.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var failed := 0
	for cutout: float in [0.0, 30.0, 60.0]:
		game.test_cutout = cutout
		for i in game.missions.size():
			game._on_chosen(i)
			game._on_fly()
			game._fit()
			game.screens.hint("A long message that needs two lines of text to say what it has to say here.")
			for n in 3:
				await process_frame
			var score: float = game.screens._hud.get_global_rect().end.y
			var hint: Rect2 = game.screens._hint.get_global_rect()
			for part: Array in [["the box under the score", game.view.bar_y], ["the hint", hint.position.y]]:
				if part[1] < score:
					failed += 1
					print("FAIL  %s: %s starts at %d, but the score ends at %d (cutout %d)" % [game.missions[i].name, part[0], part[1], score, cutout])
	print("All checks passed" if failed == 0 else "%d checks failed" % failed)
	quit(mini(failed, 1))
