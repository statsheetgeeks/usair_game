extends Node2D
## The sights and warnings over a mission with depth. deep_view.gd says where things are on the screen.

const RED := Color("ff3b30")
const GOLD := Color("ffdc58")
const INK := Color(0.055, 0.11, 0.165, 0.85)

var view: Node3D
var sim: DeepSim
var bar_y := 64.0          ## how far down the score reaches
var _font: Font = preload("res://fonts/BarlowSemiCondensed-Bold.ttf")
var _size := Vector2.ZERO


func _process(_dt: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	_size = get_viewport_rect().size
	if sim.dead_for == 0.0 and sim.won_for == 0.0:
		_sight()
		_locks()
		_incoming()
		_missiles()
	_radar()
	_boss()
	for b in sim.bits:
		if b.kind == "text":
			var at: Vector2 = view.on_screen(b.x, b.y, b.z)
			_text(b.text, at.x, at.y, 17, 1.0 - b.age / b.life)
	for e in sim.fx:
		if e.kind == "text":
			_text(e.text, _size.x / 2.0, bar_y + 108.0, 24, minf(1.0, (1.0 - e.age / e.life) * 3.0))


func _text(t: String, x: float, y: float, size: int, alpha: float, col := Color.WHITE) -> void:
	var at := Vector2(x - 180.0, y)
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 360, size, 6, Color(INK, INK.a * alpha))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 360, size, Color(col, alpha))


## Two marks ahead of the plane, near and far, so the eye can line them up
func _sight() -> void:
	var far: Vector2 = view.on_screen(sim.at.x, sim.at.y, 95.0)
	var near: Vector2 = view.on_screen(sim.at.x, sim.at.y, 38.0)
	draw_arc(far, 30.0, 0, TAU, 40, Color(INK, 0.5), 4.0, true)
	draw_arc(far, 30.0, 0, TAU, 40, Color(1, 1, 1, 0.85), 1.8, true)
	draw_circle(far, 2.2, Color.WHITE, true, -1, true)
	for i in 4:
		var way := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
		draw_line(near + way * 9.0, near + way * 14.0, Color(1, 1, 1, 0.55), 2.0, true)


func _locks() -> void:
	for t in sim.things:
		if t.aimed <= 0.0 or t.z < 5.0 or t.kind not in DeepSim.HP:
			continue
		var at: Vector2 = view.on_screen(t.x, t.y, t.z)
		if t.locked:
			_diamond(at, 17.0, RED, 3.0)
			draw_circle(at, 2.5, RED, true, -1, true)
		else:
			_diamond(at, 30.0 - t.aimed * 12.0, Color(GOLD, t.aimed), 2.0)


func _diamond(at: Vector2, r: float, col: Color, wide: float) -> void:
	var line := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0), at + Vector2(0, -r)])
	draw_polyline(line, Color(INK, col.a * 0.6), wide + 2.5, true)
	draw_polyline(line, col, wide, true)


## A circle closes in on the spot beside the plane where each bullet will arrive.
func _incoming() -> void:
	for b in sim.bolts:
		if b.z < 0.5 or b.z > 70.0:
			continue
		var left := b.z / b.vz
		var land := Vector2(b.x + b.vx * left, b.y + b.vy * left)
		var gap := land.distance_to(sim.at)
		if gap > 4.5:
			continue
		var at: Vector2 = view.on_screen(land.x, land.y, 0.0)
		var col := RED if gap < 1.6 else GOLD
		draw_arc(at, 9.0 + b.z * 0.5, 0, TAU, 28, Color(col, 0.9 - b.z / 90.0), 2.0, true)


## How many missiles are ready, over the button
func _missiles() -> void:
	var button: Rect2 = view.button
	if not button.has_area():
		return
	for i in DeepSim.LOCKS:
		var at := Vector2(button.get_center().x + (i - 1.5) * 15.0, button.position.y - 13.0)
		var box := Rect2(at - Vector2(5, 8), Vector2(10, 16))
		draw_rect(box.grow(1.5), INK)
		var full := clampf(sim.ready - i, 0.0, 1.0)
		draw_rect(Rect2(box.position + Vector2(0, 16.0 * (1.0 - full)), Vector2(10, 16.0 * full)), GOLD if full >= 1.0 else Color(1, 1, 1, 0.35))


func _bar(caption: String, x: float, y: float, wide: float, part: float, col: Color) -> void:
	_text(caption, x + wide / 2.0, y - 5.0, 15, 1.0)
	draw_rect(Rect2(x, y, wide, 12), Color(INK, 0.8))
	draw_rect(Rect2(x + 2, y + 2, (wide - 4.0) * clampf(part, 0.0, 1.0), 8), col)


func _radar() -> void:
	if sim.seen <= 0.0 or sim.won_for > 0.0 or sim.dead_for > 0.0:
		return
	var up := sim.at.y > DeepSim.RIM
	if up:
		var glow := Color(RED, 0.10 + 0.22 * sim.seen)
		for i in 5:
			draw_rect(Rect2(Vector2.ZERO, _size).grow(-i * 5.0), Color(glow, glow.a * (1.0 - i / 5.0)), false, 6.0)
		_text("Radar sees you. Dive!", _size.x / 2.0, bar_y + 78.0, 22, 0.75 + 0.25 * sin(sim.elapsed * 12.0))
	_bar("RADAR", _size.x / 2.0 - 70.0, bar_y + 36.0, 140.0, sim.seen, RED if up else GOLD)


func _boss() -> void:
	if sim.boss == null or sim.won_for > 0.0 or sim.boss.z > 200.0:
		return
	var full := 0.0
	var left := 0.0
	for t in sim.pods:
		left += maxf(0.0, t.hp)
	var pods := sim.pods.size() > 0
	full = DeepSim.HP.pod * sim.level.tough * sim.tune.tough * 3.0 if pods else DeepSim.HP.core * sim.level.tough * sim.tune.tough
	if not pods:
		left = sim.boss.hp
	_bar("GUARDIAN: ENGINES" if pods else "GUARDIAN: CORE", _size.x / 2.0 - 110.0, _size.y - 34.0 if sim.seen > 0.0 else bar_y + 36.0, 220.0, left / full, Color("ff9a3c") if pods else RED)
	if sim.slab >= 0 and sim.slab_time < 1.7:
		_text("CLIMB!" if sim.slab == 0 else "DIVE!", _size.x / 2.0, _size.y * 0.4, 44, 0.6 + 0.4 * sin(sim.slab_time * 16.0), GOLD)
