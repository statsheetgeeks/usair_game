extends Node2D
## Draws the battlefield. It only reads the game's state and never changes it.

const TILE := 480.0
const W := Sim.W
const RED := Color("e0312a")
## Where each plane's propellers are: [x, y, half-length]
const PROPS := {
	"player": [[0, -23.5, 14]], "wingman": [[0, -23.5, 14]], "dh4": [[0, -27, 15]], "bomber": [[0, -29, 15]],
	"p40": [[0, -29, 14]], "p400": [[0, -29, 14]], "b26": [[-20.4, -26, 13], [20.4, -26, 13]],
	"scout": [[0, -23, 13]], "twoseater": [[0, -26, 13]], "ace": [[0, -33, 19]],
	"b17": [[-29.7, -26, 12], [-15.4, -26, 12], [15.4, -26, 12], [29.7, -26, 12]],
	"p51": [[0, -30, 14]], "p47": [[0, -32, 16]], "p38": [[-13, -22, 11], [13, -22, 11]],
	"bf109": [[0, -27, 13]], "fw190": [[0, -27, 13]], "me110": [[-15, -25, 13], [15, -25, 13]],
	"c54": [[-32.5, -23.5, 12], [-16.8, -23.5, 12], [16.8, -23.5, 12], [32.5, -23.5, 12]], "c119": [[-18.2, -22, 14], [18.2, -22, 14]],
	"c130": [[-33.6, -24.5, 12], [-17.4, -24.5, 12], [17.4, -24.5, 12], [33.6, -24.5, 12]], "ac130": [[-33.6, -24.5, 12], [-17.4, -24.5, 12], [17.4, -24.5, 12], [33.6, -24.5, 12]],
	"t6": [[0, -26, 13]], "yak": [[0, -26, 12]],
	"zero": [[0, -25, 13]], "val": [[0, -28, 14]], "kate": [[0, -32, 14]],
}

var sim: Sim
var art: Art
var title := true       ## the title screen shows the plane larger
var amber := Color(1.0, 0.86, 0.35)
var font: Font = preload("res://fonts/BarlowSemiCondensed-Bold.ttf")
var _badge := StyleBoxFlat.new()
var _bar_back := StyleBoxFlat.new()
var _bar := StyleBoxFlat.new()
var _bar_good := StyleBoxFlat.new()
var _bar_ammo := StyleBoxFlat.new()


func _ready() -> void:
	_badge.bg_color = Color.WHITE
	_badge.border_color = Color("14283c")
	_badge.set_border_width_all(1)
	_badge.set_corner_radius_all(5)
	_bar_back.bg_color = Color("0e1c2acc")
	_bar_back.set_corner_radius_all(5)
	_bar.bg_color = RED
	_bar.set_corner_radius_all(3)
	_bar_good.bg_color = Color("9fe07a")
	_bar_good.set_corner_radius_all(2)
	_bar_ammo.bg_color = Color("ffe9a0")
	_bar_ammo.set_corner_radius_all(3)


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
	if sim is OpenSim:
		_draw_open(sim, now)
		return
	_plain()
	_draw_ground()
	_draw_corridor()
	if sim.mission.orbit:
		_put("airfield", sim.field().x, sim.field().y)
	_draw_strips(now)
	_draw_ships()
	_draw_extras()
	_draw_squads(now)
	_draw_pockets(now)
	_draw_danger()
	_draw_homes()
	_draw_grid()
	_draw_beams()
	_draw_timers(now)
	_draw_baits()
	_draw_guns()
	_draw_alerts(now)
	_draw_shadows()
	for s in sim.shells:
		_draw_shell(s)
	for f in sim.foes:
		if f.type == "balloon":
			_plain()
			if f.guarded:
				_draw_ring(f)
			draw_line(Vector2(f.x, f.y + 20), Vector2(f.x + 24, f.y + 70), Color(0.08, 0.08, 0.08, 0.6), 1.0, true)
			_put("balloon", f.x, f.y, sin(now + f.x) * 0.04)
			_flash(f, 0.0, 1.0, 0.5)
	for d in sim.drops:
		_put(d.kind, d.x, d.y, sin(d.age * 3.0) * 0.15, 1.1, 1.1)
	_draw_parcels()
	_draw_bombs()
	_draw_friends()
	_draw_troopers(now)
	_draw_helos(now)
	_draw_bombers()
	_draw_chaff()
	_draw_foes()
	_draw_wingman(now)
	_draw_drones()
	_draw_fog(now)
	_draw_tails(now)
	_draw_night()
	_draw_seekers()
	_plain()
	for b in sim.shots:
		draw_line(Vector2(b.x, b.y), Vector2(b.x - b.vx * 0.02, b.y - b.vy * 0.02), Color("ffe9a0"), 3.0)
	_draw_player()
	_plain()
	for e in sim.fx:
		_draw_fx(e)
	for b in sim.fire:
		_put("bullet", b.x, b.y, 0.0, 1.0, 1.0, amber if b.at_bombers else Color.WHITE, false)
	for i in 2:
		var y := fmod(sim.scroll * 1.7 + i * 760.0, 1500.0) - 160.0
		_put("cloud", 60.0 if i else 320.0, y, 0.0, 1.0, 1.0, Color(1, 1, 1, 0.34))
	_draw_aim()
	_draw_turrets()
	_draw_sights()
	_draw_tanker()
	_draw_call(now)
	_draw_cargo_mark()
	_draw_frame()
	_draw_radar_bar()
	_draw_test()
	_draw_lock(now)
	_draw_chaff_bar()
	_draw_ammo()
	_draw_fuel()
	_draw_wind()
	_draw_ace_bar()
	_draw_sides()


# ---- Helpers

var _origin := Vector2.ZERO


func _plain() -> void:
	draw_set_transform(_origin)


## Draw a picture centered on a spot, with its markings on top if it has any.
func _put(pic: String, x: float, y: float, ang := 0.0, sx := 1.0, sy := 1.0, tint := Color.WHITE, lit := true) -> void:
	if lit:
		tint *= sim.light().lerp(Color.WHITE, 0.45) if sim.mission.chaff else sim.light()   # moonlight on the planes
	draw_set_transform(_origin + Vector2(x, y), ang, Vector2(sx, sy) / Art.SCALE)
	var t: Texture2D = art.sprites[pic]
	draw_texture(t, -t.get_size() / 2.0, tint)
	if art.markings.has(pic):
		draw_texture(art.markings[pic], -t.get_size() / 2.0, tint)


func _flash(f: Sim.Foe, ang: float, sx: float, strength: float) -> void:
	if f.flash > 0.0:
		var t: Texture2D = art.flashes[_skin(f)]
		draw_set_transform(_origin + Vector2(f.x, f.y), ang, Vector2(sx, 1.0) / Art.SCALE)
		draw_texture(t, -t.get_size() / 2.0, Color(1, 1, 1, strength))


## The picture for an enemy, which depends on the mission's era
func _skin(f: Sim.Foe) -> String:
	return "tornado" if f.friend else sim.mission.skins.get(f.type, f.type)


## A filled oval. Uses a picture so that dozens of them stay cheap on a phone.
func _oval(x: float, y: float, a: float, b: float, col: Color) -> void:
	var k := 16.0 / 15.0
	draw_texture_rect(art.sprites.dot, Rect2(x - a * k, y - b * k, a * 2.0 * k, b * 2.0 * k), false, col)


func _propellers(pic: String, x: float, y: float, ang: float, k := 1.0) -> void:
	for q: Array in PROPS.get(pic, []):   # jets have none
		_propeller(x, y, ang, q[2] * k, q[1] * k, q[0] * k)


func _propeller(x: float, y: float, ang: float, r: float, off: float, side: float) -> void:
	draw_set_transform(_origin + Vector2(x, y), ang)
	_oval(side, off, r, 2.6, Color(0.96, 0.94, 0.86, 0.32))
	var w := absf(sin(Time.get_ticks_msec() / 23.0)) * r
	draw_rect(Rect2(side - w, off - 1.0, w * 2.0, 2.0), Color(0.24, 0.14, 0.07, 0.75))


func _text(t: String, x: float, y: float, size: int, alpha: float) -> void:
	var at := Vector2(x - 180.0, y)
	draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 360, size, 5, Color(0.055, 0.11, 0.165, 0.85 * alpha))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_CENTER, 360, size, Color(1, 1, 1, alpha))


# ---- An open map, for missions that use open_sim.gd

var thumbs: Array = [[], []]   ## where each thumb came down and where it is now: moving, turning

var _loaded := ""       ## the folder with the map that is loaded now

func _in_space(s: Sim) -> bool:
	return s is SpaceSim and not (s as SpaceSim).air


func _draw_open(s: OpenSim, now: float) -> void:
	var shake := _origin
	var cam := s.mission.start - Vector2(180.0, sim.height * 0.32) if title else s.cam
	if s.ground != _loaded:
		_loaded = s.ground
		art.load_ground(_loaded)
	_origin = shake - cam
	_plain()
	draw_rect(Rect2(cam - Vector2(20, 20), Vector2(W + 40.0, s.height + 40.0)), Color("0b1220") if _in_space(s) else Color("2c7d96") if s.ground.ends_with("islands") else Color("50616d"))
	var side := roundi(s.mission.open.x / TILE)
	for i in art.ground.size():
		var at := Vector2(i % side, i / side) * TILE
		if at.x < cam.x + W + 10.0 and at.x + TILE > cam.x - 10.0 and at.y < cam.y + s.height + 10.0 and at.y + TILE > cam.y - 10.0:
			draw_texture_rect(art.ground[i], Rect2(at, Vector2(TILE + 0.6, TILE + 0.6)), false, s.light())
	if title:
		_origin = shake
		if not _in_space(s):
			_shadow(s.mission.plane, s.p.x, s.p.y, 0.0, 1.0, Color(0.05, 0.1, 0.12, 0.28))
		_draw_player()
		_draw_sides()
		return
	# Outside the map is darker, so the edge is easy to see before the plane stops at it
	var size := s.mission.open
	var haze := Color(0.04, 0.1, 0.17, 0.45)
	draw_rect(Rect2(-400, -400, size.x + 800.0, 400), haze)
	draw_rect(Rect2(-400, size.y, size.x + 800.0, 400), haze)
	draw_rect(Rect2(-400, 0, 400, size.y), haze)
	draw_rect(Rect2(size.x, 0, 400, size.y), haze)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.6), false, 3.0)
	for k in s.crews:
		_draw_open_crew(s, k, now)
	for w in s.squads:
		if w.wreck and s.mission.rules != "giant" and not _in_space(s):
			_put("wreck", w.x, w.y, 0.0, 1.6, 1.6)
	match s.mission.rules:
		"bases": _draw_home(s, now)
		"giant": _draw_giant(s, now)
		"training": _draw_training(s, now)
		"contact": _draw_station(s, now)
		"moon": _draw_convoy(s, now)
		"team": _draw_team(s, now)
	if s is SpaceSim:
		_draw_rocks(s)
	for f in s.foes:
		if f.ground:
			_draw_base_part(s, f, now)
	var dark := Color(0.05, 0.1, 0.12, 0.28)
	for f in s.foes:
		if not f.ground and not _in_space(s):
			_shadow(_skin(f), f.x, f.y, f.ang, 0.9, dark)
	if s.dead_for == 0.0 and not _in_space(s):
		_shadow(s.mission.plane, s.p.x, s.p.y, s.p.aim, 1.0, dark, s.mission.altitude)
	for d in s.drops:
		_put(d.kind, d.x, d.y, sin(d.age * 3.0) * 0.15, 1.1, 1.1)
	for f in s.foes:
		if f.ground:
			continue
		if f.type == "lancer" and f.volleys == 1:
			_plain()
			var from := Vector2(f.x, f.y)
			draw_line(from, from + Vector2.UP.rotated(f.look) * 380.0, Color(RED, 0.35 + 0.3 * sin(now * 22.0)), 5.0, true)
		_put(_skin(f), f.x, f.y, f.ang)
		_flash(f, f.ang, 1.0, 0.7)
		if f.type == "shade":
			_plain()
			var front: float = f.ang - PI / 2.0
			var glow := 0.95 if f.near else 0.6
			f.near = false
			draw_arc(Vector2(f.x, f.y), 32.0, front - 1.05, front + 1.05, 28, Color(0.82, 1.0, 0.42, glow), 4.5, true)
			draw_arc(Vector2(f.x, f.y), 37.0, front - 0.9, front + 0.9, 28, Color(0.82, 1.0, 0.42, glow * 0.45), 3.0, true)
		if f.type == "hive":
			_plain()
			draw_style_box(_bar_back, Rect2(f.x - 32, f.y + 52, 64, 8))
			draw_style_box(_bar, Rect2(f.x - 30, f.y + 54, maxf(4.0, 60.0 * f.hp / f.max_hp), 4))
	_plain()
	for b in s.shots:
		draw_line(Vector2(b.x, b.y), Vector2(b.x - b.vx * 0.02, b.y - b.vy * 0.02), Color("ffe9a0"), 3.0)
	var bank := s.p.bank
	s.p.bank = 0.0
	_draw_open_player(s, bank)
	s.p.bank = bank
	if s.mission.rules == "giant":
		_draw_giant_beam(s, now)
	if s is SpaceSim:
		_draw_abilities(s, now)
	_draw_towers(s, cam)
	if s.mission.rules == "bases":
		_draw_strikes(s)
	_plain()
	for e in s.fx:
		if e.kind != "text":
			_draw_fx(e)
	for b in s.fire:
		_put("bullet", b.x, b.y, 0.0, 1.0, 1.0, Color("ffb03a") if b.at_bombers else Color.WHITE, false)
	# From here on, places are measured on the screen
	_origin = shake
	_plain()
	for e in s.fx:
		if e.kind == "text":
			var there := Vector2(e.x, e.y)
			e.x -= cam.x
			e.y -= cam.y
			_draw_fx(e)
			e.x = there.x
			e.y = there.y
	if s.mission.rules in ["bases", "contact"]:
		_draw_base_bars(s)
	_draw_arrows(s, cam, now)
	_draw_thumbs(s)
	_draw_open_button(s, now)
	if s.mission.rules == "team" and s.falling > 0.0:   # white in the middle of the dive
		_plain()
		var half: float = s.FALL / 2.0
		draw_rect(Rect2(0, 0, W, s.height), Color(0.93, 0.97, 1.0, clampf(1.35 - absf(s.falling - half) / half * 1.35, 0.0, 1.0)))
	_draw_sides()


func _draw_open_player(s: OpenSim, bank: float) -> void:
	var p := s.p
	if (s.dead_for > 0.0 and s.failed == "") or (p.safe > 0.0 and floori(p.safe * 12.0) % 2 != 0 and s.time > 1.6):
		return
	var way := ((s as SpaceSim).thrust * 160.0 if _in_space(s) else s.speed).rotated(-p.aim)   # a flame points away from where it is pushed
	draw_set_transform(_origin + Vector2(p.x, p.y), p.aim)
	if way.y < -30.0:
		for side: float in [-1.0, 1.0]:
			_oval(side * 6.0, 33.0 - way.y * 0.03, 3.0, 5.0 - way.y * 0.045, Color("7fd4ff", 0.8))
	if absf(way.x) > 40.0:
		_oval(-signf(way.x) * 34.0, 4.0, absf(way.x) * 0.06, 3.0, Color("7fd4ff", 0.7))
	_put(s.ship, p.x, p.y, p.aim + bank * 0.1, 1.0 - absf(bank) * 0.16, 1.0)
	if p.muzzle > 0.0:
		_plain()
		var tip := Vector2(p.x, p.y) + Vector2(0, -32).rotated(p.aim)
		_oval(tip.x, tip.y, 5, 5, Color("fff3b8"))


func _draw_open_crew(s: OpenSim, k: OpenSim.Crew, now: float) -> void:
	if k.left > 6.0:
		return
	var up := minf(1.0, k.left)
	var at := Vector2(k.x, k.y - k.left * k.left * 45.0)
	_shadow("cv22", at.x, at.y, 0.0, 1.0, Color(0.05, 0.1, 0.12, 0.3), 0.1 + up)
	_put("cv22", at.x, at.y, 0.0, 1.0 + 0.12 * up, 1.0 + 0.12 * up)
	if k.flash > 0.0:
		var t: Texture2D = art.flashes.cv22
		draw_set_transform(_origin + at, 0.0, Vector2.ONE / Art.SCALE)
		draw_texture(t, -t.get_size() / 2.0, Color(1, 1, 1, 0.7))
	for side: float in [-41.4, 41.4]:
		_rotor(at.x + side, at.y - 12.0, 24.0)
	if k.fed:
		return
	for i in 3:   # people running to the door
		var t := fmod(now * 0.32 + i / 3.0, 1.0) if k.film > 0.0 else 0.0
		_put("soldier", lerpf(k.x + 62.0, k.x + 12.0, t), lerpf(k.y + 34.0 + i * 13.0, k.y + 22.0, t), 0.0, 1.25, 1.25)
	_plain()
	var here := Vector2(k.x, k.y)
	var near := here.distance_to(Vector2(s.p.x, s.p.y)) < OpenSim.HOVER
	draw_arc(here, OpenSim.HOVER, 0, TAU, 80, Color("9fe07a", 0.9) if near else Color(1, 1, 1, 0.6), 2.5, true)
	if k.film > 0.0:
		draw_arc(here, OpenSim.HOVER, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, k.film), 80, Color("9fe07a"), 7.0, true)
	if k.hp < OpenSim.CREW_HP:
		draw_style_box(_bar_back, Rect2(k.x - 27, k.y - 54, 54, 8))
		draw_style_box(_bar_good if k.hp > 5 else _bar, Rect2(k.x - 25, k.y - 52, maxf(3.0, 50.0 * k.hp / OpenSim.CREW_HP), 4))


## Yellow arrows at the edge of the screen point to the crews, and small red ones to enemies close by.
func _draw_arrows(s: Variant, cam: Vector2, now: float) -> void:
	if s.dead_for > 0.0 or s.won_for > 0.0:
		return
	var low := 32.0 if s.mission.rules in ["bases", "contact"] else 0.0
	var area := Rect2(26, bar_y + 92.0 + low, W - 52.0, s.height - bar_y - 256.0 - low)   # below the hints, above the thumbs
	var middle := area.get_center()
	var point := func(at: Vector2, size: float, col: Color) -> void:
		var to := at - cam - middle
		if Rect2(0, bar_y, W, s.height - bar_y - 100.0).has_point(at - cam):
			return
		var k := minf(area.size.x / 2.0 / maxf(0.01, absf(to.x)), area.size.y / 2.0 / maxf(0.01, absf(to.y)))
		var tip := middle + to * k
		var way := to.normalized()
		var wing := way.orthogonal() * size * 0.75
		var shape := PackedVector2Array([tip + way * size * 0.7, tip - way * size * 0.6 + wing, tip - way * size * 0.6 - wing])
		draw_colored_polygon(shape, col)
		shape.append(shape[0])
		draw_polyline(shape, Color("14283c"), 2.0, true)
	for f in s.foes:
		if f.ground:
			if f.type not in ["engine", "node"] and not (f.type == "core" and s.shielded()):
				point.call(Vector2(f.x, f.y), 22.0, Color("ffd257"))
		elif Vector2(f.x, f.y).distance_to(Vector2(s.p.x, s.p.y)) < 620.0:
			point.call(Vector2(f.x, f.y), 11.0, RED)
	if s.mission.rules == "training":
		var c: Dictionary = s.course()
		if c.is_empty():
			point.call(s.mission.home, 24.0, Color("ffd257"))
		elif s.gate_at < c.gates.size():
			point.call(c.gates[s.gate_at], 22.0 + 2.0 * sin(now * 5.0), Color("ffd257"))
	elif s.mission.rules == "giant" or s.mission.rules == "team" and _in_space(s):
		var seen: bool = Rect2(0, bar_y, W, s.height - bar_y).grow(150.0).has_point(s.at - cam)
		if not seen:
			point.call(s.at, 22.0, Color("ffd257"))
	elif s.mission.rules == "moon":
		for h in s.haulers:
			if h.hp > 0 and not h.home and h.way > 0.0:
				point.call(Vector2(h.x, h.y), 19.0, Color("6fb7ff"))
	elif s.mission.home != Vector2.ZERO:
		point.call(s.mission.home, 24.0 if s.alarm > 0.0 else 19.0, RED if s.alarm > 0.0 and fmod(now, 0.4) < 0.25 else Color("6fb7ff"))
	for k in s.crews:
		if not k.fed:
			point.call(Vector2(k.x, k.y), 22.0 + 2.0 * sin(now * 5.0), Color("ffd257"))


## A gun, a stronghold, an engine or a core. It glows before it fires.
func _draw_base_part(s: Variant, f: Sim.Foe, now: float) -> void:
	var here := Vector2(f.x, f.y)
	var lean: float = f.ang if f.type in ["engine", "node"] else f.look if f.type == "blocker" else 0.0
	var big := 1.45 if f.type == "lander" and f.i == 3 else 1.0
	_put(f.type, f.x, f.y, lean, big, big)
	_flash(f, lean, big, 0.6)
	if f.type == "fort":
		_put("fort_gun", f.x, f.y, f.look)
	elif f.type == "turret":
		_put("fort_gun", f.x, f.y, f.look, 0.72, 0.72)
	_plain()
	if f.known > 0.0:
		var tip := here + (Vector2.UP.rotated(f.look) * f.r * 0.8 if f.type in ["fort", "turret"] else Vector2.ZERO)
		draw_circle(tip, 7.0 + 9.0 * f.known, Color(1.0, 0.75, 0.3, 0.75 * f.known), true, -1, true)
		draw_arc(here, f.r + 12.0, 0, TAU * f.known, 48, Color("ff8a3a"), 4.0, true)
	if f.type == "core" and s.shielded():
		draw_circle(here, 74.0, Color(0.6, 0.5, 1.0, 0.2), true, -1, true)
		draw_arc(here, 74.0, 0, TAU, 64, Color(0.78, 0.7, 1.0, 0.75 + 0.2 * sin(now * 4.0)), 3.0, true)
	elif f.hp < f.max_hp:
		draw_style_box(_bar_back, Rect2(f.x - 32, f.y + f.r + 14, 64, 8))
		draw_style_box(_bar, Rect2(f.x - 30, f.y + f.r + 16, maxf(4.0, 60.0 * f.hp / f.max_hp), 4))


## The rings, with the next one bright, and the ships to choose from at the end
func _draw_training(s: Variant, now: float) -> void:
	var c: Dictionary = s.course()
	_plain()
	if c.is_empty():
		for i in 3:
			var at: Vector2 = s.parked(i)
			var mine: bool = s.ability == s.ORDER[i] and s.picking > 0.0
			if not mine:
				_put(SpaceSim.SHIPS[s.ORDER[i]].ship, at.x, at.y)
			_plain()
			draw_arc(at, s.PICK, 0, TAU, 56, Color(1, 1, 1, 0.8), 3.0, true)
			if mine:
				draw_arc(at, s.PICK, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, s.picking), 56, Color("9fe07a"), 7.0, true)
			_text(s.LABELS[i], at.x, at.y + 72.0, 19, 1.0)
			_text(["fast", "shield", "drones"][i], at.x, at.y + 90.0, 15, 0.9)
		return
	for i in range(s.gate_at, c.gates.size()):
		var at: Vector2 = c.gates[i]
		var next: bool = i == s.gate_at
		if next:
			draw_circle(at, s.RING, Color(1.0, 0.82, 0.34, 0.14 + 0.06 * sin(now * 5.0)), true, -1, true)
		draw_arc(at, s.RING, 0, TAU, 64, Color("14283c"), 11.0, true)
		draw_arc(at, s.RING, 0, TAU, 64, Color("ffd257") if next else Color(0.62, 0.72, 0.82, 0.75), 7.0, true)
		_text(str(i + 1), at.x, at.y + 9.0, 26, 1.0 if next else 0.6)


func _draw_rocks(s: SpaceSim) -> void:
	for k in s.rocks:
		_put("rock", k.x, k.y, k.ang, k.r / 30.0, k.r / 30.0)
	_plain()


func _draw_abilities(s: SpaceSim, now: float) -> void:
	for m in s.mates:
		_put("mate", m.x, m.y, m.ang)
		if m.mark and m.cool > 0.08:
			_plain()
			draw_line(Vector2(m.x, m.y), Vector2(m.mark.x, m.mark.y), Color("ffd257", 0.8), 2.5, true)
	_plain()
	var here := Vector2(s.p.x, s.p.y)
	if s.shield > 0.0:
		var on := 1.0 if s.shield > 0.8 else 0.5 + 0.5 * sin(now * 24.0)   # it flickers just before it ends
		draw_circle(here, 50.0, Color(0.5, 0.85, 1.0, 0.22 * on), true, -1, true)
		draw_arc(here, 50.0, 0, TAU, 64, Color(0.7, 0.93, 1.0, 0.95 * on), 3.5, true)
	if s.boost > 0.0:
		for i in 5:
			var side := s.speed.normalized().orthogonal() * (i - 2) * 11.0
			draw_line(here + side - s.speed * 0.07, here + side - s.speed * (0.16 + 0.03 * (i % 3)), Color(0.7, 0.93, 1.0, 0.7 * s.boost), 2.5, true)


## The repair crews around the station, and how the station itself is doing
func _draw_station(s: Variant, now: float) -> void:
	var at: Vector2 = s.mission.home
	_plain()
	for x: float in [-110.0, 0.0, 110.0]:
		draw_circle(at + Vector2(x, 0), 26.0, Color("dfe5ea"), true, -1, true)
		draw_circle(at + Vector2(x, 0), 17.0, Color("2563a8"), true, -1, true)
		draw_circle(at + Vector2(x - 5.0, -5.0), 5.0, Color(1, 1, 1, 0.7), true, -1, true)
	if s.station_flash > 0.0:
		draw_rect(Rect2(at - Vector2(182, 62), Vector2(364, 124)), Color(1, 1, 1, 0.35))
	if s.alarm > 0.0:
		draw_rect(Rect2(at - Vector2(196, 76), Vector2(392, 152)), Color(RED, 0.55 + 0.35 * sin(now * 9.0)), false, 4.0)
	for i in s.pods.size():
		var k: Variant = s.pods[i]
		if k.hp <= 0:
			continue
		draw_line(Vector2(k.x, k.y), at + Vector2(130.0 * signf(k.x - at.x), 40.0 * signf(k.y - at.y)), Color(1, 1, 1, 0.35), 2.0, true)
		_put("pod", k.x, k.y + sin(now * 1.4 + i) * 3.0, sin(now + i) * 0.08, 1.0, 1.0, Color.WHITE if k.flash <= 0.0 else Color(2, 2, 2))
		_plain()
		if k.hp < s.POD_HP:
			draw_style_box(_bar_back, Rect2(k.x - 24, k.y + 20, 48, 8))
			draw_style_box(_bar_good if k.hp > 3 else _bar, Rect2(k.x - 22, k.y + 22, maxf(3.0, 44.0 * k.hp / s.POD_HP), 4))


## The Moon base, the ring where the blockade flies, and the supply ships
func _draw_convoy(s: Variant, now: float) -> void:
	_plain()
	var c: Vector2 = s.moon()
	for i in 72:
		if i % 2 == 0:
			draw_arc(c, s.RING, i * TAU / 72.0, (i + 1) * TAU / 72.0, 4, Color(1, 1, 1, 0.14), 2.0, true)
	for i in 3:   # rings that close in show the pull
		var q := fmod(now * 0.22 + i / 3.0, 1.0)
		draw_arc(c, lerpf(s.MOON + 150.0, s.MOON + 6.0, q), 0, TAU, 96, Color(0.75, 0.85, 1.0, 0.24 * sin(q * PI)), 2.0, true)
	_put("moonbase", c.x, c.y - s.MOON + 26.0)
	for h in s.haulers:
		if h.home or h.hp <= 0 or h.way <= 0.0:
			continue
		var small: float = 1.0 - 0.5 * clampf((h.way - 0.9) / 0.1, 0.0, 1.0)
		_plain()
		draw_set_transform(_origin + Vector2(h.x, h.y), h.ang)
		for x: float in [-14.0, 0.0, 14.0]:
			_oval(x * small, 54.0 * small, 3.5, 9.0 + 2.0 * sin(now * 20.0 + x), Color("7fd4ff", 0.8))
		_put("hauler", h.x, h.y, h.ang, small, small, Color.WHITE if h.flash <= 0.0 else Color(2, 2, 2))
		_plain()
		if h.hp < s.HAULER_HP:
			draw_style_box(_bar_back, Rect2(h.x - 27, h.y - 66, 54, 8))
			draw_style_box(_bar_good if h.hp > 7 else _bar, Rect2(h.x - 25, h.y - 64, maxf(3.0, 50.0 * h.hp / s.HAULER_HP), 4))


## The mothership and the Space Force ships, or the infantry squads on the ground
func _draw_team(s: Variant, now: float) -> void:
	if s.air:
		for i in 4:
			var free: bool = i in s.freed_squads
			if i == 3 and s.supplied < s.NODES + 4:
				continue
			for k in 5:
				var at: Vector2 = s.SQUADS[i] + Vector2(-58.0 + k * 29.0, 22.0 + (k % 2) * 8.0)
				if free:   # out of the trench and waving
					at += Vector2(0, 26.0 - absf(sin(now * 5.0 + k)) * 8.0)
				_put("soldier", at.x, at.y, 0.0, 1.3, 1.3)
			_plain()
			if not free:
				draw_arc(s.SQUADS[i] + Vector2(0, 24), 84.0, 0, TAU, 56, Color(1, 1, 1, 0.5 + 0.3 * sin(now * 4.0)), 2.5, true)
		return
	if s.falling <= 0.0:
		_put("mothership", s.at.x, s.at.y, s.ang, 1.0, 1.0, Color(0.6, 0.6, 0.65) if s.core_open else Color.WHITE)
	for f: Dictionary in s.friends:
		_plain()
		draw_set_transform(_origin + f.at, f.ang)
		for x: float in [-30.0, 30.0]:
			_oval(x, 90.0, 5.0, 11.0 + 2.0 * sin(now * 18.0 + x), Color("7fd4ff", 0.8))
		_put("frigate", f.at.x, f.at.y, f.ang)
	_plain()
	for b: Dictionary in s.beams:
		var way: Vector2 = (b.to - b.from).normalized()
		draw_line(b.from + way * 80.0, b.to, Color(0.5, 0.8, 1.0, 1.0 - b.age * 4.0), 7.0, true)
		draw_line(b.from + way * 80.0, b.to, Color(1, 1, 1, 1.0 - b.age * 4.0), 2.5, true)


## Towers rise toward you, so their roofs lean away from the middle of the screen.
func _draw_towers(s: OpenSim, cam: Vector2) -> void:
	_plain()
	var middle := cam + Vector2(W / 2.0, s.height * 0.44)
	for i in s.towers.size():
		var t := s.towers[i]
		if not t.grow(90.0).intersects(Rect2(cam, Vector2(W, s.height))):
			continue
		var lean := ((t.get_center() - middle) * 0.13).limit_length(46.0)
		var roof := Rect2(t.position + lean - t.size * 0.03, t.size * 1.06)
		draw_colored_polygon(PackedVector2Array([Vector2(t.end.x, t.position.y), t.end, Vector2(t.position.x, t.end.y), Vector2(t.position.x + 26.0, t.end.y + 40.0), t.end + Vector2(26, 40), Vector2(t.end.x + 26.0, t.position.y + 40.0)]), Color(0.05, 0.08, 0.13, 0.3))
		var wall: Color = [Color("5f7488"), Color("8a6a58"), Color("6d7f78"), Color("76708a")][i % 4]
		var a := [t.position, Vector2(t.end.x, t.position.y), t.end, Vector2(t.position.x, t.end.y)]
		var b := [roof.position, Vector2(roof.end.x, roof.position.y), roof.end, Vector2(roof.position.x, roof.end.y)]
		for k in 4:
			var n := (k + 1) % 4
			var out := Vector2([0, 1, 0, -1][k], [-1, 0, 1, 0][k])
			if out.dot(lean) >= -0.5:   # this side faces away
				continue
			var tone := wall.darkened(0.12 if k in [0, 3] else 0.38)
			draw_colored_polygon(PackedVector2Array([a[k], a[n], b[n], b[k]]), tone)
			for row in 4:
				var q := (row + 0.6) / 4.4
				draw_line(a[k].lerp(b[k], q).lerp(a[n].lerp(b[n], q), 0.06), a[n].lerp(b[n], q).lerp(a[k].lerp(b[k], q), 0.06), Color(0.85, 0.93, 1.0, 0.4), 1.5, true)
		draw_rect(roof, wall.lightened(0.3))
		draw_rect(roof.grow(-5.0), wall.lightened(0.12))
		draw_rect(roof, Color("1d2a36"), false, 2.0)
		var unit := Rect2(roof.position + roof.size * 0.2, roof.size * Vector2(0.3, 0.24))
		draw_rect(Rect2(unit.position + Vector2(3, 5), unit.size), Color(0, 0, 0, 0.25))
		draw_rect(unit, Color("d5dbe0"))
		if i % 3 == 0:   # a helipad
			var pad := roof.position + roof.size * 0.66
			draw_arc(pad, 14.0, 0, TAU, 32, Color.WHITE, 2.0, true)
			for x: float in [-4.0, 4.0]:
				draw_line(pad + Vector2(x, -6), pad + Vector2(x, 6), Color.WHITE, 2.0)
			draw_line(pad + Vector2(-4, 0), pad + Vector2(4, 0), Color.WHITE, 2.0)


func _draw_home(s: Variant, now: float) -> void:
	var at: Vector2 = s.mission.home
	_put("station", at.x, at.y)
	_plain()
	if s.station_flash > 0.0:
		draw_rect(Rect2(at - Vector2(70, 59), Vector2(140, 118)), Color(1, 1, 1, 0.45))
	if s.alarm > 0.0:
		draw_arc(at, 100.0 + 8.0 * sin(now * 9.0), 0, TAU, 64, Color(RED, 0.8), 4.0, true)


## The satellite's strike: a column of light
func _draw_strikes(s: Variant) -> void:
	_plain()
	for k: Dictionary in s.strikes:
		var on: float = 1.0 - k.age / 1.4
		var wide: float = (90.0 if k.home else 34.0) * on
		draw_rect(Rect2(k.at.x - wide, k.at.y - 1600.0, wide * 2.0, 1600.0), Color(0.6, 0.9, 1.0, 0.4 * on))
		draw_rect(Rect2(k.at.x - wide * 0.4, k.at.y - 1600.0, wide * 0.8, 1600.0), Color(1, 1, 1, 0.8 * on))
		draw_arc(k.at, (400.0 if k.home else 90.0) * minf(1.0, k.age * 2.5), 0, TAU, 80, Color(0.75, 0.95, 1.0, on), 6.0, true)


func _draw_base_bars(s: Variant) -> void:
	draw_style_box(_bar_back, Rect2(10, bar_y - 2.0, W - 20.0, 30))
	for i in 2:
		var part: float = maxf(0.0, s.station / float(s.STATION_HP)) if i == 0 else s.theirs()
		var x := 18.0 if i == 0 else W / 2.0 + 6.0
		draw_string(font, Vector2(x, bar_y + 18.0), ["Ours", "Theirs"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		var from := x + (34.0 if i == 0 else 44.0)
		var room := (W / 2.0 - 6.0 if i == 0 else W - 18.0) - from
		draw_rect(Rect2(from, bar_y + 8.0, room, 10), Color(1, 1, 1, 0.2))
		draw_rect(Rect2(from, bar_y + 8.0, room * minf(1.0, part), 10), Color("9fe07a") if i == 0 else RED)


## Where the button between the thumbs is on the screen
func button_spot() -> Vector2:
	return Vector2(W / 2.0, sim.height - 92.0)


func _draw_open_button(s: OpenSim, now: float) -> void:
	var b := s.button()
	if b.is_empty() or s.dead_for > 0.0 or s.won_for > 0.0:
		return
	var at := button_spot()
	if b.ready:
		draw_circle(at, 40.0 + 2.0 * sin(now * 6.0), RED, true, -1, true)
		draw_arc(at, 41.0, 0, TAU, 56, Color.WHITE, 3.0, true)
		var lines: PackedStringArray = b.text.split("\n")
		for i in lines.size():
			_text(lines[i], at.x, at.y + 6.0 + (i - (lines.size() - 1) / 2.0) * 18.0, 17, 1.0)
	else:
		draw_circle(at, 30.0, Color("0e1c2a", 0.4), true, -1, true)
		draw_arc(at, 30.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - b.left / b.full), 48, Color(0.6, 0.9, 1.0, 0.9), 4.0, true)
		_text("%d" % ceili(b.left), at.x, at.y + 6.0, 17, 0.9)


func _draw_giant(s: Variant, now: float) -> void:
	var fall: float = clampf(s.won_for / 1.6, 0.0, 1.0)
	_shadow("giant", s.at.x, s.at.y, s.ang, 1.0, Color(0.05, 0.1, 0.2, 0.3), 0.4 if s.core_open else 1.5)
	_put("giant", s.at.x, s.at.y, s.ang, 1.0, 1.0, Color(0.45, 0.43, 0.5) if s.core_open else Color.WHITE)
	_plain()
	if s.won_for > 1.2:   # the wreck calls home
		var on := minf(1.0, (s.won_for - 1.2) * 1.5)
		var beat := 0.7 + 0.3 * sin(now * 14.0)
		for k: Array in [[26.0, 0.25], [12.0, 0.5], [4.0, 1.0]]:
			draw_rect(Rect2(s.at.x - k[0] * on, s.at.y - 1400.0, k[0] * 2.0 * on, 1400.0), Color(0.45, 1.0, 0.88, k[1] * beat))
		for i in 3:
			var ring := fmod(now * 0.8 + i / 3.0, 1.0)
			draw_arc(s.at, 20.0 + 150.0 * ring, 0, TAU, 64, Color(0.45, 1.0, 0.88, 1.0 - ring), 4.0, true)
	elif fall > 0.0:
		draw_circle(s.at, 60.0 * fall, Color(1, 1, 1, 0.5), true, -1, true)


func _draw_giant_beam(s: Variant, now: float) -> void:
	if s.beam_left <= 0.0:
		return
	_plain()
	var way := Vector2.from_angle(s.beam)
	var from: Vector2 = s.at + way * 172.0
	var to: Vector2 = s.at + way * s.BEAM
	if s.sweeping():
		draw_line(from, to, Color(1.0, 0.45, 0.2, 0.45), 30.0, true)
		draw_line(from, to, Color(1.0, 0.75, 0.4, 0.9), 14.0, true)
		draw_line(from, to, Color.WHITE, 5.0, true)
		draw_circle(from, 17.0, Color(1, 0.9, 0.7), true, -1, true)
	else:
		draw_line(from, to, Color(RED, 0.4 + 0.3 * sin(now * 22.0)), 5.0, true)
	# Arrowheads show which way it turns
	for i in 3:
		var a: float = s.beam + s.beam_way * (0.16 + 0.1 * i)
		var tip: Vector2 = s.at + Vector2.from_angle(a) * 330.0
		var along: Vector2 = Vector2.from_angle(a).orthogonal() * -s.beam_way
		if along.dot(Vector2.from_angle(a + 0.1 * s.beam_way) - Vector2.from_angle(a)) < 0.0:
			along = -along
		var side := along.orthogonal() * 13.0
		draw_polyline(PackedVector2Array([tip - along * 11.0 + side, tip, tip - along * 11.0 - side]), Color(RED, 0.95 - 0.22 * i), 5.0, true)


## Both sticks. Until a thumb comes down, a faint one shows where it can go.
func _draw_thumbs(s: OpenSim) -> void:
	if s.dead_for > 0.0 or s.won_for > 0.0:
		return
	for i in 2:
		var on: bool = not thumbs[i].is_empty()
		var from: Vector2 = thumbs[i][0] if on else Vector2(78.0 if i == 0 else W - 78.0, s.height - 92.0)
		var at: Vector2 = thumbs[i][1] if on else from
		draw_circle(from, 48.0, Color("0e1c2a", 0.32 if on else 0.2))
		draw_arc(from, 48.0, 0, TAU, 56, Color(1, 1, 1, 0.75 if on else 0.45), 2.5, true)
		if on:
			draw_circle(at, 21.0, Color(1, 1, 1, 0.8), true, -1, true)
		else:
			_text(["MOVE", "TURN"][i], from.x, from.y + 6.0, 16, 0.8)


# ---- Layers, from the ground up

func _draw_ground() -> void:
	var loop := sim.mission.ground_loop
	var i := floori((sim.scroll - 8.0) / TILE)
	while i * TILE < sim.scroll + sim.height + 8.0:
		var pic := maxi(i, 0)
		if pic > loop.y:
			pic = loop.x + (pic - loop.x) % (loop.y - loop.x + 1)
		draw_texture_rect(art.ground[pic], Rect2(-4, sim.height - ((i + 1) * TILE - sim.scroll), W + 8.0, TILE + 0.6), false, sim.light())
		i += 1


## The two sides of the air corridor. The land outside it is darker.
func _draw_corridor() -> void:
	var half := sim.mission.corridor
	if half == 0.0 or title:
		return
	_plain()
	var out := sim.p.outside > 0.0
	var shade := Color(0.16, 0.03, 0.03, 0.42) if out else Color(0.02, 0.06, 0.12, 0.36)
	var step := 20.0
	var y: float = fmod(sim.scroll, step) - step
	while y < sim.height + step:
		var a := sim.corridor(y)
		var b := sim.corridor(y + step)
		for side: float in [-1.0, 1.0]:
			var edge := -12.0 if side < 0.0 else W + 12.0
			draw_colored_polygon(PackedVector2Array([Vector2(edge, y), Vector2(a + side * half, y), Vector2(b + side * half, y + step), Vector2(edge, y + step)]), shade)
			if posmod(roundi((sim.scroll - y) / step), 2) == 0:
				draw_line(Vector2(a + side * half, y), Vector2(b + side * half, y + step), RED if out else Color(1, 1, 1, 0.8), 3.0, true)
		y += step


func _draw_homes() -> void:
	for e in sim.extras:
		if e.kind == "homes":
			_put("homes", e.x, e.y)
			_plain()
			draw_arc(Vector2(e.x, e.y), 45.0, 0, TAU, 48, Color("5aa9ff"), 2.5, true)


## The map grid over the ground, with a name in the corner of every square
func _draw_grid() -> void:
	if not sim.mission.grid or title:
		return
	_plain()
	var c := Sim.CELL
	var line := Color(1, 1, 1, 0.38)
	for i in range(1, 4):
		draw_line(Vector2(i * c, -20), Vector2(i * c, sim.height + 20), line, 1.5)
	var y := fposmod(sim.scroll, c) - c
	while y < sim.height + 20.0:
		draw_line(Vector2(-14, y), Vector2(W + 14, y), line, 1.5)
		for i in 4:
			_text(sim.square(i * c + 10.0, y + c * 0.5), i * c + 21.0, y + 19.0, 15, 0.85)
		y += c
	for e in sim.extras:
		if e.kind == "riders":
			for q: Vector2 in [Vector2(-18, 8), Vector2(0, -12), Vector2(18, 10)]:
				_put("rider", e.x + q.x, e.y + q.y)
			_plain()
			draw_arc(Vector2(e.x, e.y), 38.0, 0, TAU, 48, Color("5aa9ff"), 2.5, true)


## What the ground team asks for, how long they can hold, and the target once it is confirmed
func _draw_call(now: float) -> void:
	if not sim.mission.grid or title or sim.dead_for > 0.0 or sim.won_for > 0.0:
		return
	_plain()
	var goal := sim.called()
	var box := Rect2(96, bar_y, 168, 46)
	draw_rect(box, Color("14283c", 0.92))
	draw_rect(box, Color(1, 1, 1, 0.5), false, 1.5)
	if goal == null:
		_text("Stand by", 180.0, bar_y + 29.0, 20, 1.0)
		return
	var sure := goal.known >= 1.0
	_text(("Cleared: %s" if sure else "Target: %s") % sim.square(goal.x, goal.y), 180.0, bar_y + 25.0, 22, 1.0)
	var k := clampf(goal.left / goal.full, 0.0, 1.0)
	var col := RED if k < 0.3 else Color("ffd257") if k < 0.6 else Color("9fe07a")
	draw_rect(Rect2(108, bar_y + 34.0, 144, 5), Color(1, 1, 1, 0.2))
	draw_rect(Rect2(108, bar_y + 34.0, 144 * k, 5), col if k > 0.3 or fmod(now * 4.0, 1.0) < 0.6 else Color.WHITE)
	if sure:
		draw_arc(Vector2(goal.x, goal.y), 41.0, 0, TAU, 48, Color("9fe07a"), 4.0, true)


func _draw_drones() -> void:
	if title:
		return
	for d in sim.fleet:
		_shadow("drone", d.x, d.y, d.ang, 0.9, Color(0.063, 0.094, 0.059, 0.28))
		if d.mark:
			_plain()
			draw_dashed_line(Vector2(d.x, d.y), Vector2(d.mark.x, d.mark.y), Color("5aa9ff", 0.7), 2.0, 8.0)
		_put("drone", d.x, d.y, d.ang, 1.0, 1.0, Color.WHITE if d.wait <= 0.0 or d.mark else Color(0.75, 0.75, 0.75))


## The time left before a launcher or an enemy tank fires
func _draw_timers(now: float) -> void:
	if title:
		return
	_plain()
	for f in sim.foes:
		if f.type in ["scud", "t72", "spg", "technical"] and f.y > 0.0:
			var k := clampf(f.left / f.full, 0.0, 1.0)
			var col := RED if k < 0.3 else Color("ffd257") if k < 0.6 else Color("9fe07a")
			draw_arc(Vector2(f.x, f.y), 44.0, 0, TAU, 48, Color(0.05, 0.1, 0.15, 0.35), 6.0, true)
			draw_arc(Vector2(f.x, f.y), 44.0, -PI / 2.0, -PI / 2.0 + TAU * k, 48, col, 6.0 if k < 0.3 and fmod(now * 4.0, 1.0) < 0.5 else 4.0, true)


## A plane that nobody has identified yet
func _draw_contact(f: Sim.Foe) -> void:
	_plain()
	var c := Vector2(f.x, f.y)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -20), c + Vector2(20, 0), c + Vector2(0, 20), c + Vector2(-20, 0)]), Color(0.08, 0.16, 0.24, 0.85))
	draw_polyline(PackedVector2Array([c + Vector2(0, -20), c + Vector2(20, 0), c + Vector2(0, 20), c + Vector2(-20, 0), c + Vector2(0, -20)]), Color.WHITE, 2.5, true)
	_text("?", f.x, f.y + 7.0, 20, 1.0)
	if f.known > 0.0:
		draw_arc(c, 27.0, -PI / 2.0, -PI / 2.0 + TAU * f.known, 40, Color("ffd257"), 4.0, true)


func _draw_troopers(now: float) -> void:
	for e in sim.extras:
		if e.kind == "jump":
			_shadow("c130", e.x, e.y, 0.0, 0.82, Color(0.063, 0.094, 0.059, 0.3))
			_put("c130", e.x, e.y)
			_propellers("c130", e.x, e.y, 0.0)
		elif e.kind == "trooper":
			var k := 1.0 - 0.13 * e.age
			_put("chute", e.x, e.y, sin(now * 2.0 + e.x) * 0.1, k, k, Color(1, 1, 1, minf(1.0, 5.0 - e.age)))


## The box to hold behind the tanker, with a ring that fills like the tank
func _draw_tanker() -> void:
	for e in sim.extras:
		if e.kind != "tanker":
			continue
		_shadow("kc135", e.x, e.y, 0.0, 0.82, Color(0.063, 0.094, 0.059, 0.25), 1.6)
		_put("kc135", e.x, e.y)
		if e.film < 1.0 and not title:
			_plain()
			var c := Vector2(e.x, e.y + Sim.TANKER_BACK)
			var near := c.distance_to(Vector2(sim.p.x, sim.p.y)) < 26.0
			draw_arc(c, 60.0, 0, TAU, 56, Color(1, 1, 1, 0.45), 2.0, true)
			draw_arc(c, 60.0, -PI / 2.0, -PI / 2.0 + TAU * e.film, 56, Color("9fe07a"), 6.0, true)
			for side: float in [-1.0, 1.0]:
				draw_line(c + Vector2(side * 26.0, -14), c + Vector2(side * 26.0, 14), Color("9fe07a") if near else Color.WHITE, 3.0)


## The dark desert, with a clear circle where the night camera looks
func _draw_night() -> void:
	if not sim.mission.night_view or title:
		return
	_plain()
	var c := sim.bomb_mark()
	var r := 86.0
	draw_circle(c, r, Color(0.35, 1.0, 0.5, 0.1))
	draw_arc(c, r + 700.0, 0, TAU, 96, Color(0.01, 0.03, 0.07, 0.93), 1400.0)
	draw_arc(c, r, 0, TAU, 72, Color("9fe07a"), 2.0, true)
	for s in sim.shells:
		_draw_shell(s)


## Fog hides what is under it. Planes keep their lights on, and it thins out around you.
func _draw_fog(now: float) -> void:
	var banks := sim.extras.filter(func(e: Sim.Extra) -> bool: return e.kind == "fog")
	if banks.is_empty():
		return
	for e: Sim.Extra in banks:
		var gap := Vector2(e.x - sim.p.x, (e.y - sim.p.y) * 1.4).length()
		_put("cloud", e.x, e.y, 0.0, e.size, e.size, Color(0.93, 0.95, 0.97, 0.93 * clampf(gap / 210.0, 0.3, 1.0)))
	_plain()
	for f in sim.foes:
		if f.ground:
			continue
		var on := fmod(now * 1.6 + f.x0, 1.0) < 0.6
		for side: float in [-1.0, 1.0]:
			var at := Vector2(f.x, f.y) + Vector2(side * f.r * 1.1, 0).rotated(f.ang)
			var col := RED if side < 0.0 else Color("3fbf6a")
			_oval(at.x, at.y, 8, 8, Color(col, 0.3 if on else 0.12))
			_oval(at.x, at.y, 3.4, 3.4, Color(col.lightened(0.25), 1.0 if on else 0.5))


## Arrows under the plane while a MiG is behind it. They turn green when the speed brake is ready.
func _draw_tails(now: float) -> void:
	if not sim.mission.brakes or title or sim.dead_for > 0.0 or not sim.tailed():
		return
	_plain()
	var col := Color("9fe07a") if sim.p.bomb_wait <= 0.0 else RED
	for i in 2:
		var y := sim.p.y + 48.0 + i * 12.0 - fmod(now * 24.0, 12.0)
		draw_polyline([Vector2(sim.p.x - 13, y + 9), Vector2(sim.p.x, y), Vector2(sim.p.x + 13, y + 9)], col, 4.0, true)


func _draw_squads(now: float) -> void:
	for s in sim.squads:
		if s.wreck:
			_put("wreck", s.x, s.y)
			continue
		if s.foe and s.foe.full > 0.0 and not s.free:   # the time left before a tank breaks through
			_plain()
			var k := clampf(s.foe.left / s.foe.full, 0.0, 1.0)
			var col := RED if s.foe.left < 4.0 else Color("ffd257") if s.foe.left < 7.0 else Color("9fe07a")
			draw_circle(Vector2(s.x, s.y + 5), 37.0, Color(0.05, 0.1, 0.15, 0.3))
			draw_arc(Vector2(s.x, s.y + 5), 37.0, -PI / 2.0, -PI / 2.0 + TAU * k, 48, col, 6.0 if s.foe.left < 4.0 and fmod(now * 4.0, 1.0) < 0.5 else 4.0, true)
		for i in 5:
			var bob := sin(now * 14.0 + i * 2.0) * 1.5 if s.free else 0.0
			_put("soldier", s.x + (i - 2) * 11.0, s.y + (i % 2) * 11.0 + bob, 0.0, 1.35, 1.35)


func _draw_strips(now: float) -> void:
	for s in sim.strips:
		_put("runway" if s.runway else "strip", s.x, s.y)
		if not s.used and sim.p.rearm == 0.0:   # arrows that lead the eye to the strip
			_plain()
			for i in 3:
				var y := s.y + 90.0 - i * 70.0 - fmod(now * 40.0, 70.0)
				var c := Color(1, 1, 1, 0.75)
				draw_line(Vector2(s.x - 13, y + 11), Vector2(s.x, y), c, 4.0, true)
				draw_line(Vector2(s.x + 13, y + 11), Vector2(s.x, y), c, 4.0, true)


func _draw_ships() -> void:
	for a in sim.ships:
		_put("ship", a.x, a.y, 0.0, 1.0, 1.0, Color.WHITE if a.hp > 0 else Color(0.55, 0.5, 0.48))
		_white("ship", a.x, a.y, a.flash)
		if a.hp > 0 and a.hp < Sim.SHIP_HP:
			_plain()
			draw_style_box(_bar_back, Rect2(a.x - 26, a.y + 104, 52, 7))
			draw_style_box(_bar_good, Rect2(a.x - 24, a.y + 106, 48.0 * a.hp / Sim.SHIP_HP, 3))
	for t in sim.torpedoes:
		_put("torpedo", t.x, t.y)
	var c := sim.carrier
	if c:
		var turn := c.way * minf(1.0, c.turning) * 1.1
		if c.turning > 0.0:   # the wake shows how hard she is turning
			_plain()
			for i in 8:
				var back := Vector2(-sin(turn), cos(turn)) * (120.0 + i * 11.0)
				_oval(c.x + back.x, c.y + back.y, 20.0 - i, 9.0, Color(0.92, 0.97, 1, 0.3 - i * 0.035))
		_put("carrier", c.x, c.y, turn)


## Rivers with their bridges
func _draw_extras() -> void:
	for e in sim.extras:
		if e.kind == "river":
			_plain()
			var tint := sim.light()
			draw_rect(Rect2(-6, e.y - 40, W + 12.0, 80), Color("6f7a45") * tint)
			draw_rect(Rect2(-6, e.y - 33, W + 12.0, 66), Color("4d7486") * tint)
			draw_rect(Rect2(-6, e.y - 22, W + 12.0, 44), Color("5f8a9b") * tint)
			var t: Texture2D = art.sprites.bridge
			draw_set_transform(_origin + Vector2(e.x, e.y), PI / 2.0, Vector2.ONE / Art.SCALE)
			if e.foe.hp > 0:
				draw_texture(t, -t.get_size() / 2.0, tint)
				if e.foe.flash > 0.0:
					draw_texture(art.flashes.bridge, -t.get_size() / 2.0, Color(1, 1, 1, 0.5))
			else:   # only the two ends are left standing
				var size := t.get_size()
				for side: float in [0.0, 0.7]:
					var part := Rect2(size.x * side, 0, size.x * 0.3, size.y)
					draw_texture_rect_region(t, Rect2(part.position - size / 2.0, part.size), part, tint)


func _draw_friends() -> void:
	for e in sim.extras:
		if e.kind == "friend":
			var bank := e.way * clampf(e.age - e.leave, 0.0, 1.0)
			_put(e.pic, e.x, e.y, bank * 0.5, e.size * (1.0 - absf(bank) * 0.25), e.size)
			_propellers(e.pic, e.x, e.y, bank * 0.5, e.size)


func _draw_bombs() -> void:
	for o in sim.bombs:
		var k := clampf(o.left / o.full, 0.0, 1.0)
		_put("bomb", o.x, o.y + Sim.BOMB_AHEAD * 0.7 * k * k, 0.0, 0.8 + 0.6 * k, 0.8 + 0.6 * k)


## The circle where a bomb would land. It is green when a bomb is ready, and fills up while the next one is loaded.
func _draw_sights() -> void:
	var p := sim.p
	if not sim.mission.bombs or sim.dead_for > 0.0 or sim.won_for > 0.0 or title:
		return
	_plain()
	var c := sim.bomb_mark()
	var green := Color("9fe07a")
	if p.bomb_wait <= 0.0:
		draw_arc(c, Sim.BOMB_REACH, 0, TAU, 48, green, 3.0, true)
		_oval(c.x, c.y, 3.5, 3.5, green)
	else:
		draw_arc(c, Sim.BOMB_REACH, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
		draw_arc(c, Sim.BOMB_REACH, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - p.bomb_wait / sim.mission.bomb_wait), 48, Color(1, 1, 1, 0.8), 3.0, true)


## A line of dots shows where the turrets point
func _draw_turrets() -> void:
	var p := sim.p
	if not sim.mission.turrets or title or sim.dead_for > 0.0:
		return
	_plain()
	var way := Vector2.UP.rotated(p.aim)
	for i in 5:
		var at := Vector2(p.x, p.y) + way * (62.0 + i * 24.0)
		_oval(at.x, at.y, 2.6, 2.6, Color(1, 1, 1, 0.75 - i * 0.12))


func _white(pic: String, x: float, y: float, left: float) -> void:
	if left > 0.0:
		var t: Texture2D = art.flashes[pic]
		draw_set_transform(_origin + Vector2(x, y), 0.0, Vector2.ONE / Art.SCALE)
		draw_texture(t, -t.get_size() / 2.0, Color(1, 1, 1, 0.6))


## Two lines that close in on each other while a torpedo run is held steady
func _draw_aim() -> void:
	var p := sim.p
	if not sim.mission.torpedoes or not sim.action or sim.carrier == null or sim.dead_for > 0.0:
		return
	_plain()
	var ready := p.steady >= 1.0
	var col := Color("9fe07a") if ready else Color(1, 1, 1, 0.75)
	var spread := (1.0 - p.steady) * 70.0
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(p.x + side * 5.0, p.y - 40.0), Vector2(p.x + side * (6.0 + spread), p.y - 330.0), col, 3.0 if ready else 2.0, true)


func _draw_ammo() -> void:
	var p := sim.p
	if sim.mission.ammo == 0 or title:
		return
	_plain()
	if p.rearm > 0.0:   # a ring that fills while the plane is on the strip
		_landing_ring()
	var left := float(p.ammo) / sim.mission.ammo
	var y := sim.height - 52.0
	_text("AMMO", 40.0, y - 6.0, 15, 1.0)
	draw_style_box(_bar_back, Rect2(16, y, 124, 14))
	if p.ammo > 0:
		draw_style_box(_bar if left < 0.3 else _bar_ammo, Rect2(18, y + 2, maxf(6.0, 120.0 * left), 10))


## Radar beams sweeping over the ground. A beam turns red while it is on your plane.
func _draw_beams() -> void:
	for f in sim.foes:
		if f.type != "radar":
			continue
		_plain()
		var here := Vector2(f.x, f.y)
		var on := sim.lit(f, sim.p.x, sim.p.y) and not title
		var col := RED if on else Color("fff0a0")
		draw_arc(here, Sim.RADAR_RANGE, 0, TAU, 72, Color(col, 0.35), 1.5, true)
		var fan := PackedVector2Array([here])
		for i in 13:
			fan.append(here + Vector2.from_angle(f.look + (i / 6.0 - 1.0) * Sim.RADAR_WIDTH) * Sim.RADAR_RANGE)
		draw_colored_polygon(fan, Color(col, 0.5 if on else 0.34))
		draw_line(here, fan[1], Color(col, 0.8), 2.0, true)
		draw_line(here, fan[13], Color(col, 0.8), 2.0, true)


## A target for the cameras, with a ring that fills as it is photographed
func _draw_site(k: Sim.Pocket, now: float) -> void:
	var button := sim.mission.camera == "button"
	if k.y < -20.0:
		if button and not title:   # it is coming, here
			_plain()
			var y := 96.0 + sin(now * 9.0) * 5.0
			for i in 2:
				draw_polyline([Vector2(k.x - 15, y + i * 13.0), Vector2(k.x, y + 11 + i * 13.0), Vector2(k.x + 15, y + i * 13.0)], Color("ffd257"), 5.0, true)
		return
	_put(k.pic, k.x, k.y)
	_plain()
	var here := Vector2(k.x, k.y)
	var reach: float = Sim.PHOTO_REACH[sim.mission.camera] + 8.0
	if k.fed:
		draw_polyline([here + Vector2(-13, 0), here + Vector2(-4, 10), here + Vector2(15, -12)], Color("14283c"), 11.0, true)
		draw_polyline([here + Vector2(-13, 0), here + Vector2(-4, 10), here + Vector2(15, -12)], Color("9fe07a"), 6.0, true)
		return
	draw_arc(here, reach, 0, TAU, 48, Color(1, 1, 1, 0.85), 2.5, true)
	if k.film > 0.0:
		draw_arc(here, reach, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, k.film), 48, Color("9fe07a"), 6.0, true)


## The camera's frame, ahead of the plane. It turns green when a target is inside.
func _draw_frame() -> void:
	if sim.mission.camera != "button" or title or sim.dead_for > 0.0 or sim.won_for > 0.0:
		return
	_plain()
	var c := Vector2(sim.p.x, sim.p.y - Sim.PHOTO_AHEAD)
	var full := sim.pockets.any(func(k: Sim.Pocket) -> bool: return not k.fed and Vector2(k.x, k.y).distance_to(c) < Sim.PHOTO_REACH.button)
	var col := Color(1, 1, 1, 0.4) if sim.p.bomb_wait > 0.0 else Color("9fe07a") if full else Color.WHITE
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := c + q * Vector2(46, 38)
		draw_polyline([at - Vector2(q.x * 16.0, 0), at, at - Vector2(0, q.y * 16.0)], col, 3.5)
	draw_line(c - Vector2(7, 0), c + Vector2(7, 0), col, 2.0)
	draw_line(c - Vector2(0, 7), c + Vector2(0, 7), col, 2.0)


func _gauge(caption: String, y: float, part: float, style: StyleBox) -> void:
	_text(caption, 78.0, y - 6.0, 15, 1.0)
	draw_style_box(_bar_back, Rect2(16, y, 124, 14))
	if part > 0.01:
		draw_style_box(style, Rect2(18, y + 2, maxf(6.0, 120.0 * part), 10))


func _draw_radar_bar() -> void:
	if not sim.mission.radar or title:
		return
	_plain()
	_gauge("RADAR FIX", sim.height - 42.0, sim.p.spotted, _bar if sim.p.in_beam or sim.p.spotted > 0.7 else _bar_ammo)


## Speed and engine heat, with the test speed to hold marked in green
func _draw_test() -> void:
	if not sim.mission.throttle or title:
		return
	_plain()
	var p := sim.p
	_gauge("ENGINE HEAT", sim.height - 38.0, p.heat, _bar if p.heat > 0.7 else _bar_ammo)
	var y := sim.height - 88.0
	_gauge("MACH %.2f" % sim.mach(), y, 0.0, _bar)
	if not sim.test.is_empty():
		var at: float = (sim.test.mach - Sim.MACH_LOW) / Sim.MACH_SPAN
		var half := Sim.BAND / Sim.MACH_SPAN
		draw_rect(Rect2(18.0 + 120.0 * (at - half), y + 1, 240.0 * half, 12), Color("5fb648"))
		if absf(sim.mach() - sim.test.mach) <= Sim.BAND or sim.test.done > 0.0:
			draw_arc(Vector2(p.x, p.y), 66.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(sim.test.done, 0.0, 1.0), 56, Color("9fe07a"), 5.0, true)
			draw_arc(Vector2(p.x, p.y), 66.0, 0, TAU, 56, Color(1, 1, 1, 0.3), 1.5, true)
	draw_rect(Rect2(16.5 + 120.0 * p.speed, y - 3.0, 3.0, 20.0), Color.WHITE)


func _landing_ring() -> void:
	draw_arc(Vector2(sim.p.x, sim.p.y), 40.0, -PI / 2.0, -PI / 2.0 + TAU * sim.p.rearm, 40, Color("9fe07a"), 5.0, true)


## The circle where a load dropped now would land, with a line that shows how far the wind carries it
func _draw_cargo_mark() -> void:
	var p := sim.p
	if title or sim.dead_for > 0.0 or sim.won_for > 0.0:
		return
	_plain()
	if sim.mission.goal == "loads" and p.rearm > 0.0:
		_landing_ring()
	if sim.mission.cargo == "":
		return
	var c := sim.cargo_mark()
	var ready := p.bomb_wait <= 0.0
	var col := Color("9fe07a") if ready else Color(1, 1, 1, 0.55)
	if sim.mission.wind:
		col = Color("1f8a3b") if ready else Color(0.2, 0.28, 0.36, 0.6)   # dark enough to see on snow
		draw_dashed_line(Vector2(p.x, p.y - 34.0), c, Color(col, 0.8), 2.5, 7.0)
	draw_arc(c, 17.0, 0, TAU, 28, col, 3.5, true)
	_oval(c.x, c.y, 3.5, 3.5, col)


func _draw_fuel() -> void:
	if sim.mission.fuel == 0.0 or title:
		return
	_plain()
	var y := sim.height - (92.0 if sim.mission.radar else 52.0)
	_text("FUEL", 40.0, y - 6.0, 15, 1.0)
	draw_style_box(_bar_back, Rect2(16, y, 124, 14))
	# The white mark is what the rest of the flight needs
	var need := minf(1.0, sim.fuel_need())
	draw_style_box(_bar if sim.p.fuel < need + 0.04 else _bar_ammo, Rect2(18, y + 2, maxf(6.0, 120.0 * sim.p.fuel), 10))
	draw_rect(Rect2(17.0 + 120.0 * need, y - 3.0, 3.0, 20.0), Color.WHITE)


## An arrow for the crosswind, longer when it blows harder
func _draw_wind() -> void:
	if sim.mission.wind == 0.0 or title:
		return
	_plain()
	var y := sim.height - 42.0
	_text("WIND", 78.0, y - 16.0, 15, 1.0)
	draw_style_box(_bar_back, Rect2(16, y - 10, 124, 20))
	var tip := 78.0 + sim.gust() * 0.95
	var way := signf(tip - 78.0)
	var white := Color.WHITE
	draw_line(Vector2(78, y), Vector2(tip, y), white, 4.0, true)
	draw_polyline([Vector2(tip - way * 7.0, y - 6), Vector2(tip, y), Vector2(tip - way * 7.0, y + 6)], white, 4.0, true)
	for i in 26:   # snow blowing with it
		var fall := fmod(sim.elapsed * (70.0 + i * 5.0) + i * 97.0, sim.height + 40.0) - 20.0
		var x := fposmod(i * 71.0 + fall * sim.gust() * 0.012, W)
		_oval(x, fall, 2.0, 2.0, Color(1, 1, 1, 0.85))


func _draw_guns() -> void:
	for f in sim.foes:
		if f.guarded:
			for side: float in [-46.0, 46.0]:
				_put("nest", f.x + side, f.y + 34.0, 0.0, 0.8, 0.8)
				_put("nest_gun", f.x + side, f.y + 34.0, atan2(sim.p.y - f.y - 34.0, sim.p.x - f.x - side) - PI / 2.0, 0.9, 0.9)
		if f.type == "destroyer":
			_put("destroyer", f.x, f.y)
			_flash(f, 0.0, 1.0, 0.5)
		elif f.ground and f.type not in ["balloon", "bridge"]:
			if sim.mission.share and f.type != "command" and f.known < 1.0 and not title:
				_draw_contact(f)
				continue
			_put(f.type, f.x, f.y)
			if f.type == "radar":
				_put("radar_gun", f.x, f.y, f.look + PI / 2.0)
			elif Enemies.KIND[f.type].has("gun"):
				_put(Enemies.KIND[f.type].gun, f.x, f.y, atan2(sim.p.y - f.y, sim.p.x - f.x) - PI / 2.0)
			_flash(f, 0.0, 1.0, 0.6)


## The "!" above a squad that is still pinned down
func _draw_alerts(now: float) -> void:
	_plain()
	for s in sim.squads:
		if s.wreck or s.free or s.foe == null or s.foe.gone or s.foe.full > 0.0 or s.y <= 20.0 or s.y >= sim.height - 40.0:
			continue
		var y := s.y - 22.0 + sin(now * 6.0) * 2.0
		draw_style_box(_badge, Rect2(s.x - 9, y - 10, 18, 18))
		draw_rect(Rect2(s.x - 1.5, y - 6, 3, 6), Color("c8322b"))
		draw_rect(Rect2(s.x - 1.5, y + 2, 3, 3), Color("c8322b"))


## Shadows on the ground give height
func _draw_shadows() -> void:
	var dark := Color(0.063, 0.094, 0.059, 0.3)
	for f in sim.foes:
		if f.type != "storm" and not (sim.mission.identify and f.known < 1.0) and (not f.ground or f.type == "balloon"):
			_shadow(_skin(f), f.x, f.y, 0.0 if f.ground else f.ang, 0.82, dark)
	for b in sim.bombers:
		if not b.gone:
			_shadow(sim.mission.bomber_pic, b.x, b.y, 0.0, 0.82 * sim.mission.bomber_size, dark)
	if sim.wingman:
		_shadow("wingman", sim.wingman.x, sim.wingman.y, 0.0, 0.82, dark)
	if sim.dead_for == 0.0 or sim.failed != "":
		_shadow(sim.mission.plane, sim.p.x, sim.p.y, sim.p.turn, 0.82 * (1.0 - absf(sim.p.bank) * 0.25), dark, sim.mission.altitude * (1.0 - 0.75 * sim.p.low))


func _shadow(pic: String, x: float, y: float, ang: float, sx: float, col: Color, height := 1.0) -> void:
	var t: Texture2D = art.sprites[pic]
	draw_set_transform(_origin + Vector2(x + 20.0 * height, y + 32.0 * height), ang, Vector2(sx, 0.82) / Art.SCALE)
	draw_texture(t, -t.get_size() / 2.0, col)


func _draw_shell(s: Sim.Shell) -> void:
	_plain()
	var k := s.left / s.full
	var c := Vector2(s.x, s.y)
	_oval(s.x, s.y, s.r, s.r, Color(0.847, 0.188, 0.149, 0.16 + (1.0 - k) * 0.25))
	draw_arc(c, s.r, 0, TAU, 48, Color.WHITE, 3.0, true)
	draw_arc(c, maxf(0.5, s.r * k), 0, TAU, 48, RED, 3.0, true)
	if s.by == "sam":   # the missile climbing to that spot
		var from := c + Vector2(70.0, 190.0) * k
		for i in 6:
			var back := from + Vector2(70.0, 190.0).normalized() * (24.0 + i * 11.0)
			_oval(back.x, back.y, 4.0 + i, 4.0 + i, Color(1, 1, 1, 0.5 - i * 0.07))
		_put("sam", from.x, from.y, -0.35, 1.2 - 0.6 * k, 1.2 - 0.6 * k)


func _draw_foes() -> void:
	_plain()
	for f in sim.foes:   # where a diving plane is headed
		var mark: Sim.Ship = sim.dive_mark(f) if f.type == "diver" else null
		if mark:
			var glow := 0.45 + 0.35 * sin(f.age * 14.0)
			draw_dashed_line(Vector2(f.x, f.y), Vector2(mark.x, mark.y), Color(RED, glow), 3.0, 12.0)
			draw_arc(Vector2(mark.x, mark.y), 34.0, 0, TAU, 40, Color(RED, glow + 0.2), 3.0, true)
	for f in sim.foes:
		if f.ground:
			continue
		if sim.mission.identify and f.known < 1.0 and not title:
			_draw_contact(f)
			continue
		if f.type == "storm":
			_put("storm", f.x, f.y)
			continue
		var roll := 1.0 - absf(sin(f.age * 1.9)) * 0.16 if f.type == "scout" else 1.0
		_put(_skin(f), f.x, f.y, f.ang, roll)
		_propellers(_skin(f), f.x, f.y, f.ang)
		_flash(f, f.ang, roll, 0.7)
		if sim.mission.identify:
			_plain()
			draw_arc(Vector2(f.x, f.y), 33.0, 0, TAU, 40, Color("5aa9ff") if f.friend else RED, 3.0, true)


func _draw_player() -> void:
	var p := sim.p
	var just_started := sim.time - sim.mission.checkpoints[sim.checkpoint] < 1.6
	if (sim.dead_for > 0.0 and sim.failed == "") or (p.safe > 0.0 and floori(p.safe * 12.0) % 2 != 0 and not just_started):
		return
	var k := 1.9 if title else 1.0 - 0.2 * p.low
	if p.brake > 0.0:   # the speed brakes, one on each side
		draw_set_transform(_origin + Vector2(p.x, p.y), p.bank * 0.16)
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(side * 4, 12), Vector2(side * 15, 17), Color("1d1a16"), 6.0, true)
			draw_line(Vector2(side * 4, 12), Vector2(side * 14, 16.5), Color("c4342a"), 3.0, true)
	if p.open > 0.0 and not title:   # the bomb doors are open, and radar can see it
		_plain()
		draw_arc(Vector2(p.x, p.y), 50.0, -PI / 2.0, -PI / 2.0 + TAU * p.open / Sim.BAY_TIME, 48, RED, 4.0, true)
	_put(sim.mission.plane, p.x, p.y, p.bank * 0.16 + p.turn, k * (1.0 - absf(p.bank) * 0.22), k)
	_propellers(sim.mission.plane, p.x, p.y, p.bank * 0.16 + p.turn, k)
	if p.muzzle > 0.0 and (sim.mission.turrets or sim.mission.orbit):
		_plain()
		var tip := Vector2(p.x, p.y) + Vector2(0, -28).rotated(p.aim)
		_oval(tip.x, tip.y, 5, 5, Color("fff3b8"))
	elif p.muzzle > 0.0:
		_plain()
		_oval(p.x - 3.0, p.y - 26.0, 3, 6, Color("fff3b8"))
		_oval(p.x + 3.0, p.y - 26.0, 3, 6, Color("fff3b8"))


func _draw_fx(e: Sim.Fx) -> void:
	var k := e.age / e.life
	var at := Vector2(e.x, e.y)
	match e.kind:
		"text":
			var half := minf(W / 2.0, font.get_string_size(e.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if e.big else 15).x / 2.0 + 8.0)
			_text(e.text, clampf(e.x, half, W - half), e.y, 18 if e.big else 15, 1.0 - k * k)
		"ring":
			draw_arc(at, e.r * (0.3 + k * 0.8), 0, TAU, 40, Color(1, 0.94, 0.78, 1.0 - k), 5.0 * (1.0 - k) + 0.1, true)
		"spark":
			draw_line(at, at - Vector2(e.vx, e.vy) * 0.04, Color(1, 0.84, 0.43, 1.0 - k), 2.0)
		"marker":   # colored smoke from a spotter plane
			_oval(e.x, e.y, e.r * (0.6 + k), e.r * (0.6 + k), Color(0.95, 0.55, 0.2, 0.7 * (1.0 - k)))
		"foam":
			_oval(e.x, e.y, e.r * (1.0 + k), e.r * (1.0 + k), Color(0.92, 0.97, 1, 0.6 * (1.0 - k)))
		"fire":
			var r := e.r * (0.6 + k)
			_oval(e.x, e.y, r, r, Color(1, (190.0 - k * 130.0) / 255.0, 0.235, 1.0 - k))
		"smoke":
			var r := e.r * (0.6 + k)
			_oval(e.x, e.y, r, r, Color(0.204, 0.18, 0.165, 0.6 * (1.0 - k)))


func _draw_ring(f: Sim.Foe) -> void:
	var c := Vector2(f.x, f.y)
	var col := Color("ffe9a0").lerp(RED, f.heat)
	draw_circle(c, Sim.BALLOON_RANGE, Color(col, 0.05 + 0.16 * f.heat))
	draw_arc(c, Sim.BALLOON_RANGE, 0, TAU, 72, Color(col, 0.55 + 0.4 * f.heat), 2.0 + 2.0 * f.heat, true)
	if f.hp < f.max_hp:   # how much of the balloon is left
		draw_style_box(_bar_back, Rect2(f.x - 32, f.y + 60, 64, 8))
		draw_style_box(_bar, Rect2(f.x - 30, f.y + 62, maxf(4.0, 60.0 * f.hp / f.max_hp), 4))


## The trapped men. Until you come near, all you see is a mirror flash among the trees.
func _draw_pockets(now: float) -> void:
	for k in sim.pockets:
		if sim.mission.camera:
			_draw_site(k, now)
			continue
		if sim.mission.cargo == "clearing":
			_draw_landing(k, now)
			continue
		if sim.mission.cargo:
			_draw_waiting(k, now)
			continue
		if sim.mission.hoist:
			_draw_crew(k, now)
			continue
		if k.shown > 0.0:
			_put("clearing", k.x, k.y, 0.0, 1.0, 1.0, Color(1, 1, 1, k.shown))
			for i in 4:
				var bob := absf(sin(now * 9.0 + i)) * -3.0 if k.fed else 0.0
				_put("soldier", k.x + [-30, 24, -14, 34][i], k.y + [6, 22, -26, -12][i] + bob, 0.0, 1.35, 1.35, Color(1, 1, 1, k.shown))
			if not k.fed:
				_plain()
				draw_arc(Vector2(k.x, k.y), Sim.DROP_REACH, 0, TAU, 40, Color(1, 1, 1, 0.75 * k.shown), 2.0, true)
		if not k.seen:
			var blink := fmod(k.age, 1.1)
			if blink < 0.35:
				_plain()
				var s := sin(blink / 0.35 * PI) * 17.0
				var c := Vector2(k.x, k.y)
				draw_line(c - Vector2(s, 0), c + Vector2(s, 0), Color.WHITE, 2.5, true)
				draw_line(c - Vector2(0, s), c + Vector2(0, s), Color.WHITE, 2.5, true)
				_oval(c.x, c.y, 4, 4, Color.WHITE)


## Berlin children waiting for candy, or the marked spot where the engineers need a bridge section
func _draw_waiting(k: Sim.Pocket, now: float) -> void:
	var reach: float = Sim.CARGO[sim.mission.cargo].reach
	if sim.mission.cargo == "section":
		_put("dropzone", k.x, k.y)
		for i in 3:
			_put("soldier", k.x + [-34, 36, 0][i], k.y + [2, -2, 30][i], 0.0, 1.35, 1.35)
	else:
		_plain()
		_oval(k.x, k.y + 2, 42, 32, Color(0.45, 0.42, 0.34, 0.75))
		for i in 7:
			var jump := absf(sin(now * (9.0 if k.fed else 4.0) + i * 1.7)) * -4.0
			_put("child", k.x + [-28, -14, 2, 18, 30, -8, 12][i], k.y + [4, -12, 10, -10, 8, 20, 22][i] + jump, 0.0, 1.5, 1.5,
				[Color.WHITE, Color("ffd9a0"), Color("bfe0ff"), Color("ffc4bd")][i % 4])
	if not k.fed:
		_plain()
		draw_arc(Vector2(k.x, k.y), reach, 0, TAU, 44, Color("e0631a") if sim.mission.cargo == "section" else Color.WHITE, 3.0, true)


## Orange smoke marks where the trees must go. Afterward it is a landing zone with its helicopters.
func _draw_landing(k: Sim.Pocket, now: float) -> void:
	if k.fed:
		_put("landing", k.x, k.y)
		return
	_plain()
	for i in 6:
		var t := fmod(now * 0.5 + i / 6.0, 1.0)
		_oval(k.x + t * 26.0, k.y - t * 34.0, 5.0 + t * 13.0, 5.0 + t * 13.0, Color(0.98, 0.55, 0.16, 0.75 * (1.0 - t)))
	var reach: float = Sim.CARGO.clearing.reach
	draw_circle(Vector2(k.x, k.y), reach, Color(1, 1, 1, 0.12))
	draw_arc(Vector2(k.x, k.y), reach, 0, TAU, 44, Color.WHITE, 3.0, true)


## A downed crew, with a ring that fills while they are lifted out
func _draw_crew(k: Sim.Pocket, now: float) -> void:
	if k.fed:
		return
	_plain()
	_oval(k.x, k.y, 40, 34, Color(0.45, 0.36, 0.2, 0.8))
	for i in 5:   # orange smoke to guide the helicopter
		var t := fmod(now * 0.5 + i / 5.0, 1.0)
		_oval(k.x + 20.0 + t * 24.0, k.y - 4.0 - t * 34.0, 4.0 + t * 11.0, 4.0 + t * 11.0, Color(0.98, 0.55, 0.16, 0.75 * (1.0 - t)))
	for i in 2:
		_put("soldier", k.x - 20.0 + i * 15.0, k.y + 12.0 + absf(sin(now * 5.0 + i)) * -3.0, 0.0, 1.35, 1.35)
	_plain()
	draw_arc(Vector2(k.x, k.y), 62.0, 0, TAU, 56, Color(1, 1, 1, 0.35), 2.0, true)
	if k.film > 0.0:
		draw_arc(Vector2(k.x, k.y), 62.0, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, k.film), 56, Color("9fe07a"), 6.0, true)


func _rotor(x: float, y: float, r: float) -> void:
	_plain()
	_oval(x, y, r, r, Color(0.95, 0.96, 0.9, 0.16))
	var turn := Time.get_ticks_msec() / 45.0
	for i in 2:
		var blade := Vector2.from_angle(turn + i * PI / 2.0) * r
		draw_line(Vector2(x, y) - blade, Vector2(x, y) + blade, Color(0.12, 0.12, 0.1, 0.7), 2.5, true)
	_oval(x, y, 3.5, 3.5, Color("1d1a16"))


func _draw_helos(_now: float) -> void:
	for h in sim.helos:
		if h.down == null:
			_shadow("huey", h.x, h.y, 0.0, 0.82, Color(0.063, 0.094, 0.059, 0.3), 0.7)
		_put("huey", h.x, h.y)
		_rotor(h.x, h.y - 4.0, 25.0)


## The stretches of the bombers' route that missiles can reach
func _draw_danger() -> void:
	if title:
		return
	_plain()
	for e in sim.extras:
		if e.kind != "danger":
			continue
		var top := e.y - e.size
		var steps := ceili(e.size * 2.0 / 20.0)
		for i in steps:
			var y := top + i * 20.0
			var a := sim.corridor(y)
			var b := sim.corridor(y + 20.0)
			draw_colored_polygon(PackedVector2Array([Vector2(a - 66, y), Vector2(a + 66, y), Vector2(b + 66, y + 20), Vector2(b - 66, y + 20)]), Color(RED, 0.3))
			for side: float in [-66.0, 66.0]:
				draw_line(Vector2(a + side, y), Vector2(b + side, y + 20), Color(1, 0.55, 0.45, 0.9), 2.5, true)


func _draw_chaff() -> void:
	for e in sim.extras:
		if e.kind == "chaff":
			var k := minf(1.0, 0.45 + e.age * 1.2)
			_put("chaff", e.x, e.y, e.x, k * 1.05, k, Color(1, 1, 1, 0.62), false)


func _draw_chaff_bar() -> void:
	if sim.mission.chaff and not title:
		_plain()
		_gauge("CHAFF", sim.height - 42.0, sim.p.chaff, _bar if sim.p.chaff < 0.25 else _bar_ammo)


## A ring around each missile battery. Come inside it and the radar switches on.
func _draw_baits() -> void:
	if title:
		return
	_plain()
	for f in sim.foes:
		if f.type != "samsite":
			continue
		var c := Vector2(f.x, f.y)
		if f.left > 0.0:   # the radar is on, for this much longer
			for i in 3:
				var t := fmod(f.age * 0.9 + i / 3.0, 1.0)
				draw_arc(c, 46.0 + t * 60.0, 0, TAU, 56, Color(RED, 0.8 * (1.0 - t)), 3.0, true)
			draw_arc(c, 48.0, -PI / 2.0, -PI / 2.0 + TAU * f.left / Sim.RADAR_ON, 48, Color("9fe07a"), 6.0, true)
		else:
			draw_arc(c, Sim.BAIT_RANGE, 0, TAU, 72, Color(Color("fff0a0").lerp(RED, f.heat), 0.6), 2.0, true)


func _draw_seekers() -> void:
	for m in sim.seekers:
		if not m.ours:
			_plain()
			draw_arc(Vector2(m.x, m.y), 17.0, 0, TAU, 28, Color(RED, 0.85), 2.5, true)
		_put("shrike" if m.ours else "sam", m.x, m.y, m.ang, 0.9, 0.9, Color.WHITE, false)


## Corner marks that close in on a plane until a missile locks on to it
func _draw_lock(now: float) -> void:
	var p := sim.p
	if p.prey == null or p.prey.gone or title or sim.dead_for > 0.0:
		return
	_plain()
	var ready := p.lock >= 1.0
	var col := Color(1, 1, 1, 0.8) if not ready else Color("9fe07a") if p.bomb_wait <= 0.0 else Color("ffd257")
	var r := p.prey.r + 7.0 + 26.0 * (1.0 - p.lock) + (sin(now * 12.0) * 1.5 if ready else 0.0)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var c := Vector2(p.prey.x, p.prey.y) + q * r
		draw_polyline([c - Vector2(q.x * 11.0, 0), c, c - Vector2(0, q.y * 11.0)], col, 4.0 if ready else 2.5)


## A bridge section comes down under two big parachutes, and candy under a handkerchief.
func _draw_load(c: Sim.Parcel) -> void:
	var k := clampf(c.fall / c.full, 0.0, 1.0)
	var x := c.x - c.drift * k
	var y: float = c.y + Sim.CARGO[sim.mission.cargo].ahead * 0.6 * k * k
	if sim.mission.cargo == "candy":
		_put("candy", x, y, sin(c.fall * 7.0) * 0.2, 0.8 + 0.5 * k, 0.8 + 0.5 * k)
		return
	if sim.mission.cargo == "clearing":
		if not c.landed:
			_put("chute", x, y - 34.0 - 8.0 * k, 0.0, 1.0 + 0.4 * k, 1.0 + 0.4 * k)
			_put("bigbomb", x, y, 0.0, 0.7 + 0.35 * k, 0.7 + 0.35 * k)
		return
	_put("section", x, y, 0.12, 0.85 + 0.35 * k, 0.85 + 0.35 * k)
	if not c.landed:
		for side: float in [-14.0, 14.0]:
			_put("chute", x + side, y - 16.0 - 10.0 * k, 0.0, 0.7 + 0.4 * k, 0.7 + 0.4 * k)


func _draw_parcels() -> void:
	var p := sim.p
	if sim.mission.supplies and p.low > 0.05 and sim.dead_for == 0.0:   # where a parcel dropped now would land
		_plain()
		var c := Vector2(p.x, p.y - Sim.DROP_AHEAD)
		var ready := p.low > 0.6
		var col := Color("9fe07a") if ready else Color(1, 1, 1, 0.6)
		draw_arc(c, 16.0, 0, TAU, 28, col, 3.0, true)
		_oval(c.x, c.y, 3, 3, col)
	for c in sim.parcels:
		if sim.mission.cargo:
			_draw_load(c)
		elif c.landed:
			_put("parcel", c.x, c.y, 0.2)
		else:
			var up := c.fall * 26.0
			_put("parcel", c.x, c.y - up * 0.4, 0.2)
			_put("chute", c.x, c.y - up - 6.0, c.fall, 0.8 + 0.5 * c.fall, 0.8 + 0.5 * c.fall)


func _draw_bombers() -> void:
	if sim.mission.roam and not title:   # attackers shoot from inside this ring
		_plain()
		draw_arc(sim.center, Sim.GUARD_RANGE, 0, TAU, 72, Color(1, 1, 1, 0.45), 2.0, true)
	for b in sim.bombers:
		if b.gone:
			continue
		var pic: String = sim.mission.bomber_pic
		var size: float = sim.mission.bomber_size
		if sim.mission.hoist and sim.hover > 0.5:   # the cable
			_plain()
			for k in sim.pockets:
				if not k.fed and k.film > 0.0:
					draw_line(Vector2(b.x + 11.0, b.y - 14.0), Vector2(b.x + 11.0, b.y + 34.0 - 40.0 * absf(fmod(k.film * 2.0, 2.0) - 1.0)), Color("14283c"), 2.0, true)
					_put("soldier", b.x + 11.0, b.y + 36.0 - 40.0 * absf(fmod(k.film * 2.0, 2.0) - 1.0), 0.0, 1.35, 1.35)
		_put(pic, b.x, b.y, 0.0, size, size)
		if pic == "hh53":
			_rotor(b.x, b.y - 5.0, 40.0)
		_propellers(pic, b.x, b.y, 0.0, size)
		if b.flash > 0.0:
			var t: Texture2D = art.flashes[pic]
			draw_set_transform(_origin + Vector2(b.x, b.y), 0.0, Vector2.ONE * size / Art.SCALE)
			draw_texture(t, -t.get_size() / 2.0, Color(1, 1, 1, 0.7))
		if b.hp < Sim.BOMBER_HP:
			_plain()
			draw_style_box(_bar_back, Rect2(b.x - 22, b.y + 34, 44, 7))
			draw_style_box(_bar_good, Rect2(b.x - 20, b.y + 36, maxf(3.0, 40.0 * b.hp / Sim.BOMBER_HP), 3))


func _draw_wingman(now: float) -> void:
	var g := sim.wingman
	if g == null:
		return
	if g.target:   # corner marks around the enemy it was sent after
		_plain()
		var r := g.target.r + 9.0 + sin(now * 8.0) * 2.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var c := Vector2(g.target.x, g.target.y) + q * r
			draw_line(c, c - Vector2(q.x * 10.0, 0), Color.WHITE, 3.0)
			draw_line(c, c - Vector2(0, q.y * 10.0), Color.WHITE, 3.0)
	_put("wingman", g.x, g.y, g.bank * 0.16, 1.0 - absf(g.bank) * 0.22)
	_propellers("wingman", g.x, g.y, g.bank * 0.16)


func _draw_ace_bar() -> void:
	_plain()
	var row := 0
	for f in sim.foes:
		if f.type == "ace":
			var y := bar_y + row * 14.0
			row += 1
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
