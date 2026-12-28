extends Node2D
## Draws the battlefield. It only reads the game's state and never changes it.

const TILE := 480.0
const W := Sim.W
const RED := Color("e0312a")

var sim: Sim
var art: Art
var title := true       ## the title screen shows the plane larger
var font: Font = preload("res://fonts/BarlowSemiCondensed-Bold.ttf")
var _badge := StyleBoxFlat.new()
var _bar_back := StyleBoxFlat.new()
var _bar := StyleBoxFlat.new()


func _ready() -> void:
	_badge.bg_color = Color.WHITE
	_badge.border_color = Color("14283c")
	_badge.set_border_width_all(1)
	_badge.set_corner_radius_all(5)
	_bar_back.bg_color = Color("0e1c2acc")
	_bar_back.set_corner_radius_all(5)
	_bar.bg_color = RED
	_bar.set_corner_radius_all(3)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var shake := Vector2.ZERO
	if sim.shake > 0.3:
		shake = Vector2(randf() - 0.5, randf() - 0.5) * sim.shake
	_origin = shake
	_plain()
	_draw_ground()
	_draw_squads(now)
	_draw_guns()
	_draw_alerts(now)
	_draw_shadows()
	for s in sim.shells:
		_draw_shell(s)
	for f in sim.foes:
		if f.type == "balloon":
			_plain()
			draw_line(Vector2(f.x, f.y + 20), Vector2(f.x + 24, f.y + 70), Color(0.08, 0.08, 0.08, 0.6), 1.0, true)
			_put("balloon", f.x, f.y, sin(now + f.x) * 0.04)
			_flash(f, 0.0, 1.0, 0.5)
	for d in sim.drops:
		_put(d.kind, d.x, d.y, sin(d.age * 3.0) * 0.15, 1.1, 1.1)
	_draw_foes()
	_plain()
	for b in sim.shots:
		draw_line(Vector2(b.x, b.y), Vector2(b.x - b.vx * 0.02, b.y - b.vy * 0.02), Color("ffe9a0"), 3.0)
	_draw_player()
	_plain()
	for e in sim.fx:
		_draw_fx(e)
	for b in sim.fire:
		_put("bullet", b.x, b.y)
	for i in 2:
		var y := fmod(sim.scroll * 1.7 + i * 760.0, 1500.0) - 160.0
		_put("cloud", 60.0 if i else 320.0, y, 0.0, 1.0, 1.0, Color(1, 1, 1, 0.34))
	_draw_ace_bar()
	_draw_sides()


# ---- Helpers

var _origin := Vector2.ZERO


func _plain() -> void:
	draw_set_transform(_origin)


## Draw a picture centred on a spot, with its markings on top if it has any.
func _put(pic: String, x: float, y: float, ang := 0.0, sx := 1.0, sy := 1.0, tint := Color.WHITE) -> void:
	draw_set_transform(_origin + Vector2(x, y), ang, Vector2(sx, sy) / Art.SCALE)
	var t: Texture2D = art.sprites[pic]
	draw_texture(t, -t.get_size() / 2.0, tint)
	if art.markings.has(pic):
		draw_texture(art.markings[pic], -t.get_size() / 2.0, tint)


func _flash(f: Sim.Foe, ang: float, sx: float, strength: float) -> void:
	if f.flash > 0.0:
		var t: Texture2D = art.flashes[f.type]
		draw_set_transform(_origin + Vector2(f.x, f.y), ang, Vector2(sx, 1.0) / Art.SCALE)
		draw_texture(t, -t.get_size() / 2.0, Color(1, 1, 1, strength))


## A filled oval. Uses a picture so that dozens of them stay cheap on a phone.
func _oval(x: float, y: float, a: float, b: float, col: Color) -> void:
	var k := 16.0 / 15.0
	draw_texture_rect(art.sprites.dot, Rect2(x - a * k, y - b * k, a * 2.0 * k, b * 2.0 * k), false, col)


func _propeller(x: float, y: float, ang: float, r: float, off: float) -> void:
	draw_set_transform(_origin + Vector2(x, y), ang)
	_oval(0, off, r, 2.6, Color(0.96, 0.94, 0.86, 0.32))
	var w := absf(sin(Time.get_ticks_msec() / 23.0)) * r
	draw_rect(Rect2(-w, off - 1.0, w * 2.0, 2.0), Color(0.24, 0.14, 0.07, 0.75))


func _text(t: String, x: float, y: float, size: int, alpha: float) -> void:
	var at := Vector2(x - 150.0, y)
	draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 300, size, 5, Color(0.055, 0.11, 0.165, 0.85 * alpha))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 300, size, Color(1, 1, 1, alpha))


# ---- Layers, from the ground up

func _draw_ground() -> void:
	var loop := sim.mission.ground_loop
	var i := floori((sim.scroll - 8.0) / TILE)
	while i * TILE < sim.scroll + sim.height + 8.0:
		var pic := maxi(i, 0)
		if pic > loop.y:
			pic = loop.x + (pic - loop.x) % (loop.y - loop.x + 1)
		draw_texture_rect(art.ground[pic], Rect2(-4, sim.height - ((i + 1) * TILE - sim.scroll), W + 8.0, TILE + 0.6), false)
		i += 1


func _draw_squads(now: float) -> void:
	for s in sim.squads:
		if s.wreck:
			_put("wreck", s.x, s.y)
			continue
		for i in 5:
			var bob := sin(now * 14.0 + i * 2.0) * 1.5 if s.free else 0.0
			_put("soldier", s.x + (i - 2) * 11.0, s.y + (i % 2) * 11.0 + bob, 0.0, 1.35, 1.35)


func _draw_guns() -> void:
	for f in sim.foes:
		if f.ground and f.type != "balloon":
			_put(f.type, f.x, f.y)
			_put(Enemies.KIND[f.type].gun, f.x, f.y, atan2(sim.p.y - f.y, sim.p.x - f.x) - PI / 2.0)
			_flash(f, 0.0, 1.0, 0.6)


## The "!" above a squad that is still pinned down
func _draw_alerts(now: float) -> void:
	_plain()
	for s in sim.squads:
		if s.wreck or s.free or s.foe.gone or s.y <= 20.0 or s.y >= sim.height - 40.0:
			continue
		var y := s.y - 22.0 + sin(now * 6.0) * 2.0
		draw_style_box(_badge, Rect2(s.x - 9, y - 10, 18, 18))
		draw_rect(Rect2(s.x - 1.5, y - 6, 3, 6), Color("c8322b"))
		draw_rect(Rect2(s.x - 1.5, y + 2, 3, 3), Color("c8322b"))


## Shadows on the ground give height
func _draw_shadows() -> void:
	var dark := Color(0.063, 0.094, 0.059, 0.3)
	for f in sim.foes:
		if not f.ground or f.type == "balloon":
			_shadow(f.type, f.x, f.y, 0.0 if f.ground else f.ang, 0.82, dark)
	if sim.dead_for == 0.0:
		_shadow("player", sim.p.x, sim.p.y, 0.0, 0.82 * (1.0 - absf(sim.p.bank) * 0.25), dark)


func _shadow(pic: String, x: float, y: float, ang: float, sx: float, col: Color) -> void:
	var t: Texture2D = art.sprites[pic]
	draw_set_transform(_origin + Vector2(x + 20.0, y + 32.0), ang, Vector2(sx, 0.82) / Art.SCALE)
	draw_texture(t, -t.get_size() / 2.0, col)


func _draw_shell(s: Sim.Shell) -> void:
	_plain()
	var k := s.left / s.full
	var c := Vector2(s.x, s.y)
	_oval(s.x, s.y, s.r, s.r, Color(0.847, 0.188, 0.149, 0.16 + (1.0 - k) * 0.25))
	draw_arc(c, s.r, 0, TAU, 48, Color.WHITE, 3.0, true)
	draw_arc(c, maxf(0.5, s.r * k), 0, TAU, 48, RED, 3.0, true)


func _draw_foes() -> void:
	for f in sim.foes:
		if f.ground:
			continue
		var roll := 1.0 - absf(sin(f.age * 1.9)) * 0.16 if f.type == "scout" else 1.0
		_put(f.type, f.x, f.y, f.ang, roll)
		match f.type:
			"ace": _propeller(f.x, f.y, f.ang, 19, -33)
			"twoseater": _propeller(f.x, f.y, f.ang, 13, -26)
			_: _propeller(f.x, f.y, f.ang, 13, -23)
		_flash(f, f.ang, roll, 0.7)


func _draw_player() -> void:
	var p := sim.p
	var just_started := sim.time - sim.mission.checkpoints[sim.checkpoint] < 1.6
	if sim.dead_for > 0.0 or (p.safe > 0.0 and floori(p.safe * 12.0) % 2 != 0 and not just_started):
		return
	var k := 1.9 if title else 1.0
	_put("player", p.x, p.y, p.bank * 0.16, k * (1.0 - absf(p.bank) * 0.22), k)
	_propeller(p.x, p.y, p.bank * 0.16, 14.0 * k, -23.5 * k)
	if p.muzzle > 0.0:
		_plain()
		_oval(p.x - 3.0, p.y - 26.0, 3, 6, Color("fff3b8"))
		_oval(p.x + 3.0, p.y - 26.0, 3, 6, Color("fff3b8"))


func _draw_fx(e: Sim.Fx) -> void:
	var k := e.age / e.life
	var at := Vector2(e.x, e.y)
	match e.kind:
		"text":
			_text(e.text, clampf(e.x, 50.0, W - 50.0), e.y, 18 if e.big else 15, 1.0 - k * k)
		"ring":
			draw_arc(at, e.r * (0.3 + k * 0.8), 0, TAU, 40, Color(1, 0.94, 0.78, 1.0 - k), 5.0 * (1.0 - k) + 0.1, true)
		"spark":
			draw_line(at, at - Vector2(e.vx, e.vy) * 0.04, Color(1, 0.84, 0.43, 1.0 - k), 2.0)
		"fire":
			var r := e.r * (0.6 + k)
			_oval(e.x, e.y, r, r, Color(1, (190.0 - k * 130.0) / 255.0, 0.235, 1.0 - k))
		"smoke":
			var r := e.r * (0.6 + k)
			_oval(e.x, e.y, r, r, Color(0.204, 0.18, 0.165, 0.6 * (1.0 - k)))


func _draw_ace_bar() -> void:
	_plain()
	for f in sim.foes:
		if f.type == "ace":
			var y := bar_y
			draw_style_box(_bar_back, Rect2(60, y, 240, 10))
			if f.hp > 0:
				draw_style_box(_bar, Rect2(62, y + 2.0, maxf(6.0, 236.0 * f.hp / f.max_hp), 6))


var bar_y := 62.0       ## main.gd moves this below the phone's camera cutout


## On a tablet the play area is narrower than the screen, so cover both sides.
func _draw_sides() -> void:
	draw_set_transform(Vector2.ZERO)
	var navy := Color("14314f")
	var side := maxf(position.x, 10.0)
	draw_rect(Rect2(-side, -10, side, sim.height + 20.0), navy)
	draw_rect(Rect2(W, -10, side + 1.0, sim.height + 20.0), navy)
