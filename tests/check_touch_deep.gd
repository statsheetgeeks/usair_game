extends SceneTree
## Checks the 3D mission with simulated fingers: one steers while another presses the missile button.
## Run with: godot --headless --path . --script res://tests/check_touch_deep.gd

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	root.push_input(e, true)


func _slide(finger: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = at
	e.relative = by
	root.push_input(e, true)


func _is(what: String, ok: bool) -> void:
	if not ok:
		_failed += 1
		print("FAIL  ", what)


func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._on_chosen(game.story())
	game._on_fly()
	game.set_physics_process(false)
	await process_frame
	var s: DeepSim = game.sim
	s.at = Vector2(0, 20)
	s.to = s.at
	_touch(0, Vector2(150, 400), true)
	_slide(0, Vector2(200, 340), Vector2(50, -60))
	for i in 40:
		s.step(1.0 / 60.0)
	_is("a slide up and right climbs to the right", s.at.x > 2.5 and s.at.y > 23.0)
	var t := s._new("relay", s.at.x, s.at.y, 90.0)
	t.locked = true
	_touch(1, game.screens.action_area().get_center(), true)
	_is("the button fires while the other finger steers", s.missiles.size() == 1)
	var before := s.to.x
	_slide(0, Vector2(160, 340), Vector2(-40, 0))
	_is("steering goes on while the button is held", s.to.x < before)
	_touch(1, Vector2(300, 560), false)
	_touch(0, Vector2(160, 340), false)
	game._on_chosen(0)
	game._on_fly()
	_is("other missions draw no 3D", root.disable_3d and not game.deep.visible and game.view.visible)
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))
