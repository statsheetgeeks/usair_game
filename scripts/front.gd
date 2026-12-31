extends Control
## The picture on the title page: the logo over a plane in action. It only moves while it is showing.

const HERO := Vector2(400, 300)          ## how large the plane is drawn
## Places in the plane's picture, measured from its middle in picture pixels (tools/art-source/hero.gd prints them)
const HUB := Vector2(-324.7, 126.0)
const BLADES := [Vector2(147.6, 148.0), Vector2(14.9, -204.6)]
const GUNS := [Vector2(99.8, 190.6), Vector2(-224.2, -50.6)]
const TAU3 := TAU / 3.0

var top := 0.0                           ## the height of the camera cutout
var calm := false                        ## hold still, for players who turned animation off
var _sky: Texture2D = preload("res://art/front/sky.webp")
var _logo: Texture2D = preload("res://art/front/logo.png")
var _hero: Texture2D = preload("res://art/front/hero.png")
var _enemy: Texture2D = preload("res://art/front/enemy.png")
var _cloud: Texture2D = preload("res://art/front/cloud.png")
var _dot: Texture2D = preload("res://art/sprites/dot.png")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var now := 3.0 if calm else Time.get_ticks_msec() / 1000.0
	var mid := size.x / 2.0
	var fill := maxf(size.x / _sky.get_width(), size.y / _sky.get_height())
	var sky := _sky.get_size() * fill
	draw_texture_rect(_sky, Rect2((size.x - sky.x) / 2.0, 0, sky.x, sky.y), false)

	# The logo fills the top, and the plane sits halfway between it and the buttons
	var logo := Vector2(344, 215)
	var logo_top := top + 22.0
	var space := size.y - 304.0 - (logo_top + logo.y)
	var hero := Vector2(mid + 8.0, logo_top + logo.y + space * 0.46)
	_drift(now, 9.0, hero.y - 110.0, 230.0, 0.0, 0.85)
	_drift(now, 14.0, minf(hero.y + 120.0, size.y - 384.0), 300.0, 300.0, 0.9)
	_drift(now, 34.0, minf(hero.y + 178.0, size.y - 409.0), 380.0, 120.0, 0.95)

	var enemy := Vector2(mid - 118.0 + sin(now * 0.9) * 7.0, minf(hero.y + 132.0, size.y - 330.0) + sin(now * 1.3) * 4.0)
	_smoke(enemy, now)
	_picture(_enemy, enemy, Vector2(142, 118), sin(now * 1.1) * 0.05)
	hero += Vector2(sin(now * 0.8) * 5.0, sin(now * 1.25) * 6.0)
	_tracers(hero, enemy, now)
	_picture(_hero, hero, HERO, sin(now * 0.8) * 0.02)
	_propeller(hero, now)
	draw_texture_rect(_logo, Rect2(mid - logo.x / 2.0, logo_top, logo.x, logo.y), false)


func _picture(t: Texture2D, at: Vector2, area: Vector2, turn: float) -> void:
	draw_set_transform(at, turn)
	draw_texture_rect(t, Rect2(-area / 2.0, area), false)
	draw_set_transform(Vector2.ZERO)


## A cloud that crosses the page and starts over
func _drift(now: float, speed: float, y: float, width: float, from: float, alpha: float) -> void:
	var x := fposmod(from + now * speed, size.x + width) - width
	draw_texture_rect(_cloud, Rect2(x, y, width, width * _cloud.get_height() / _cloud.get_width()), false, Color(1, 1, 1, alpha))


func _spot(hero: Vector2, place: Vector2) -> Vector2:
	return hero + place * HERO.x / _hero.get_width()


## Three blurred blades on a pale disc, tilted the same way as the plane
func _propeller(hero: Vector2, now: float) -> void:
	var k := HERO.x / _hero.get_width()
	var hub := _spot(hero, HUB)
	var disc := PackedVector2Array()
	for i in 40:
		disc.append(hub + (BLADES[0] * cos(TAU * i / 40.0) + BLADES[1] * sin(TAU * i / 40.0)) * k)
	draw_colored_polygon(disc, Color(1, 1, 1, 0.2))
	disc.append(disc[0])
	draw_polyline(disc, Color(1, 0.86, 0.35, 0.65), 1.5, true)
	for b in 3:
		var a := now * 23.0 + b * TAU3
		var blade := PackedVector2Array([hub])
		for i in 6:
			var w := a + (i - 2.5) * 0.09
			blade.append(hub + (BLADES[0] * cos(w) + BLADES[1] * sin(w)) * k * 0.97)
		draw_colored_polygon(blade, Color(0.1, 0.13, 0.18, 0.34))


## Short bursts from both wings toward the plane below
func _tracers(hero: Vector2, enemy: Vector2, now: float) -> void:
	if fmod(now, 2.6) > 1.5 and not calm:
		return
	for g in GUNS.size():
		var from := _spot(hero, GUNS[g])
		var to := enemy + Vector2(10.0 - g * 26.0, 6.0)
		for i in 3:
			var t := fmod(now * 2.6 + i / 3.0 + g * 0.17, 1.0)
			var tail := from.lerp(to, maxf(0.0, t - 0.13))
			draw_line(tail, from.lerp(to, t), Color("fff3c4"), 3.5, true)
			draw_line(tail, from.lerp(to, t), Color("ffb03a"), 1.5, true)
		if fmod(now * 14.0 + g * 0.5, 1.0) < 0.6:
			draw_circle(from, 7.0, Color("ffd76a", 0.9), true, -1, true)
			draw_circle(from, 3.5, Color.WHITE, true, -1, true)


## Puffs that grow and fade behind the plane that was hit
func _smoke(enemy: Vector2, now: float) -> void:
	for i in 16:
		var t := fmod(now * 0.45 + i / 16.0, 1.0)
		var at := enemy + Vector2(12.0 + t * 150.0, -8.0 - t * 62.0 + sin(i * 2.4) * 6.0 * t)
		var r := 5.0 + t * 17.0
		var col := Color("ff9a3c").lerp(Color("39434d"), minf(1.0, t * 7.0))
		draw_texture_rect(_dot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col, 0.75 * (1.0 - t)))
