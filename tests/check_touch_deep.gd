extends SceneTree
## Checks the 3D mission with simulated fingers: one steers while another holds the torpedo button.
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
	game.set_process(false)
	await process_frame
	var s: DeepSim = game.sim
	s.next_wave = s.mission.waves.size()
	s.at = Vector2(-15, 10)
	_touch(0, Vector2(150, 400), true)
	_slide(0, Vector2(200, 360), Vector2(50, -40))
	var places := []
	for i in 4:   # the finger stays still, and the plane must keep going
		for k in 15:
			s.step(1.0 / 60.0)
		places.append(s.at.x)
	_is("a held thumb keeps the plane going: %s" % [places], places[1] - places[0] > 4.0 and places[2] - places[1] > 4.0 and places[3] - places[2] > 4.0)
	_is("a thumb up climbs", s.at.y > 15.0)
	_slide(0, Vector2(100, 385), Vector2(-100, 25))
	_is("turning the thumb back turns the plane at once", s.stick.x < -0.5)
	_touch(1, game.screens.action_area().get_center(), true)
	_is("the button works while the other finger steers", s.action and s.stick.x < -0.5)
	_touch(0, Vector2(150, 360), false)
	_is("lifting the thumb stops the steering and not the run", s.action and s.stick == Vector2.ZERO)
	for i in 60:
		s.step(1.0 / 60.0)
	_is("the plane stops when the thumb lifts", absf(s.vel.x) < 0.5)
	_touch(1, Vector2(300, 560), false)
	_is("the button lets go", not s.action)
	game._on_chosen(0)
	game._on_fly()
	_is("other missions draw no 3D", root.disable_3d and not game.deep.visible and game.view.visible)
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))
