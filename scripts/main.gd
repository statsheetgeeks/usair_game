extends Node
## Runs the game: switches between screens, passes touches to the plane and saves settings.

const SAVE := "user://us_air.cfg"
const FIRST_MISSION := "res://missions/01_st_mihiel.gd"
const TICK := 1.0 / 60.0

enum State { TITLE, PLAY, PAUSED, LOST, WON }

var state := State.TITLE
var sim: Sim
var best := 0
var sound_on := true
var _finger := -1

@onready var view: Node2D = $View
@onready var screens: CanvasLayer = $Screens
@onready var sound: Node = $Sound


func _ready() -> void:
	var mission: Mission = load(FIRST_MISSION).new()
	sim = Sim.new(mission)
	sim.calm = DisplayServer.accessibility_should_reduce_animation() == 1
	_load()
	sim.sound.connect(sound.play)
	sim.hinted.connect(_on_hint)
	sim.player_hurt.connect(func() -> void: Input.vibrate_handheld(40))
	sim.lost.connect(_on_lost)
	sim.won.connect(_on_won)
	view.sim = sim
	view.art = Art.new(mission.ground)
	screens.setup(sim, sound_on)
	screens.fly.connect(_on_fly)
	screens.again.connect(_on_again)
	screens.pause.connect(pause)
	screens.resume.connect(resume)
	screens.sound_toggled.connect(_on_sound_toggled)
	screens.tuned.connect(_save)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_show(State.TITLE)


func _physics_process(_dt: float) -> void:
	if state == State.PLAY:
		sim.steer = _keys()
		sim.step(TICK)
		screens.update_hud(sim)
	elif state == State.TITLE:
		# The plane idles over the fields behind the title
		var t := Time.get_ticks_msec() / 1500.0
		sim.p.safe = 0.0
		sim.p.y = sim.height * 0.37
		if not sim.calm:
			sim.p.x = 180.0 + sin(t) * 26.0
			sim.p.bank = cos(t) * 0.5
			sim.scroll = 300.0 + fmod(t * 1.5 * sim.mission.scroll, 5000.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and state == State.PLAY:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == _finger and state == State.PLAY:
			sim.drag(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_P, KEY_ESCAPE]:
		_toggle_pause()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if state == State.PLAY:
				pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:   # Android's back button or swipe
			if state == State.TITLE:
				get_tree().quit()
			else:
				_toggle_pause()


func pause() -> void:
	_show(State.PAUSED)


func resume() -> void:
	_show(State.PLAY)


func _toggle_pause() -> void:
	if state == State.PLAY:
		pause()
	elif state == State.PAUSED:
		resume()


func _show(s: State) -> void:
	state = s
	_finger = -1
	view.title = s == State.TITLE
	sound.loops(s in [State.PLAY, State.LOST, State.WON])
	screens.open(State.keys()[s].to_lower())


func _keys() -> Vector2:
	var held := func(a: Key, b: Key) -> float:
		return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	return Vector2(held.call(KEY_RIGHT, KEY_D) - held.call(KEY_LEFT, KEY_A), held.call(KEY_DOWN, KEY_S) - held.call(KEY_UP, KEY_W))


## Fit the play area to the phone, and keep the score clear of the camera cutout.
func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	view.position.x = (size.x - Sim.W) / 2.0
	sim.height = size.y
	sim.p.y = minf(size.y - 34.0, sim.p.y)
	var top := 0.0
	if OS.has_feature("mobile"):
		var window := DisplayServer.window_get_size()
		top = DisplayServer.get_display_safe_area().position.y * size.y / maxf(1.0, window.y)
	view.bar_y = 62.0 + top
	screens.fit(view.position.x, top)


func _on_fly() -> void:
	sim.start_over()
	_show(State.PLAY)


func _on_again() -> void:
	sim.retry()
	_show(State.PLAY)


func _on_hint(hint: Dictionary) -> void:
	var touch := DisplayServer.is_touchscreen_available()
	screens.hint(hint.text if touch else hint.get("keys", hint.text))


func _on_lost(blame: String) -> void:
	screens.fill_lost(sim, blame)
	_show(State.LOST)


func _on_won() -> void:
	var record := sim.score > best
	if record:
		best = sim.score
		_save()
	screens.fill_won(sim, best, record)
	_show(State.WON)


func _on_sound_toggled(on: bool) -> void:
	sound_on = on
	sound.set_on(on)
	_save()


func _load() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) == OK:
		best = f.get_value("score", "best", 0)
		sound_on = f.get_value("settings", "sound", true)
		for k: String in sim.tune:
			sim.tune[k] = f.get_value("tune", k, sim.tune[k])
	sound.set_on(sound_on)


func _save() -> void:
	var f := ConfigFile.new()
	f.set_value("score", "best", best)
	f.set_value("settings", "sound", sound_on)
	for k: String in sim.tune:
		f.set_value("tune", k, sim.tune[k])
	f.save(SAVE)
