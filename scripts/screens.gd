extends CanvasLayer
## The score at the top of the screen, and the title, pause, lost and won panels.

signal chosen(mission: int)
signal fly
signal next
signal menu
signal again
signal pause
signal resume
signal tuned
signal sound_toggled(on: bool)

const NAVY := Color("14314f")
const RED := Color("c8322b")
const PALE := Color("d5e6f0")
const SLIDERS := [
	# label, setting, lowest, highest, step
	["Plane handling", "handling", 0.7, 2.0, 0.05],
	["Your rate of fire", "fire", 4.0, 16.0, 0.5],
	["Enemy bullet speed", "shots", 0.5, 1.8, 0.05],
	["New enemies' toughness", "tough", 0.5, 2.0, 0.1],
]

var _slab: Font = preload("res://fonts/AlfaSlabOne-Regular.ttf")
var _bold: Font = preload("res://fonts/BarlowSemiCondensed-Bold.ttf")
var _medium: Font = preload("res://fonts/BarlowSemiCondensed-Medium.ttf")
var _frame := Control.new()         ## as wide as the play area
var _hud := HBoxContainer.new()
var _hint := Label.new()
var _panels := {}
var _tune := {}
var _picks: Array[Button] = []
var _brief_title: Label
var _brief_date: Label
var _brief_text: Label
var _won_title: Label
var _won_text: Label
var _next: Button
var _action := Panel.new()
var _action_on := false
var _action_label := Label.new()
var _chapters: Array[Control] = []
var _chapter_names: Array = []
var _chapter := 0
var _chapter_label: Label
var _back: Button
var _forward: Button
var _goal_caption: Label
var _sliders := {}
var _health: Array[Panel] = []
var _freed: Label
var _score: Label
var _lost_title: Label
var _lost_why: Label
var _lost_help: Label
var _again: Button
var _won_score: Label
var _won_best: Label
var _medals: VBoxContainer
var _fade: Tween


func setup(missions: Array[Mission], chapters: Array, tune: Dictionary, sound_on: bool) -> void:
	_tune = tune
	_frame.theme = _make_theme()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	_build_hud()
	_build_hint()
	_build_action()

	var title := _panel("title")
	_heading(title, "US Air", 46)
	_chapter_names = chapters
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	title.add_child(nav)
	_back = _arrow(nav, -1)
	_chapter_label = _text(nav, "")
	_chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forward = _arrow(nav, 1)
	for c in chapters.size():
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 8)
		title.add_child(list)
		_chapters.append(list)
	var number := 0
	for i in missions.size():
		number = 1 if i == 0 or missions[i].chapter != missions[i - 1].chapter else number + 1
		var b := _button(_chapters[missions[i].chapter], "%d.  %s" % [number, missions[i].name], chosen.emit.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.draw.connect(_draw_medals.bind(b))
		_picks.append(b)

	var brief := _panel("brief")
	_brief_title = _heading(brief, "", 32)
	_brief_date = _text(brief, "")
	_brief_date.add_theme_font_override("font", _bold)
	_brief_text = _text(brief, "")
	_button(brief, "Fly", fly.emit)
	_button(brief, "All missions", menu.emit, true)

	_build_pause(sound_on)

	var lost := _panel("lost")
	_lost_title = _heading(lost, "Shot down", 32)
	_lost_why = _text(lost, "")
	_lost_help = _text(lost, "")
	_again = _button(lost, "Fly again", again.emit)
	_button(lost, "All missions", menu.emit, true)

	var won := _panel("won")
	_won_title = _heading(won, "", 32)
	_won_text = _text(won, "")
	_won_score = _heading(won, "", 40)
	_won_best = _text(won, "")
	_medals = VBoxContainer.new()
	_medals.add_theme_constant_override("separation", 8)
	won.add_child(_medals)
	_next = _button(won, "Next mission", next.emit)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	won.add_child(pair)
	_button(pair, "Fly it again", fly.emit, true)
	_button(pair, "All missions", menu.emit, true)


## Get the screens ready for one mission.
func brief(m: Mission) -> void:
	_brief_title.text = m.name
	_brief_date.text = m.date
	_brief_text.text = m.intro
	_goal_caption.text = m.goal_label
	_won_title.text = m.won_title
	_won_text.text = m.won_text
	_won_text.visible = m.won_text != ""
	_action_on = m.action != ""
	_action_label.text = m.action
	_action_label.add_theme_font_size_override("font_size", 21 if m.action.length() < 6 else 15)
	_hint.offset_top = -132.0 if _action_on else -184.0 if m.bombers else -28.0
	_hint.offset_bottom = _hint.offset_top


## Turn the mission list to one chapter.
func show_chapter(c: int) -> void:
	_chapter = c
	for i in _chapters.size():
		_chapters[i].visible = i == c
	_chapter_label.text = "Chapter %d\n%s" % [c + 1, _chapter_names[c]]
	_back.disabled = c == 0
	_forward.disabled = c == _chapters.size() - 1


## Show the medals earned so far on the mission list.
func show_medals(earned: Array) -> void:
	for i in _picks.size():
		_picks[i].set_meta("medals", earned[i])
		_picks[i].queue_redraw()


## Where the extra button is, or an empty area when this mission has none.
func action_area() -> Rect2:
	return _action.get_global_rect().grow(8.0) if _action.visible else Rect2()


func press_action(down: bool) -> void:
	_action.modulate = Color(0.75, 0.75, 0.75) if down else Color.WHITE


## Show one screen: title, play, paused, lost or won.
func open(screen: String) -> void:
	for n: String in _panels:
		_panels[n].visible = n == screen
	_hud.visible = screen == "play"
	_hint.visible = screen == "play"
	_action.visible = screen == "play" and _action_on
	press_action(false)
	if screen in _panels and not DisplayServer.is_touchscreen_available():
		_first_button(_panels[screen]).grab_focus()


func fit(side: float, top: float) -> void:
	_frame.offset_left = side
	_frame.offset_right = -side
	_hud.offset_top = 10.0 + top


func update_hud(sim: Sim) -> void:
	for i in _health.size():
		_health[i].theme_type_variation = "HealthOn" if i < sim.p.hp else "HealthOff"
	_freed.text = "%d of %d" % sim.progress()
	_score.text = commas(sim.score)


func hint(text: String) -> void:
	_hint.text = text
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_hint, "modulate:a", 1.0, 0.25)
	_fade.tween_interval(4.0)
	_fade.tween_property(_hint, "modulate:a", 0.0, 0.25)


func fill_lost(sim: Sim, blame: String) -> void:
	_lost_why.text = "Most of the damage came from %s." % blame
	if sim.failed != "":
		_lost_why.text = sim.failed
	_lost_title.text = "Shot down" if sim.failed == "" else "Mission failed"
	_lost_help.text = "Enemy bullets will be a little slower next time." if sim.tries <= 2 else "Enemy bullets will stay slower until you finish."
	_again.text = "Fly again from the checkpoint" if sim.checkpoint > 0 else "Fly again"


func fill_won(sim: Sim, best: int, record: bool, last: bool) -> void:
	_next.visible = not last
	_won_score.text = commas(sim.score)
	_won_best.text = "Your best so far" if record else "Best " + commas(best)
	for c in _medals.get_children():
		c.queue_free()
	_medal(true, "Mission complete")
	var second := sim.mission.medal(sim)
	_medal(second[0], second[1])
	_medal(sim.hits <= 1, "Take 1 hit or none (you took %d)" % sim.hits)


static func commas(n: int) -> String:
	var s := str(n)
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return s


# ---- Building blocks

func _build_hud() -> void:
	_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud.offset_left = 10
	_hud.offset_right = -10
	_hud.offset_top = 10
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_theme_constant_override("separation", 16)
	_frame.add_child(_hud)

	var pips := HBoxContainer.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.add_theme_constant_override("separation", 4)
	for i in Sim.HEALTH:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(11, 19)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
		_health.append(pip)
	_hud_block("Health").add_child(pips)
	_freed = _hud_number("Squads freed")
	_goal_caption = _freed.get_parent().get_child(0)
	_score = _hud_number("Score")

	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(gap)
	var b := Button.new()
	b.theme_type_variation = "PauseButton"
	b.custom_minimum_size = Vector2(48, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.accessibility_name = "Pause"
	b.pressed.connect(pause.emit)
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(16, 15, 5, 18), Color.WHITE)
		b.draw_rect(Rect2(27, 15, 5, 18), Color.WHITE))
	_hud.add_child(b)


func _hud_block(caption: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	var l := Label.new()
	l.text = caption
	l.theme_type_variation = "HudCaption"
	v.add_child(l)
	_hud.add_child(v)
	return v


func _hud_number(caption: String) -> Label:
	var l := Label.new()
	l.text = "0"
	l.theme_type_variation = "HudNumber"
	_hud_block(caption).add_child(l)
	return l


func _build_hint() -> void:
	_hint.theme_type_variation = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = -150
	_hint.offset_right = 150
	_hint.offset_top = -28
	_hint.offset_bottom = -28
	_hint.modulate.a = 0.0
	_frame.add_child(_hint)


## The extra button. main.gd handles its touches, so that it works while another finger is flying.
func _build_action() -> void:
	_action.theme_type_variation = "ActionButton"
	_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_action.offset_left = -104
	_action.offset_top = -112
	_action.offset_right = -16
	_action.offset_bottom = -24
	var l := _action_label
	l.theme_type_variation = "HudNumber"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	_action.add_child(l)
	_frame.add_child(_action)


## Three small discs at the right of a mission button
func _draw_medals(b: Button) -> void:
	var earned: Array = b.get_meta("medals", [false, false, false])
	for i in 3:
		var c := Vector2(b.size.x - 70.0 + i * 24.0, b.size.y / 2.0)
		if earned[i]:
			b.draw_circle(c, 8.5, Color.WHITE, true, -1, true)
			b.draw_circle(c, 5.0, Color("4a90d9"), true, -1, true)
		else:
			b.draw_arc(c, 7.5, 0, TAU, 24, Color(1, 1, 1, 0.55), 1.5, true)


func _build_pause(sound_on: bool) -> void:
	var v := _panel("paused")
	_heading(v, "Paused", 32)
	_text(v, "Change how the game feels, then keep flying.")
	for s: Array in SLIDERS:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = s[0]
		l.custom_minimum_size = Vector2(162, 44)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		var h := HSlider.new()
		h.min_value = s[2]
		h.max_value = s[3]
		h.step = s[4]
		h.value = _tune[s[1]]
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.size_flags_vertical = Control.SIZE_FILL
		h.accessibility_name = s[0]
		h.value_changed.connect(func(value: float) -> void: _tune[s[1]] = value)
		h.drag_ended.connect(func(_changed: bool) -> void: tuned.emit())
		row.add_child(h)
		_sliders[s[1]] = h
		v.add_child(row)
	_button(v, "Keep flying", resume.emit)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	v.add_child(pair)
	var mute := _button(pair, "", Callable(), true)
	var label := func(on: bool) -> void: mute.text = "Sound on" if on else "Sound off"
	label.call(sound_on)
	mute.pressed.connect(func() -> void:
		var on := mute.text == "Sound off"
		label.call(on)
		sound_toggled.emit(on))
	_button(pair, "Reset sliders", func() -> void:
		for k: String in _sliders:
			_sliders[k].value = Sim.DEFAULTS[k]
		tuned.emit(), true)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 10)
	v.add_child(last)
	_button(last, "Restart", fly.emit, true)
	_button(last, "All missions", menu.emit, true)


func _panel(screen: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_frame.add_child(p)
	_panels[screen] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v


func _heading(to: Container, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _slab)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(l)
	return l


func _text(to: Container, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(l)
	return l


func _button(to: Container, text: String, action: Callable, quiet := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 46 if quiet else 52
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if quiet:
		b.theme_type_variation = "QuietButton"
	if action.is_valid():
		b.pressed.connect(action)
	to.add_child(b)
	return b


func _arrow(to: Container, way: int) -> Button:
	var b := _button(to, "", func() -> void: show_chapter(_chapter + way), true)
	b.custom_minimum_size = Vector2(52, 52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.accessibility_name = "Next chapter" if way > 0 else "Previous chapter"
	b.draw.connect(func() -> void:
		var tip := b.size / 2.0 + Vector2(way * 6.0, 0)
		var ink := Color(NAVY, 0.35 if b.disabled else 1.0)
		b.draw_line(tip, tip + Vector2(-way * 11.0, -10), ink, 4.0, true)
		b.draw_line(tip, tip + Vector2(-way * 11.0, 10), ink, 4.0, true))
	return b


func _medal(got: bool, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var disc := Control.new()
	disc.custom_minimum_size = Vector2(22, 22)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.draw.connect(func() -> void:
		var c := Vector2(11, 11)
		if got:
			disc.draw_circle(c, 11, Color.WHITE, true, -1, true)
			disc.draw_circle(c, 6.5, Color("4a90d9"), true, -1, true)
		else:
			disc.draw_arc(c, 10, 0, TAU, 32, Color("7f9fb3"), 2.0, true))
	row.add_child(disc)
	var l := _text(row, text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if got:
		l.add_theme_font_override("font", _bold)
		l.add_theme_color_override("font_color", Color.WHITE)
	_medals.add_child(row)


func _first_button(n: Node) -> Button:
	return n.find_children("*", "Button", true, false)[0]


func _box(col: Color, radius: int, pad_x := 0, pad_y := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = _medium
	t.default_font_size = 17
	t.set_color("font_color", "Label", PALE)
	t.set_constant("line_spacing", "Label", 2)

	var panel := _box(NAVY, 0, 20, 22)
	panel.content_margin_bottom = 30
	t.set_stylebox("panel", "PanelContainer", panel)

	var ring := _box(Color.TRANSPARENT, 10)
	ring.border_color = Color.WHITE
	ring.set_border_width_all(3)
	ring.set_expand_margin_all(4)
	t.set_font("font", "Button", _bold)
	t.set_font_size("font_size", "Button", 18)
	_style_button(t, "Button", RED, Color.WHITE, ring)
	t.set_type_variation("QuietButton", "Button")
	t.set_font_size("font_size", "QuietButton", 16)
	_style_button(t, "QuietButton", Color.WHITE, NAVY, ring)
	t.set_type_variation("PauseButton", "Button")
	_style_button(t, "PauseButton", Color(NAVY, 0.85), Color.WHITE, ring)

	for v: String in ["HudCaption", "HudNumber"]:
		t.set_type_variation(v, "Label")
		t.set_font("font", v, _bold)
		t.set_color("font_color", v, Color.WHITE)
		t.set_color("font_outline_color", v, Color("0d2238"))
		t.set_constant("outline_size", v, 5)
	t.set_font_size("font_size", "HudCaption", 14)
	t.set_font_size("font_size", "HudNumber", 21)
	t.set_type_variation("Hint", "Label")
	t.set_font("font", "Hint", _bold)
	t.set_color("font_color", "Hint", Color.WHITE)
	t.set_stylebox("normal", "Hint", _box(Color(NAVY, 0.9), 8, 14, 9))

	for v: String in ["HealthOn", "HealthOff"]:
		var pip := _box(RED if v == "HealthOn" else Color("0d2238aa"), 3)
		pip.border_color = Color.WHITE
		pip.set_border_width_all(1)
		t.set_type_variation(v, "Panel")
		t.set_stylebox("panel", v, pip)

	var round := _box(Color(RED, 0.88), 44)
	round.border_color = Color.WHITE
	round.set_border_width_all(3)
	t.set_type_variation("ActionButton", "Panel")
	t.set_stylebox("panel", "ActionButton", round)

	var track := _box(Color("0d2238"), 4, 0, 4)
	var filled := _box(Color("9fcbe0"), 4, 0, 4)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	var knob := ImageTexture.create_from_image(load("res://art/sprites/dot.png").get_image())
	knob.set_size_override(Vector2i(26, 26))
	for n: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(n, "HSlider", knob)
	return t


func _style_button(t: Theme, type: String, col: Color, ink: Color, ring: StyleBox) -> void:
	t.set_stylebox("normal", type, _box(col, 8, 12, 10))
	t.set_stylebox("hover", type, _box(col.lightened(0.08), 8, 12, 10))
	t.set_stylebox("pressed", type, _box(col.darkened(0.12), 8, 12, 10))
	t.set_stylebox("hover_pressed", type, _box(col.darkened(0.06), 8, 12, 10))
	t.set_stylebox("focus", type, ring)
	t.set_stylebox("disabled", type, _box(Color(col, 0.45), 8, 12, 10))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, type, ink)
