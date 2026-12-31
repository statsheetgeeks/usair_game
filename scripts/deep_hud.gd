extends Node2D
## The sights and warnings over a mission with depth. deep_view.gd says where things are on the screen.

const RED := Color("ff3b30")
const GOLD := Color("ffdc58")
const GREEN := Color("9fe07a")
const INK := Color(0.055, 0.11, 0.165, 0.85)
const THUMB := 52.0        ## how far a thumb slides for full speed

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
		_shield()
		_sight()
		_run()
		_incoming()
		_stick()
	for b in sim.bits:
		if b.kind == "text":
			var at: Vector2 = view.on_screen(b.at.x, b.at.y, b.at.z)
			_text(b.text, at.x, at.y, 17, 1.0 - b.age / b.life)
	for e in sim.fx:
		if e.kind == "text":
			_text(e.text, _size.x / 2.0, bar_y + 44.0, 23, minf(1.0, (1.0 - e.age / e.life) * 3.0))


func _text(t: String, x: float, y: float, size: int, alpha: float, col := Color.WHITE) -> void:
	var at := Vector2(x - 180.0, y)
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 360, size, 6, Color(INK, INK.a * alpha))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 360, size, Color(col, alpha))


## A ring around the plane for the moments after a hit in which nothing can hurt it
func _shield() -> void:
	if sim.p.safe <= 0.0:
		return
	var at: Vector2 = view.on_screen(sim.at.x, sim.at.y, 0.0)
	draw_arc(at, 62.0, 0, TAU, 48, Color(1, 1, 1, 0.55 * minf(1.0, sim.p.safe)), 2.5, true)


func _sight() -> void:
	if sim.action:
		return
	var far: Vector2 = view.on_screen(sim.at.x, sim.at.y, 110.0)
	draw_arc(far, 20.0, 0, TAU, 40, Color(INK, 0.45), 4.0, true)
	draw_arc(far, 20.0, 0, TAU, 40, Color(1, 1, 1, 0.85), 1.8, true)
	draw_circle(far, 2.0, Color.WHITE, true, -1, true)


## The two lines of a torpedo run, on the water. They meet when the torpedo is ready, as in the first Midway.
func _run() -> void:
	var c := sim.flat_top
	if sim.must_climb():
		_text("CLIMB!", _size.x / 2.0, _size.y * 0.36, 38, 0.8 + 0.2 * sin(sim.elapsed * 14.0), GOLD)
		return
	if not sim.in_reach() or not sim.action and sim.fish:
		return
	if not sim.action:
		_text("Hold TORPEDO", _size.x / 2.0, bar_y + 76.0, 20, 0.85, GOLD)
		return
	var ready := sim.p.steady >= 1.0
	var hits := absf(sim.aim_error()) < 0.92
	var col := GREEN if hits else GOLD
	var gap := (1.0 - sim.p.steady) * 13.0
	for side: float in [-1.0, 1.0]:
		var line := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			line.append(view.on_screen(sim.at.x + side * lerpf(1.2, gap + 0.4, k), 0.3, lerpf(9.0, c.z - 6.0, k * k)))
		draw_polyline(line, Color(INK, 0.5), 6.0, true)
		draw_polyline(line, col, 3.5 if ready else 2.5, true)
	if ready:
		_text("LET GO!" if hits else "Steer ahead of her", _size.x / 2.0, bar_y + 82.0, 32 if hits else 22, 1.0, col)
	else:
		_text("Stop steering" if absf(sim.vel.x) >= 5.0 else "Hold steady", _size.x / 2.0, bar_y + 78.0, 22, 1.0)


## A circle closes in on the spot beside the plane where each bullet will arrive.
func _incoming() -> void:
	for b in sim.bolts:
		if b.at.z < 0.5 or b.at.z > 75.0:
			continue
		var land := b.at + b.vel * (b.at.z / -b.vel.z)
		var gap := Vector2(land.x, land.y).distance_to(sim.at)
		if gap > 4.5:
			continue
		var at: Vector2 = view.on_screen(land.x, land.y, 0.0)
		draw_arc(at, 9.0 + b.at.z * 0.45, 0, TAU, 28, Color(RED if gap < 1.6 else GOLD, 0.95 - b.at.z / 90.0), 2.0, true)


## Where the thumb came down, and how far it pushes
func _stick() -> void:
	if view.thumb.is_empty():
		return
	var from: Vector2 = view.thumb[0]
	draw_circle(from, THUMB, Color(INK, 0.18), true, -1, true)
	draw_arc(from, THUMB, 0, TAU, 44, Color(1, 1, 1, 0.5), 2.0, true)
	draw_circle(from + (view.thumb[1] - from).limit_length(THUMB), 19.0, Color(1, 1, 1, 0.55), true, -1, true)
