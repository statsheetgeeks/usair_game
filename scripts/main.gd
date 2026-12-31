extends Node
## Runs the game: switches between screens, passes touches to the plane and saves settings.

const SAVE := "user://us_air.cfg"
const MISSIONS := [
	"res://missions/01_st_mihiel.gd",
	"res://missions/02_balloon_line.gd",
	"res://missions/03_lost_battalion.gd",
	"res://missions/04_meuse_argonne.gd",
	"res://missions/05_pearl_harbor.gd",
	"res://missions/06_midway.gd",
	"res://missions/07_guadalcanal.gd",
	"res://missions/08_black_thursday.gd",
	"res://missions/09_escort_to_berlin.gd",
	"res://missions/10_normandy.gd",
	"res://missions/11_leyte.gd",
	"res://missions/12_berlin_airlift.gd",
	"res://missions/13_pusan.gd",
	"res://missions/14_chosin.gd",
	"res://missions/15_mig_alley.gd",
	"res://missions/16_over_russia.gd",
	"res://missions/17_cuba.gd",
	"res://missions/18_blackbird.gd",
	"res://missions/19_wild_weasels.gd",
	"res://missions/20_rescue_cover.gd",
	"res://missions/21_landing_zones.gd",
	"res://missions/22_linebacker.gd",
	"res://missions/23_panama.gd",
	"res://missions/24_nighthawk.gd",
	"res://missions/25_eagle.gd",
	"res://missions/26_scud_hunt.gd",
	"res://missions/27_ground_war.gd",
	"res://missions/28_deliberate_force.gd",
	"res://missions/29_allied_force.gd",
	"res://missions/30_afghanistan.gd",
	"res://missions/31_syria.gd",
	"res://missions/32_quiet_way_home.gd",
	"res://missions/33_open_sky.gd",
	"res://missions/34_break_the_siege.gd",
	"res://missions/35_two_bases.gd",
	"res://missions/36_the_giant.gd",
	"res://missions/37_space_training.gd",
	"res://missions/38_first_contact.gd",
	"res://missions/39_dark_side.gd",
	"res://missions/40_one_team.gd",
	# Trials stand outside the story and stay at the end of this list
	"res://missions/41_midway_3d.gd",
]
const CLOSING_AFTER := "res://missions/11_leyte.gd"
const CHAPTERS := ["Chapter 1\nWorld War I, 1918", "Chapter 2\nWorld War II, 1941 to 1942", "Chapter 3\nWorld War II, 1943 to 1945",
	"Bonus\nBerlin, 1948 to 1949", "Chapter 4\nKorea, 1950 to 1953", "Chapter 5\nThe Cold War, 1960 to 1964",
	"Chapter 6\nVietnam, 1966 to 1972",
	"Chapter 7\nPanama, the Gulf and the Balkans, 1989 to 1999",
	"Chapter 8\n2001 to the present",
	"Chapter 9\nThe future: any direction",
	"Bonus\nSpace training",
	"Chapter 10\nThe Space Force and the invaders",
	"Trial\nFlying in 3D"]
## A full-screen ad plays after these missions, each the last of its chapter. The other chapters end on real
## deaths, or right after another ad, so they have none.
const AD_AFTER := [
	"res://missions/04_meuse_argonne.gd",
	"res://missions/07_guadalcanal.gd",
	"res://missions/15_mig_alley.gd",
	"res://missions/18_blackbird.gd",
	"res://missions/32_quiet_way_home.gd",
	"res://missions/36_the_giant.gd",
]
const THUMB := 46.0             ## how far a thumb slides for full speed on an open map
const TICK := 1.0 / 60.0

enum State { TITLE, MISSIONS, PROGRESS, BRIEF, PLAY, PAUSED, LOST, WON, CLOSING }

var state := State.TITLE
var sim: Sim
var missions: Array[Mission] = []
var current := 0
var tune := Sim.DEFAULTS.duplicate()
var level := 0                   ## the difficulty the player last picked, as a place in Sim.LEVELS
var best: Array = []             ## for each mission, the best score at each difficulty
var medals: Array = []           ## for each mission and difficulty: [finished, special goal, 1 hit or none]
var sound_on := true
var test_cutout := 0.0           ## tests set this to stand in for a phone's camera cutout
var ability := "boost"           ## the ship picked in the space training: boost, shield or drones
var open_all := false            ## every mission and difficulty can be flown, for testing
var lives := Lives.new()
var endless := false             ## lives never run out, for testing
var _chanced := false            ## the second chance of this flight has been used
var _ad_due := false             ## an ad plays before the next mission
var _busy := false               ## an ad is on the screen
var _space := false              ## the space bar is held
var _just_opened := -1           ## the difficulty the last win unlocked, or -1
var _pace := 1.0 / 60.0          ## the usual time between two pictures lately
var _owed := 0.0                 ## how far the game is behind or ahead of the clock
var _finger := -1                ## the finger flying the plane
var _action_finger := -1         ## the finger on the extra button
var _taps := {}                  ## where and when each finger touched down

@onready var view: Node2D = $View
@onready var deep: Node3D = $Deep
@onready var screens: CanvasLayer = $Screens
@onready var sound: Node = $Sound
@onready var ads: Node = $Ads


func _ready() -> void:
	for file: String in MISSIONS:
		missions.append(load(file).new())
		best.append(Sim.LEVELS.map(func(_l: Dictionary) -> int: return 0))
		medals.append(Sim.LEVELS.map(func(_l: Dictionary) -> Array: return [false, false, false]))
	_load()
	view.art = Art.new()
	screens.setup(missions, CHAPTERS, tune, sound_on)
	screens.chosen.connect(_on_chosen)
	screens.next.connect(_on_next)
	screens.closing.connect(func() -> void: _show(State.CLOSING))
	screens.menu.connect(func() -> void:
		_show(State.MISSIONS))
	screens.home.connect(func() -> void: _show(State.TITLE))
	screens.play.connect(_on_play)
	screens.missions_opened.connect(func() -> void:
		screens.show_chapter(missions[next_up()[0]].chapter)
		_show(State.MISSIONS))
	screens.trial_opened.connect(func() -> void: _on_chosen(story()))
	screens.progress_opened.connect(func() -> void: _show(State.PROGRESS))
	screens.testing_toggled.connect(func() -> void:
		open_all = not open_all
		_save()
		_refresh())
	screens.endless_toggled.connect(func() -> void:
		endless = not endless
		_save()
		_refresh())
	screens.second_chance.connect(_on_second_chance)
	screens.test_ad.connect(func(kind: String) -> void:
		if not _busy:
			_busy = true
			await ads.play(kind)
			_busy = false)
	screens.replay.connect(_on_replay)
	screens.level_chosen.connect(_on_level_chosen)
	screens.fly.connect(_on_fly)
	screens.again.connect(_on_again)
	screens.pause.connect(pause)
	screens.resume.connect(resume)
	screens.sound_toggled.connect(_on_sound_toggled)
	screens.tuned.connect(_save)
	get_viewport().size_changed.connect(_fit)
	_refresh()
	_choose(0)
	_show(State.TITLE)


## Load a mission so that it is ready to fly.
func _choose(i: int) -> void:
	current = i
	sim = OpenSim.pick(missions[i])
	sim.tune = tune
	if sim is SpaceSim:
		(sim as SpaceSim).carry = ability
	sim.calm = DisplayServer.accessibility_should_reduce_animation() == 1
	sim.sound.connect(sound.play)
	sim.hinted.connect(_on_hint)
	sim.player_hurt.connect(func() -> void: Input.vibrate_handheld(40))
	sim.lost.connect(_on_lost)
	sim.won.connect(_on_won)
	view.art.load_ground(missions[i].ground)
	view._loaded = missions[i].ground
	sound.jet(missions[i].jet)
	view.sim = null if missions[i].deep else sim
	deep.open(sim as DeepSim, screens)
	screens.brief(missions[i])
	_set_level(clampi(open_levels(i) - 1, 0, level))
	screens.show_chapter(missions[i].chapter)
	_fit()


## How many difficulties can be picked for a mission. Finishing it on one opens the next, and finishing it
## on Easy opens the next mission. A mission that was finished before missions had an order stays open.
func open_levels(i: int) -> int:
	if open_all and OS.is_debug_build():
		return Sim.LEVELS.size()
	if not missions[i].trial and i > 0 and not medals[i - 1][0][0] and not medals[i][0][0]:
		return 0
	var n := 1
	while n < Sim.LEVELS.size() and medals[i][n - 1][0]:
		n += 1
	return n


## How many missions the story has. The trials come after them.
func story() -> int:
	return missions.filter(func(m: Mission) -> bool: return not m.trial).size()


## What the Play button leads to, as [mission, difficulty]: the whole story on Easy, then on Medium, then
## on Hard. After that, the first one with an objective left.
func next_up() -> Array:
	for l in Sim.LEVELS.size():
		for i in story():
			if not medals[i][l][0]:
				return [i, l]
	for l in Sim.LEVELS.size():
		for i in story():
			if false in medals[i][l]:
				return [i, l]
	return [0, Sim.LEVELS.size() - 1]


func _refresh() -> void:
	screens.show_progress(missions, medals, range(missions.size()).map(open_levels), next_up(), open_all, endless)


## Fly the chosen mission at this difficulty.
func _set_level(l: int) -> void:
	sim.level = Sim.LEVELS[l]
	screens.fill_brief(sim, l, open_levels(current), medals[current][l])


func _on_level_chosen(l: int) -> void:
	level = l
	_set_level(l)
	_save()


## Whether the player can take off: Easy is always free, and the rest needs a life.
func may_fly() -> bool:
	return not Lives.used_on(sim.level) or lives.count > 0 or endless and OS.is_debug_build()


func _show_lives() -> void:
	lives.refill()
	var text := lives.text()
	if endless and OS.is_debug_build():
		text = "Testing: endless lives"
	elif state != State.TITLE and not Lives.used_on(sim.level):
		text = "Not used on " + sim.level.name
	screens.show_lives(lives.count, text, may_fly(), ads.ready_for("reward"))
	if state == State.PROGRESS and OS.is_debug_build():
		screens.show_ads(ads.note, ads.ready_for("break"), ads.ready_for("reward"))


## Missions with depth take one step for every picture on the screen, just before it is drawn. With steps at a
## fixed 60 a second, the plane and the camera fall out of step on phones that show 90 or 120 pictures.
func _process(dt: float) -> void:
	if state != State.PLAY or not sim is DeepSim:
		return
	# The times between pictures wobble, though a phone shows them at an even beat. So each step is close to
	# the usual time, and what that leaves over is made up a little at a time. After a long stop, such as a
	# phone call, the game goes on from where it was instead of jumping ahead.
	dt = clampf(dt, 0.002, 0.05)
	_pace = lerpf(_pace, dt, 0.1)
	_owed = clampf(_owed + dt - _pace, -0.03, 0.03)
	var left := _pace + _owed * 0.08
	_owed -= _owed * 0.08
	sim.steer = _keys()
	while left > 0.0001 and state == State.PLAY:
		var now := minf(left, 1.0 / 30.0)
		sim.step(now)
		left -= now
	screens.update_hud(sim)


func _physics_process(_dt: float) -> void:
	if state in [State.TITLE, State.PROGRESS, State.BRIEF, State.LOST]:
		_show_lives()
	if state == State.PLAY and not sim is DeepSim:
		sim.steer = _keys()
		if _space and (sim.mission.turrets or sim is OpenSim):
			_aim_nearest()
		elif sim is OpenSim and _action_finger == -1:
			sim.stick = Vector2.ZERO
		sim.step(TICK)
		screens.update_hud(sim)
		if sim.mission.grid:
			var goal := sim.called()
			screens.name_action("RELEASE" if goal and goal.known >= 1.0 else "CONFIRM")
	elif state == State.BRIEF and not sim is DeepSim:
		# The plane idles over the fields behind the page
		var t := Time.get_ticks_msec() / 1500.0
		sim.p.safe = 0.0
		sim.p.y = sim.height * 0.32
		if sim.wingman:
			sim.wingman.x = sim.p.x + 80.0
			sim.wingman.y = sim.p.y + 50.0
		if not sim.calm:
			sim.p.x = 180.0 + sin(t) * 26.0
			sim.p.bank = cos(t) * 0.5
			sim.scroll = 300.0 + fmod(t * 1.5 * sim.mission.scroll, 5000.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch(event.index, event.position)
		else:
			_release(event.index, event.position)
	elif event is InputEventScreenDrag:
		if state == State.PLAY and sim is OpenSim:
			_push_thumb(event.index, event.position)
		elif state == State.PLAY and sim is DeepSim:
			if event.index == _finger:
				_steer_deep(event.position)
		elif event.index == _finger and state == State.PLAY:
			sim.drag(event.relative)
		elif event.index == _action_finger and state == State.PLAY and sim.mission.turrets:
			_push_stick(event.position)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_P, KEY_ESCAPE]:
		_toggle_pause()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_E and state == State.PLAY and sim is OpenSim:
		(sim as OpenSim).use_button()
	elif event is InputEventKey and not event.echo and event.physical_keycode == KEY_SPACE and state == State.PLAY:
		sim.press(event.pressed)
		screens.press_action(event.pressed)
		_space = event.pressed
		if event.pressed and sim.wingman:
			_order_nearest()


func _touch(finger: int, at: Vector2) -> void:
	if state != State.PLAY:
		return
	if sim is OpenSim:
		_put_thumb(finger, at)
		return
	if screens.action_area().has_point(at):
		_action_finger = finger
		sim.press(true)
		screens.press_action(true)
		if sim.mission.turrets:
			_push_stick(at)
		return
	if sim is DeepSim:
		if _finger == -1:
			_finger = finger
			deep.thumb = [at, at]
		return
	_taps[finger] = [at, Time.get_ticks_msec()]
	if _finger == -1:
		_finger = finger


## On an open map the left side of the screen moves the plane and the right side turns its nose. Each stick
## starts wherever the thumb comes down.
func _put_thumb(finger: int, at: Vector2) -> void:
	at -= view.position
	var button := (sim as OpenSim).button()
	if button and button.ready and at.distance_to(view.button_spot()) < 46.0:
		(sim as OpenSim).use_button()
		return
	if at.x < Sim.W / 2:
		if _finger == -1:
			_finger = finger
			view.thumbs[0] = [at, at]
	elif _action_finger == -1:
		_action_finger = finger
		view.thumbs[1] = [at, at]


func _push_thumb(finger: int, at: Vector2) -> void:
	at -= view.position
	var i := 0 if finger == _finger else 1 if finger == _action_finger else -1
	if i < 0 or view.thumbs[i].is_empty():
		return
	var from: Vector2 = view.thumbs[i][0]
	var way := (at - from) / THUMB
	if way.length() > 1.0:   # the stick follows a thumb that slides too far, so that turning back is quick
		from = at - way.normalized() * THUMB
		way = way.normalized()
	view.thumbs[i] = [from, at]
	if i == 0:
		(sim as OpenSim).move = way if way.length() > 0.15 else Vector2.ZERO
	elif way.length() > 0.25:
		sim.stick = way


## The plane keeps going the way the thumb is from where it came down, until it lifts or comes back.
func _steer_deep(at: Vector2) -> void:
	var reach: float = deep.hud.THUMB
	var from: Vector2 = deep.thumb[0]
	var way := (at - from) / reach
	if way.length() > 1.0:   # the stick follows a thumb that slides too far, so that turning back is quick
		from = at - way.normalized() * reach
		way = way.normalized()
	deep.thumb = [from, at]
	sim.stick = way * smoothstep(0.08, 0.3, way.length())


func _release(finger: int, at: Vector2) -> void:
	if sim is DeepSim and finger == _finger:
		sim.stick = Vector2.ZERO
		deep.thumb = []
	if sim is OpenSim:
		if finger == _finger:
			_finger = -1
			view.thumbs[0] = []
			(sim as OpenSim).move = Vector2.ZERO
		elif finger == _action_finger:
			_action_finger = -1
			view.thumbs[1] = []
			sim.stick = Vector2.ZERO
		return
	if finger == _action_finger:
		_action_finger = -1
		sim.press(false)
		screens.press_action(false)
		screens.push(Vector2.ZERO)
	if finger == _finger:
		_finger = -1
	# A quick touch that didn't slide is a tap, which gives the wingman a target
	if state == State.PLAY and _taps.has(finger):
		var start: Array = _taps[finger]
		if Time.get_ticks_msec() - start[1] < 300 and at.distance_to(start[0]) < 14.0:
			sim.order(start[0].x - view.position.x, start[0].y)
	_taps.erase(finger)


## Point the turrets the way the finger is from the middle of the stick.
func _push_stick(at: Vector2) -> void:
	var way: Vector2 = (at - screens.action_area().get_center()) / 34.0
	if way.length() > 0.25:
		sim.aim(way)
		screens.push(way.limit_length(1.0))


## With a keyboard, the turrets follow the nearest enemy while the space bar is held.
func _aim_nearest() -> void:
	var here := Vector2(sim.p.x, sim.p.y)
	var way := Vector2.ZERO
	for f in sim.foes:
		var to := Vector2(f.x, f.y) - here
		if way == Vector2.ZERO or to.length() < way.length():
			way = to
	sim.aim(way)


func _order_nearest() -> void:
	var nearest: Sim.Foe = null
	for f in sim.foes:
		if f.y > 0.0 and f != sim.wingman.target and (nearest == null or absf(f.x - sim.wingman.x) < absf(nearest.x - sim.wingman.x)):
			nearest = f
	if nearest:
		sim.order(nearest.x, nearest.y)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if state == State.PLAY:
				pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:   # Android's back button or swipe
			if _busy:
				pass
			elif state == State.TITLE:
				get_tree().quit()
			elif state in [State.MISSIONS, State.PROGRESS]:
				screens.home.emit()
			elif state in [State.BRIEF, State.LOST, State.WON, State.CLOSING]:
				screens.menu.emit()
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
	_action_finger = -1
	_taps.clear()
	_space = false
	screens.push(Vector2.ZERO)
	sim.action = false
	view.thumbs = [[], []]
	if sim is OpenSim:
		(sim as OpenSim).move = Vector2.ZERO
	if s == State.MISSIONS:
		sim.reset()
	view.title = s in [State.TITLE, State.MISSIONS, State.PROGRESS, State.BRIEF]
	var flying := s in [State.PLAY, State.PAUSED, State.LOST, State.WON]   # the other pages cover it
	view.visible = flying and not sim is DeepSim
	deep.show_view(flying and sim is DeepSim, s == State.BRIEF and sim is DeepSim)
	deep.thumb = []
	if sim is DeepSim:
		sim.stick = Vector2.ZERO
	sound.loops(s in [State.PLAY, State.LOST, State.WON])
	screens.open(State.keys()[s].to_lower())
	deep.button = screens.action_area()


func _keys() -> Vector2:
	var held := func(a: Key, b: Key) -> float:
		return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	return Vector2(held.call(KEY_RIGHT, KEY_D) - held.call(KEY_LEFT, KEY_A), held.call(KEY_DOWN, KEY_S) - held.call(KEY_UP, KEY_W))


## Fit the play area to the phone, and keep the score clear of the camera cutout.
func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	view.position.x = (size.x - Sim.W) / 2.0
	sim.height = size.y
	if not sim is OpenSim:
		sim.p.y = minf(size.y - 34.0, sim.p.y)
	var top := 0.0
	if OS.has_feature("mobile"):
		var window := DisplayServer.window_get_size()
		top = DisplayServer.get_display_safe_area().position.y * size.y / maxf(1.0, window.y)
	if test_cutout > 0.0:
		top = test_cutout
	view.bar_y = 64.0 + top
	sim.clear_top = view.bar_y + 80.0
	screens.fit(view.position.x, top)
	if deep.hud:
		deep.hud.bar_y = view.bar_y


func _on_chosen(i: int) -> void:
	_choose(i)
	_show(State.BRIEF)


## Open the next mission of the story.
func _on_play() -> void:
	var next := next_up()
	level = next[1]
	_save()
	_on_chosen(next[0])


## After Leyte comes the page that closes chapter 3, after the last mission the story on the next difficulty,
## and otherwise the next mission.
func _on_next() -> void:
	if _busy:
		return
	if _ad_due:
		_ad_due = false
		_busy = true
		await ads.play("break")
		_busy = false
	if state == State.CLOSING:
		_on_chosen(MISSIONS.find(CLOSING_AFTER) + 1)
	elif MISSIONS[current] == CLOSING_AFTER:
		_show(State.CLOSING)
	elif current >= story() - 1:
		_on_play()
	else:
		_on_chosen(current + 1)


## Back to the Mission Objective page after a win, set to the difficulty just unlocked if there is one.
func _on_replay() -> void:
	if _just_opened >= 0:
		level = _just_opened
	_on_chosen(current)


func _on_fly() -> void:
	if not may_fly():
		_earn_life()
		return
	_chanced = false
	sim.start_over()
	_show(State.PLAY)


func _on_again() -> void:
	if not may_fly():
		_earn_life()
		return
	sim.retry()
	_show(State.PLAY)


## The player watches an ad for a life.
func _earn_life() -> void:
	if await _reward():
		lives.add()
		_save()


## The player watches an ad to keep flying from the place they were shot down. That also gives the life back.
func _on_second_chance() -> void:
	if state != State.LOST or not await _reward():
		return
	_chanced = true
	if Lives.used_on(sim.level):
		lives.add()
		_save()
	sim.fly_on()
	_show(State.PLAY)


func _reward() -> bool:
	if _busy:
		return false
	_busy = true
	var earned: bool = await ads.play("reward")
	_busy = false
	return earned


func _on_hint(hint: Dictionary) -> void:
	var touch := DisplayServer.is_touchscreen_available()
	screens.hint(hint.text if touch else hint.get("keys", hint.text))


func _on_lost(blame: String) -> void:
	if Lives.used_on(sim.level) and may_fly() and not (endless and OS.is_debug_build()):
		lives.lose()
		_save()
	screens.fill_lost(sim, blame, sim.failed == "" and not _chanced and not sim.mission.solemn)
	_show_lives()
	_show(State.LOST)


func _on_won() -> void:
	if sim.get("picked"):
		ability = sim.get("picked")
	var l := Sim.LEVELS.find(sim.level)
	var record: bool = sim.score > best[current][l]
	best[current][l] = maxi(best[current][l], sim.score)
	var first: bool = not medals[current][l][0]
	var earned := [true, sim.mission.medal(sim)[0], sim.hits <= 1]
	for i in 3:
		medals[current][l][i] = medals[current][l][i] or earned[i]
	_just_opened = l + 1 if first and l + 1 < Sim.LEVELS.size() else -1
	_save()
	_refresh()
	_ad_due = MISSIONS[current] in AD_AFTER and (first or open_all and OS.is_debug_build()) and ads.ready_for("break")
	screens.fill_won(sim, best[current][l], record,
		Sim.LEVELS[_just_opened].name if _just_opened >= 0 else "",
		"Continue" if MISSIONS[current] == CLOSING_AFTER or current == story() - 1 else "Back to the story" if sim.mission.trial else "Next chapter" if _ad_due else "Next mission", _ad_due)
	_show(State.WON)


func _on_sound_toggled(on: bool) -> void:
	sound_on = on
	sound.set_on(on)
	_save()


func _load() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) == OK:
		best[0][0] = f.get_value("score", "best", 0)   # the first release saved mission 1 this way
		for i in missions.size():
			for l in Sim.LEVELS.size():
				best[i][l] = f.get_value(_key(i, l), "best", best[i][l])
				medals[i][l] = f.get_value(_key(i, l), "medals", medals[i][l])
		level = clampi(f.get_value("settings", "level", 0), 0, Sim.LEVELS.size() - 1)
		sound_on = f.get_value("settings", "sound", true)
		open_all = f.get_value("settings", "open_all", false)
		ability = f.get_value("settings", "ability", ability)
		endless = f.get_value("settings", "endless", false)
		lives.count = clampi(f.get_value("lives", "count", Lives.MOST), 0, Lives.MOST)
		lives.since = f.get_value("lives", "since", 0.0)
		for k: String in tune:
			tune[k] = f.get_value("tune", k, tune[k])
	sound.set_on(sound_on)


func _save() -> void:
	var f := ConfigFile.new()
	for i in missions.size():
		for l in Sim.LEVELS.size():
			f.set_value(_key(i, l), "best", best[i][l])
			f.set_value(_key(i, l), "medals", medals[i][l])
	f.set_value("settings", "level", level)
	f.set_value("settings", "sound", sound_on)
	f.set_value("settings", "ability", ability)
	f.set_value("settings", "open_all", open_all)
	f.set_value("settings", "endless", endless)
	f.set_value("lives", "count", lives.count)
	f.set_value("lives", "since", lives.since)
	for k: String in tune:
		f.set_value("tune", k, tune[k])
	f.save(SAVE)


## The name a mission is saved under, such as 01_st_mihiel, or 01_st_mihiel_hard. Easy has no ending
## because saves from before there were difficulties count as Easy. Don't rename mission files after a release.
func _key(i: int, l: int) -> String:
	return MISSIONS[i].get_file().get_basename() + ("" if l == 0 else "_" + Sim.LEVELS[l].name.to_lower())
