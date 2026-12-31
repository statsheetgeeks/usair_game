extends CanvasLayer
## The score at the top of the screen, and the title, pause, lost and won panels.

signal chosen(mission: int)
signal level_chosen(level: int)
signal fly
signal next
signal replay
signal closing
signal menu
signal again
signal pause
signal resume
signal tuned
signal sound_toggled(on: bool)
signal play
signal missions_opened
signal progress_opened
signal trial_opened
signal home
signal testing_toggled
signal endless_toggled
signal second_chance
signal test_ad(kind: String)

const NAVY := Color("14314f")
const RED := Color("c8322b")
const PALE := Color("d5e6f0")
const LEVEL_NOTES := [
	"Checkpoints repair your plane, and the bigger enemies always drop a crate or repair.",
	"15% more enemies, which fire 15% faster and are 15% tougher. Half the usual crates and repairs, and none at checkpoints.",
	"30% more enemies, which fire 30% faster and are 30% tougher. A quarter of the usual crates and repairs, and none at checkpoints.",
]
## The page that ends chapter 3. It is only for reading: no plane, no score, nothing to win.
const CLOSING := {
	"chapter": 2,
	"after": 10,                       # the place of Leyte in the list of missions
	"title": "August 1945",
	"text": [
		"On August 6, 1945, an American B-29 dropped an atomic bomb on the city of Hiroshima. On August 9, a second bomb was dropped on Nagasaki.",
		"By the end of that year, about 140,000 people had died in Hiroshima and more than 70,000 in Nagasaki. Most of them were civilians.",
		"Many who survived lived with burns, illness and loss for the rest of their lives.",
		"Japan announced its surrender on August 15. No nuclear weapon has been used in war since.",
	],
	"note": "The Hiroshima Peace Memorial Museum keeps the belongings and stories of people who were there.",
	"link": "https://artsandculture.google.com/partner/hiroshima-peace-memorial-museum?hl=en",
}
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
var _front: Control = preload("res://scripts/front.gd").new()
var _tops: Array[Control] = []     ## keep the full pages clear of the camera cutout
var _play_note: Label
var _closing_pick: Button
var _rows: Array[Control] = []     ## one line for each mission on the progress page
var _total: Label
var _testing: Button
var _endless: Button
var _lives: Array[Label] = []       ## the line about lives on the title page, the Mission Objective page and after a loss
var _planes: Array[Control] = []   ## the five small planes beside it
var _ad_state: Label
var _ad_tests: Array[Button] = []
var _chance: Button
var _chance_offered := false
var _again_text := ""
var _ad_note: Label
var _progress_scroll: ScrollContainer
var _brief_title: Label
var _brief_date: Label
var _brief_scroll: ScrollContainer
var _brief_list: VBoxContainer      ## filled again for each mission
var _levels: Array[Button] = []
var _level_note: Label
var _fly: Button
var _won_title: Label
var _won_text: Label
var _next: Button
var _replay: Button
var _unlocked: Label
var _action := Panel.new()
var _action_on := false
var _push := Vector2.ZERO           ## how far the aiming stick is pushed
var _is_stick := false
var _action_label := Label.new()
var _chapters: Array[Control] = []
var _chapter_names: Array = []
var _chapter := 0
var _chapter_label: Label
var _back: Button
var _forward: Button
var _low := 0.0                 ## how much lower the hints at the top start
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
var _top := 0.0                    ## the height of the camera cutout


func setup(missions: Array[Mission], chapters: Array, tune: Dictionary, sound_on: bool) -> void:
	_tune = tune
	_front.visible = false
	add_child(_front)
	_frame.theme = _make_theme()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	_build_hud()
	_build_hint()
	_build_action()

	_chapter_names = chapters
	_build_title()
	_build_missions(missions)
	_build_progress(missions)
	_build_brief()
	_build_closing()
	_build_pause(sound_on)

	var lost := _panel("lost")
	_lost_title = _heading(lost, "Shot down", 32)
	_lost_why = _text(lost, "")
	_lost_help = _text(lost, "")
	_lives.append(_lives_line(lost))
	_again = _button(lost, "Fly again", again.emit)
	_chance = _button(lost, "Watch an ad to keep flying from here", second_chance.emit, true)
	_button(lost, "All missions", menu.emit, true)

	var won := _panel("won")
	_won_title = _heading(won, "", 32)
	_won_text = _text(won, "")
	_won_score = _heading(won, "", 40)
	_won_best = _text(won, "")
	_medals = VBoxContainer.new()
	_medals.add_theme_constant_override("separation", 8)
	won.add_child(_medals)
	_unlocked = _text(won, "")
	_unlocked.add_theme_font_override("font", _bold)
	_unlocked.add_theme_color_override("font_color", Color.WHITE)
	_ad_note = _text(won, "An ad plays before the next chapter.")
	_next = _button(won, "Next mission", next.emit)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	won.add_child(pair)
	_replay = _button(pair, "", replay.emit, true)
	_button(pair, "All missions", menu.emit, true)


## Fill in the Mission Objective page. earned holds this mission's medals at the chosen level, and
## open is how many difficulty levels can be picked.
func fill_brief(sim: Sim, level: int, open_levels: int, earned: Array) -> void:
	var m := sim.mission
	_brief_title.text = m.name
	_brief_date.text = m.date
	for c in _brief_list.get_children():
		_brief_list.remove_child(c)
		c.queue_free()
	_text(_brief_list, m.intro)
	var rule := m.friendly_fire()
	if m.careful:
		_warning(rule)

	_section("Objectives")
	for o in m.objectives:
		_row(_brief_list, _bullet(), o)
	# The medal text ends with the score so far in brackets, which means nothing before the flight
	_medal(_brief_list, earned[1], "Medal: " + m.medal(sim)[1].get_slice(" (", 0))
	_medal(_brief_list, earned[2], "Medal: Take 1 hit or none")

	_section("How to fly this mission")
	for g: Array in m.guide:
		_row(_brief_list, _picture(g[0]), g[1])
	if not m.careful:
		_row(_brief_list, _picture("soldier"), "%s. %s" % rule)

	for i in _levels.size():
		_levels[i].disabled = i >= open_levels
		_levels[i].set_pressed_no_signal(i == level)
		_levels[i].accessibility_name = Sim.LEVELS[i].name + (", locked" if i >= open_levels else "")
		_levels[i].queue_redraw()
	_level_note.text = m.level_notes[level] if m.level_notes else LEVEL_NOTES[level]
	if open_levels < Sim.LEVELS.size():
		_level_note.text += " Finish on %s to unlock %s." % [Sim.LEVELS[open_levels - 1].name, Sim.LEVELS[open_levels].name]


## Get the screens ready for one mission.
func brief(m: Mission) -> void:
	_goal_caption.text = m.goal_label
	_won_title.text = m.won_title
	_won_text.text = m.won_text
	_won_text.visible = m.won_text != ""
	_action_on = m.action != ""
	_is_stick = m.turrets
	push(Vector2.ZERO)
	_action_label.text = m.action
	_action_label.add_theme_font_size_override("font_size", 21 if m.action.length() < 6 else 15)
	_hint.offset_top = -160.0 if m.deep else -132.0 if _action_on else -84.0 if m.radar else -184.0 if m.bombers else -28.0
	_hint.offset_bottom = _hint.offset_top
	var high := m.open != Vector2.ZERO or m.chaff or m.identify or m.missiles == "maverick" or m.bomber_pic in ["f16", "cv22"]   # clear of the planes or tanks behind you
	_hint.anchor_top = 0.0 if high else 1.0
	_hint.anchor_bottom = _hint.anchor_top
	_hint.grow_vertical = Control.GROW_DIRECTION_END if high else Control.GROW_DIRECTION_BEGIN
	_low = 32.0 if m.rules in ["bases", "contact"] else 0.0   # below the two bases' health
	if high:
		_hint.offset_top = _top + 72.0 + _low
		_hint.offset_bottom = _top + 72.0 + _low


## Change what the red button says during a mission.
func name_action(text: String) -> void:
	_action_label.text = text


## Turn the mission list to one chapter.
func show_chapter(c: int) -> void:
	_chapter = c
	for i in _chapters.size():
		_chapters[i].visible = i == c
	_chapter_label.text = _chapter_names[c]
	_back.disabled = c == 0
	_forward.disabled = c == _chapters.size() - 1


## Bring the title page, the mission list and the progress page up to date. open holds how many
## difficulties can be flown for each mission, and next is the one Play leads to: [mission, difficulty].
func show_progress(missions: Array[Mission], earned: Array, open_levels: Array, next: Array, everything: bool, endless: bool) -> void:
	_play_note.text = "Next: %s on %s" % [missions[next[0]].name, Sim.LEVELS[next[1]].name]
	var done := 0
	for i in _picks.size():
		var top := 0
		var met := []
		for level in Sim.LEVELS.size():
			met.append(earned[i][level].count(true))
			done += met[level]
			if earned[i][level][0]:
				top = level
		_picks[i].set_meta("medals", earned[i][top])
		_picks[i].set_meta("level", Sim.LEVELS[top].name if earned[i][top][0] else "")
		_lock(_picks[i], open_levels[i] == 0)
		_rows[i].set_meta("met", met)
		_rows[i].set_meta("open", open_levels[i])
		_rows[i].set_meta("next", next[1] if i == next[0] else -1)
		_rows[i].queue_redraw()
	_lock(_closing_pick, open_levels[CLOSING.after + 1] == 0)
	_total.text = "%d of %d objectives completed" % [done, _picks.size() * Sim.LEVELS.size() * 3]
	_testing.text = "All missions: " + ("on" if everything else "off")
	_endless.text = "Endless lives: " + ("on" if endless else "off")


func _lock(b: Button, locked: bool) -> void:
	b.disabled = locked
	b.accessibility_description = "Locked. Finish the mission before it first." if locked else ""
	b.queue_redraw()


## Where the extra button is, or an empty area when this mission has none.
func action_area() -> Rect2:
	return _action.get_global_rect().grow(8.0) if _action.visible else Rect2()


## Move the aiming stick's knob.
func push(way: Vector2) -> void:
	_push = way
	_action_label.visible = not _is_stick or way == Vector2.ZERO
	_action.queue_redraw()


func press_action(down: bool) -> void:
	_action.modulate = Color(0.75, 0.75, 0.75) if down else Color.WHITE


## Show one screen, such as title, missions, play or won.
func open(screen: String) -> void:
	for n: String in _panels:
		_panels[n].visible = n == screen
	_front.visible = screen == "title"
	_hud.visible = screen == "play"
	_hint.visible = screen == "play"
	_action.visible = screen == "play" and _action_on
	press_action(false)
	if screen == "brief":
		_brief_scroll.scroll_vertical = 0
	if screen == "progress":
		_find_next()
	if screen in _panels and not DisplayServer.is_touchscreen_available():
		(_fly if screen == "brief" else _first_button(_panels[screen])).grab_focus()


func fit(side: float, top: float) -> void:
	_frame.offset_left = side
	_frame.offset_right = -side
	_hud.offset_top = 10.0 + top
	_top = top
	if _hint.anchor_top == 0.0:
		_hint.offset_top = _top + 72.0 + _low
		_hint.offset_bottom = _top + 72.0 + _low
	_front.top = top
	for t in _tops:
		t.custom_minimum_size.y = top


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


## Keep the line about lives up to date. Without a life, the button to fly offers an ad for one instead.
func show_lives(count: int, text: String, may_fly: bool, ad: bool) -> void:
	for p in _planes:
		if p.get_meta("count", -1) != count:
			p.set_meta("count", count)
			p.queue_redraw()
	for l in _lives:
		l.text = text
	_fly.text = "Fly" if may_fly else "Watch an ad for a life" if ad else "No ad ready yet"
	_again.text = _again_text if may_fly else "Watch an ad for a life" if ad else "No ad for a life ready yet"
	for b: Button in [_fly, _again]:
		b.disabled = not may_fly and not ad
	_chance.visible = _chance_offered
	_chance.disabled = not ad
	_chance.text = "Watch an ad to keep flying from here" if ad else "Keep flying from here: no ad ready yet"


## The line and buttons on the progress page that show whether ads work, only in copies for testing
func show_ads(note: String, chapter: bool, reward: bool) -> void:
	_ad_state.text = "For testing. Ads: " + note
	_ad_tests[0].disabled = not chapter
	_ad_tests[1].disabled = not reward


## chance is whether the player may watch an ad to keep flying from here.
func fill_lost(sim: Sim, blame: String, chance: bool) -> void:
	_chance_offered = chance
	_lost_why.text = "Most of the damage came from %s." % blame
	if sim.failed != "":
		_lost_why.text = sim.failed
	_lost_title.text = "Shot down" if sim.failed == "" else "Mission failed"
	_lost_help.visible = not sim.mission.unarmed or sim.mission.pace > 1.0
	_lost_help.text = "Enemy bullets will be a little slower next time." if sim.tries <= 2 else "Enemy bullets will stay slower until you finish."
	_again_text = "Fly again from the checkpoint" if sim.checkpoint > 0 else "Fly again"


## unlocked is the name of the difficulty this win opened up, or empty.
## after is what the red button leads to.
func fill_won(sim: Sim, best: int, record: bool, unlocked: String, after: String, ad: bool) -> void:
	_ad_note.visible = ad
	_next.text = after
	_won_text.text = sim.mission.won_text + sim.note
	_won_score.text = commas(sim.score)
	_won_best.text = "Your best so far" if record else "Best " + commas(best)
	for c in _medals.get_children():
		c.queue_free()
	_medal(_medals, true, "Mission complete on " + sim.level.name)
	var second := sim.mission.medal(sim)
	_medal(_medals, second[0], second[1])
	_medal(_medals, sim.hits <= 1, "Take 1 hit or none (you took %d)" % sim.hits)
	_unlocked.text = "%s is now unlocked for this mission." % unlocked
	_unlocked.visible = unlocked != ""
	_replay.text = "Try it on " + unlocked if unlocked != "" else "Fly it again"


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
	_action.draw.connect(func() -> void:
		if _is_stick and _push != Vector2.ZERO:
			_action.draw_circle(_action.size / 2.0 + _push * 26.0, 17.0, Color.WHITE, true, -1, true))
	_frame.add_child(_action)


## The title page: buttons over the picture in front.gd
func _build_title() -> void:
	var v := _panel("title")
	_panels.title.add_theme_stylebox_override("panel", _box(Color.TRANSPARENT, 0, 24, 24))
	v.add_theme_constant_override("separation", 10)
	var b := _button(v, "Play", play.emit)
	b.custom_minimum_size.y = 68
	b.add_theme_font_override("font", _slab)
	b.add_theme_font_size_override("font_size", 30)
	_play_note = _text(v, "")
	_play_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play_note.add_theme_font_override("font", _bold)
	_play_note.add_theme_color_override("font_color", NAVY)
	_lives.append(_lives_line(v))
	_lives[0].add_theme_color_override("font_color", NAVY)
	_button(v, "New: Midway in 3D", trial_opened.emit, true)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	v.add_child(pair)
	_button(pair, "Missions", missions_opened.emit, true)
	_button(pair, "Progress", progress_opened.emit, true)


## The mission list. The arrows, the first mission and the Back button are in the same place in every chapter.
func _build_missions(missions: Array[Mission]) -> void:
	var page := _page("missions")
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	nav.custom_minimum_size.y = 76   # room for the longest chapter name
	page.add_child(nav)
	_back = _arrow(nav, -1)
	_chapter_label = _text(nav, "")
	_chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_label.add_theme_font_override("font", _bold)
	_chapter_label.add_theme_color_override("font_color", Color.WHITE)
	_forward = _arrow(nav, 1)
	var all: VBoxContainer = _scroll(page).get_child(0)
	for c in _chapter_names.size():
		var list := VBoxContainer.new()
		list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		list.add_theme_constant_override("separation", 8)
		all.add_child(list)
		_chapters.append(list)
	var number := 0
	for i in missions.size():
		number = 1 if i == 0 or missions[i].chapter != missions[i - 1].chapter else number + 1
		var label := missions[i].name if _chapter_names[missions[i].chapter].begins_with("Bonus") or missions[i].trial else "%d.  %s" % [number, missions[i].name]
		var b := _button(_chapters[missions[i].chapter], label, chosen.emit.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_filter = Control.MOUSE_FILTER_PASS   # so that a slide over a button scrolls the list
		b.draw.connect(_draw_medals.bind(b))
		_picks.append(b)
	_closing_pick = _button(_chapters[CLOSING.chapter], CLOSING.title, closing.emit, true)
	_closing_pick.custom_minimum_size.y = 52
	for b: Button in _picks + [_closing_pick]:
		b.add_theme_stylebox_override("disabled", _box(Color("2a4259"), 8, 12, 10))
	_button(page, "Back", home.emit, true)


## Every mission with the objectives completed at each difficulty
func _build_progress(missions: Array[Mission]) -> void:
	var page := _page("progress")
	_heading(page, "Progress", 32)
	_total = _text(page, "")
	_total.add_theme_font_override("font", _bold)
	_total.add_theme_color_override("font_color", Color.WHITE)
	var key := _text(page, "Each difficulty has 3 objectives: finish the mission, earn its own medal, and take 1 hit or none.")
	key.add_theme_font_size_override("font_size", 15)
	var head := Control.new()
	head.custom_minimum_size.y = 24
	page.add_child(head)
	head.draw.connect(func() -> void:
		for l in Sim.LEVELS.size():
			head.draw_string(_bold, Vector2(_column(head, l) - 30, 16), Sim.LEVELS[l].name, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, Color.WHITE)
		head.draw_line(Vector2(0, 23), Vector2(head.size.x, 23), Color(PALE, 0.35), 1.0))
	_progress_scroll = _scroll(page)
	var all: VBoxContainer = _progress_scroll.get_child(0)
	all.add_theme_constant_override("separation", 2)
	for i in missions.size():
		if i == 0 or missions[i].chapter != missions[i - 1].chapter:
			var l := _text(all, _chapter_names[missions[i].chapter].replace("\n", ": "))
			l.add_theme_font_override("font", _bold)
			l.add_theme_font_size_override("font_size", 15)
			l.add_theme_color_override("font_color", Color("9fcbe0"))
			l.custom_minimum_size.y = 34
			l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var row := Control.new()
		row.custom_minimum_size.y = 36
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.draw.connect(_draw_row.bind(row, missions[i].name))
		all.add_child(row)
		_rows.append(row)
	# Only copies of the game made for testing have this. The Play Store version won't.
	var tests := HBoxContainer.new()
	tests.add_theme_constant_override("separation", 10)
	_ad_state = _text(page, "")
	_ad_state.add_theme_font_size_override("font_size", 15)
	var trial := HBoxContainer.new()
	trial.add_theme_constant_override("separation", 10)
	page.add_child(trial)
	_ad_tests = [_button(trial, "Play chapter ad", test_ad.emit.bind("break"), true),
		_button(trial, "Play reward ad", test_ad.emit.bind("reward"), true)]
	page.add_child(tests)
	for part: Control in [_ad_state, trial, tests]:
		part.visible = OS.is_debug_build()
	_testing = _button(tests, "", testing_toggled.emit, true)
	_endless = _button(tests, "", endless_toggled.emit, true)
	_button(page, "Back", home.emit, true)


## The middle of a difficulty's column on the progress page
func _column(row: Control, level: int) -> float:
	return row.size.x - 132.0 + level * 54.0


## A mission's line on the progress page: gray when locked, and a white badge when all 3 objectives are done
func _draw_row(row: Control, mission: String) -> void:
	var met: Array = row.get_meta("met", [0, 0, 0])
	var open_levels: int = row.get_meta("open", 0)
	var next: int = row.get_meta("next", -1)
	var gray := Color("6f889b")
	var middle := row.size.y / 2.0
	row.draw_string(_medium, Vector2(0, middle + 6.0), mission, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 160.0, 17, gray if open_levels == 0 else Color.WHITE)
	for l in met.size():
		var x := _column(row, l)
		var ink := gray if l >= open_levels else Color.WHITE
		var chip := Rect2(x - 22.0, middle - 13.0, 44, 26)
		if met[l] == 3:
			row.draw_style_box(_box(Color.WHITE, 6), chip)
			ink = NAVY
		elif met[l] > 0:
			row.draw_style_box(_box(Color("2f6ea8"), 6), chip)
		elif l < open_levels:
			row.draw_style_box(_box(Color("1f4468"), 6), chip)
		if l == next:
			row.draw_rect(chip.grow(2.0), Color("ff6a5e"), false, 2.0)
		row.draw_string(_bold, Vector2(x - 22.0, middle + 6.0), "%d/3" % met[l], HORIZONTAL_ALIGNMENT_CENTER, 44, 16, ink)


## Scroll the progress page to the mission that Play leads to.
func _find_next() -> void:
	await get_tree().process_frame
	for r in _rows:
		if r.get_meta("next", -1) >= 0:
			_progress_scroll.scroll_vertical = int(r.position.y - _progress_scroll.size.y / 2.0)


## Three small discs at the right of a mission button
func _draw_medals(b: Button) -> void:
	if b.disabled:
		_padlock(b, Vector2(b.size.x - 24.0, b.size.y / 2.0 + 3.0))
		return
	var earned: Array = b.get_meta("medals", [false, false, false])
	for i in 3:
		var c := Vector2(b.size.x - 70.0 + i * 24.0, b.size.y / 2.0)
		if earned[i]:
			b.draw_circle(c, 8.5, Color.WHITE, true, -1, true)
			b.draw_circle(c, 5.0, Color("4a90d9"), true, -1, true)
		else:
			b.draw_arc(c, 7.5, 0, TAU, 24, Color(1, 1, 1, 0.55), 1.5, true)
	var level: String = b.get_meta("level", "")
	b.draw_string(_medium, Vector2(b.size.x - 142.0, b.size.y / 2.0 + 5.0), level, HORIZONTAL_ALIGNMENT_RIGHT, 56, 14, Color.WHITE)


## The Mission Objective page: the details scroll, and the difficulty and Fly button stay put below.
func _build_brief() -> void:
	var page := _page("brief")

	_brief_scroll = _scroll(page)
	var all: VBoxContainer = _brief_scroll.get_child(0)
	all.add_theme_constant_override("separation", 4)
	var caption := _text(all, "Mission Objective")
	caption.add_theme_font_override("font", _bold)
	_brief_title = _heading(all, "", 30)
	_brief_date = _text(all, "")
	_brief_date.add_theme_font_override("font", _bold)
	_brief_list = VBoxContainer.new()
	_brief_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brief_list.add_theme_constant_override("separation", 10)
	all.add_child(_brief_list)

	# A line and an arrow show that there is more to read below
	var edge := Control.new()
	edge.custom_minimum_size.y = 12
	page.add_child(edge)
	edge.draw.connect(func() -> void:
		edge.draw_line(Vector2(0, 0), Vector2(edge.size.x, 0), Color(PALE, 0.35), 1.0)
		var bar := _brief_scroll.get_v_scroll_bar()
		if bar.value + bar.page < bar.max_value - 4.0:
			var tip := Vector2(edge.size.x / 2.0, 11)
			edge.draw_polyline([tip + Vector2(-9, -7), tip, tip + Vector2(9, -7)], Color.WHITE, 3.0, true))
	var bar := _brief_scroll.get_v_scroll_bar()
	bar.value_changed.connect(func(_v: float) -> void: edge.queue_redraw())
	bar.changed.connect(edge.queue_redraw)

	var levels := HBoxContainer.new()
	levels.add_theme_constant_override("separation", 8)
	page.add_child(levels)
	var one := ButtonGroup.new()
	for i in Sim.LEVELS.size():
		var b := _button(levels, Sim.LEVELS[i].name, level_chosen.emit.bind(i), true)
		b.theme_type_variation = "LevelButton"
		b.toggle_mode = true
		b.button_group = one
		b.draw.connect(_draw_lock.bind(b))
		_levels.append(b)
	_level_note = _text(page, "")
	_level_note.add_theme_font_size_override("font_size", 15)
	_level_note.custom_minimum_size.y = 58   # room for the longest note, so the buttons don't jump
	_level_note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_lives.append(_lives_line(page))

	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	page.add_child(pair)
	var back := _button(pair, "All missions", menu.emit, true)
	back.size_flags_stretch_ratio = 0.7
	_fly = _button(pair, "Fly", fly.emit)


func _lives_line(to: Container) -> Label:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER if to == _panels.title.get_child(0) else BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 8)
	to.add_child(row)
	var planes := Control.new()
	planes.custom_minimum_size = Vector2(Lives.MOST * 23.0, 24)
	var picture: Texture2D = load("res://art/sprites/player.png")
	var tall := Vector2(23, 23) * picture.get_size() / maxf(picture.get_width(), picture.get_height())
	planes.draw.connect(func() -> void:
		for i in Lives.MOST:
			var here := Rect2(Vector2(11.5 + i * 23.0, 12) - tall / 2.0, tall)
			planes.draw_texture_rect(picture, here, false, Color.WHITE if i < planes.get_meta("count", 0) else Color(0.1, 0.16, 0.24, 0.55)))
	row.add_child(planes)
	_planes.append(planes)
	var l := Label.new()
	l.add_theme_font_override("font", _bold)
	l.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(l)
	return l


func _build_closing() -> void:
	var page := _panel("closing")
	_panels.closing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 18)
	_heading(page, CLOSING.title, 32)
	for part: String in CLOSING.text:
		_text(page, part).add_theme_color_override("font_color", Color.WHITE)
	_text(page, CLOSING.note)
	_button(page, "Visit the museum online", OS.shell_open.bind(CLOSING.link), true)
	_button(page, "Next mission", next.emit)
	_button(page, "All missions", menu.emit, true)


## A small padlock on a difficulty that isn't open yet
func _draw_lock(b: Button) -> void:
	if not b.disabled:
		return
	_padlock(b, Vector2(14, b.size.y / 2.0 + 3.0))


func _padlock(b: Control, c: Vector2) -> void:
	var ink := Color(PALE, 0.75)
	b.draw_arc(c + Vector2(0, -5), 4.0, PI, TAU, 12, ink, 2.0, true)
	b.draw_rect(Rect2(c.x - 6, c.y - 4, 12, 9), ink)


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


## A panel that fills the screen, with room for the camera cutout at the top
func _page(screen: String) -> VBoxContainer:
	var page := _panel(screen)
	_panels[screen].set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 10)
	var top := Control.new()
	page.add_child(top)
	_tops.append(top)
	return page


## A part of a page that scrolls, with a list inside
func _scroll(page: Container) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 8
	page.add_child(s)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(list)
	return s


func _medal(to: Container, got: bool, text: String) -> void:
	var disc := Control.new()
	disc.custom_minimum_size = Vector2(22, 22)
	disc.draw.connect(func() -> void:
		var c := Vector2(11, 11)
		if got:
			disc.draw_circle(c, 11, Color.WHITE, true, -1, true)
			disc.draw_circle(c, 6.5, Color("4a90d9"), true, -1, true)
		else:
			disc.draw_arc(c, 10, 0, TAU, 32, Color("7f9fb3"), 2.0, true))
	var l := _row(to, disc, text)
	if got:
		l.add_theme_font_override("font", _bold)
		l.add_theme_color_override("font_color", Color.WHITE)


## A small picture with text beside it
func _row(to: Container, picture: Control, text: String) -> Label:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var l := _text(row, text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	to.add_child(row)
	return l


func _section(text: String) -> void:
	var l := _text(_brief_list, text)
	l.add_theme_font_override("font", _bold)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color.WHITE)


## A red box for a rule the player must not miss: [heading, text]
func _warning(rule: Array[String]) -> void:
	var box := PanelContainer.new()
	box.theme_type_variation = "Warning"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brief_list.add_child(box)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 2)
	box.add_child(lines)
	for text in rule:
		_text(lines, text).add_theme_color_override("font_color", Color.WHITE)
	lines.get_child(0).add_theme_font_override("font", _bold)


## A red target, to mark something you have to do
func _bullet() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(22, 22)
	c.draw.connect(func() -> void:
		c.draw_arc(Vector2(11, 11), 9, 0, TAU, 32, Color.WHITE, 2.0, true)
		c.draw_circle(Vector2(11, 11), 5, Color("ff6a5e"), true, -1, true))
	return c


## A sprite from art/sprites, or the red button for "button"
func _picture(sprite: String) -> Control:
	var size := Vector2(44, 44)
	if sprite == "button":
		var b := Control.new()
		b.custom_minimum_size = size
		b.draw.connect(func() -> void:
			b.draw_circle(size / 2.0, 17, Color.WHITE, true, -1, true)
			b.draw_circle(size / 2.0, 14.5, RED, true, -1, true))
		return b
	var t := TextureRect.new()
	t.texture = load("res://art/sprites/%s.png" % sprite)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	return t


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

	# Difficulty buttons: outlined, and filled white for the one picked
	t.set_type_variation("LevelButton", "Button")
	t.set_font_size("font_size", "LevelButton", 16)
	_style_button(t, "LevelButton", Color("1f4468"), Color.WHITE, ring)
	for s: String in ["pressed", "hover_pressed"]:
		t.set_stylebox(s, "LevelButton", _box(Color.WHITE, 8, 12, 10))
		t.set_color("font_%s_color" % s, "LevelButton", NAVY)
	for v: String in ["Button", "QuietButton"]:
		t.set_color("font_disabled_color", v, Color(PALE, 0.7))
	t.set_color("font_disabled_color", "LevelButton", Color(PALE, 0.75))
	t.set_type_variation("Warning", "PanelContainer")
	t.set_stylebox("panel", "Warning", _box(Color("a3231d"), 8, 12, 10))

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
