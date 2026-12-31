extends Node3D
## Shows a mission flown from behind the plane in 3D. It only reads the game's state (deep_sim.gd) and never
## changes it. The canyon is made up a piece at a time as you fly, and dropped once it is behind you.
##
## The rules see a straight canyon. BEND curves everything far away in the shaders, which makes the turns.

const BEND := 0.00085
const CLIMB := 0.0006
const BACK := 18.0                 ## how far the camera is behind the plane
const PIECE := 48.0                ## the length of one piece of canyon
const STEP := 12.0
const HAZE := Color("f7d3a0")
const STRATA := [Color("b9512f"), Color("d4693a"), Color("e98d52"), Color("c65c34"), Color("f0a868"), Color("a64528"), Color("dd7a44")]
const SAND := Color("e3a765")
const INK := Color("2a2440")
const HULL := Color("4d4668")
const PLUM := Color("3a3352")
const EMBER := Color("ff8a35")

const HEAD := """shader_type spatial;
render_mode unshaded, world_vertex_coords%s;
uniform float bend = 0.0;
uniform float climb = 0.0;
uniform vec3 haze = vec3(0.97, 0.83, 0.63);
varying float far;
vec3 curve(vec3 v) {
	float d = max(0.0, -v.z);
	return vec3(v.x + bend * d * d, v.y + climb * d * d, v.z);
}
float fog(float d) { return smoothstep(110.0, 335.0, d); }
"""
const SKIN := """
void vertex() { far = -VERTEX.z; VERTEX = curve(VERTEX); }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = dot(n, normalize(vec3(-0.55, 0.72, 0.42)));
	float lit = d > 0.42 ? 1.0 : d > 0.0 ? 0.82 : 0.6;
	vec3 c = COLOR.rgb * lit;
	if (d <= 0.0) c = mix(c, vec3(0.28, 0.16, 0.42), 0.26);
	c = mix(c, COLOR.rgb, 1.0 - COLOR.a);
	ALBEDO = mix(c, haze, fog(far) * mix(0.35, 1.0, COLOR.a));
}"""
const EDGE := """
uniform float width = 0.07;
void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(UV.x, UV.y, UV2.x, 0.0)).xyz);
	far = -VERTEX.z;
	VERTEX = curve(VERTEX + n * width * (1.0 + max(0.0, far) * 0.02));
}
void fragment() {
	if (far < -8.0) discard;
	ALBEDO = mix(vec3(0.11, 0.08, 0.16), haze, fog(far));
}"""
const WATER := """
uniform float dist = 0.0;
varying vec2 spot;
void vertex() { far = -VERTEX.z; spot = vec2(VERTEX.x, dist - VERTEX.z); VERTEX = curve(VERTEX); }
void fragment() {
	float w = sin(spot.y * 0.33 + sin(spot.x * 0.5) * 1.6 + TIME) + sin(spot.x * 0.9 + spot.y * 0.21 - TIME * 1.4);
	vec3 c = mix(vec3(0.13, 0.47, 0.58), vec3(0.22, 0.62, 0.68), step(0.2, w));
	c = mix(c, vec3(0.86, 0.97, 0.94), step(1.72, w));
	ALBEDO = mix(c, haze, fog(far));
}"""
const SKY := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float yaw = 0.0;
uniform vec3 haze = vec3(0.97, 0.83, 0.63);
varying vec3 way;
void vertex() { way = VERTEX; }
void fragment() {
	vec3 d = normalize(way);
	float a = atan(d.x, -d.z) + yaw;
	float h = d.y;
	vec3 c = mix(haze, vec3(0.45, 0.73, 0.80), smoothstep(0.02, 0.34, h));
	c = mix(c, vec3(0.13, 0.40, 0.66), smoothstep(0.28, 0.85, h));
	float sa = mod(a + 0.35 + 3.14159, 6.28318) - 3.14159;
	float sun = length(vec2(sa, h - 0.27));
	c = mix(c, vec3(1.0, 0.93, 0.74), 0.55 * smoothstep(0.5, 0.05, sun));
	c = mix(c, vec3(1.0, 0.98, 0.88), smoothstep(0.078, 0.07, sun));
	float puff = sin(a * 5.0 + 1.0) * 0.5 + sin(a * 11.0) * 0.3 + sin(a * 23.0 + h * 30.0) * 0.2;
	float band = abs(h - 0.20 - 0.03 * sin(a * 3.0)) * 16.0;
	c = mix(c, vec3(1.0, 0.95, 0.87), 0.85 * smoothstep(0.02, 0.06, puff - band - 0.15));
	float mesa = 0.045 + 0.05 * step(0.35, sin(a * 4.0 + 0.6)) + 0.03 * step(0.1, sin(a * 9.0)) + 0.004 * sin(a * 60.0);
	c = mix(c, mix(haze, vec3(0.80, 0.47, 0.42), 0.55), step(h, mesa));
	c = mix(c, haze, smoothstep(0.03, -0.03, h));
	ALBEDO = c;
}"""
const SPOT := """
varying vec4 kind;
void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	far = -mid.z;
	kind = INSTANCE_CUSTOM;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec2 q = (UV - 0.5) * 2.0;
	VERTEX = curve(mid) + (right * q.x - up * q.y) * size;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (r > 1.0) discard;
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	if (kind.x > 0.5 && kind.x < 1.5) a *= smoothstep(0.74, 0.82, r);
	if (kind.x > 1.5) { c = mix(vec3(1.0, 0.98, 0.85), c, smoothstep(0.42, 0.56, r)); c = mix(c, vec3(0.35, 0.05, 0.1), step(0.86, r)); }
	ALBEDO = mix(c, haze, fog(far) * 0.6);
	ALPHA = a;
}"""
const SHEET := """
uniform vec4 tint = vec4(1.0, 0.2, 0.1, 0.3);
void vertex() { far = -VERTEX.z; VERTEX = curve(VERTEX); }
void fragment() { ALBEDO = tint.rgb; ALPHA = tint.a; }"""

var sim: DeepSim
var button := Rect2()              ## where the missile button is
var camera := Camera3D.new()
var hud: Node2D                    ## the sights drawn over the picture
var _mats: Array[ShaderMaterial] = []
var _skin: ShaderMaterial
var _rock: ShaderMaterial          ## the same without an outline, for the canyon itself
var _white: StandardMaterial3D
var _water: ShaderMaterial
var _sky: ShaderMaterial
var _sheet: ShaderMaterial
var _meshes := {}
var _nodes := {}                   ## the model of each thing in the game
var _pieces := {}
var _noise := FastNoiseLite.new()
var _plane := Node3D.new()
var _flames: Array[MeshInstance3D] = []
var _fans: Array[MeshInstance3D] = []
var _shadow := MeshInstance3D.new()
var _spots: MultiMesh
var _darts: MultiMesh
var _streaks: Array[Vector3] = []
var _beam := MeshInstance3D.new()
var _yaw := 0.0
var _last := 0.0
var _eye := Vector3(0, 60, BACK)
var _roll := 0.0


func _init() -> void:
	visible = false


## Make the models the first time a mission with depth is opened.
func _build() -> void:
	_skin = _shader(HEAD % "" + SKIN)
	_rock = _shader(HEAD % "" + SKIN)
	_skin.next_pass = _shader(HEAD % ", cull_front" + EDGE)
	_water = _shader(HEAD % "" + WATER)
	_sheet = _shader(HEAD % ", cull_disabled, depth_draw_never" + SHEET)
	_sky = ShaderMaterial.new()
	_sky.shader = Shader.new()
	_sky.shader.code = SKY
	_white = StandardMaterial3D.new()
	_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_noise.seed = 7
	_noise.frequency = 0.02
	add_child(camera)
	camera.fov = 74
	camera.far = 900.0
	camera.near = 0.4

	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 700.0
	ball.height = 1400.0
	dome.mesh = ball
	dome.material_override = _sky
	dome.sorting_offset = -1000.0
	camera.add_child(dome)
	dome.top_level = true

	var water := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(110, 420)
	sheet.subdivide_depth = 50
	water.mesh = sheet
	water.position = Vector3(0, 0.45, -170)
	water.material_override = _water
	water.extra_cull_margin = 300.0
	add_child(water)

	add_child(_plane)
	_make_plane()
	var flat := CylinderMesh.new()
	flat.top_radius = 1.0
	flat.bottom_radius = 1.0
	flat.height = 0.02
	_shadow.mesh = flat
	var dark := _shader(HEAD % "" + SHEET)
	dark.set_shader_parameter("tint", Color(0.12, 0.06, 0.16, 0.42))
	_shadow.material_override = dark
	add_child(_shadow)

	var slab := BoxMesh.new()
	slab.size = Vector3(90, 1, 100)
	slab.subdivide_depth = 20
	_beam.mesh = slab
	_beam.material_override = _sheet
	_beam.extra_cull_margin = 200.0
	add_child(_beam)

	var spot := QuadMesh.new()
	_spots = _crowd(spot, _shader(HEAD % ", cull_disabled, depth_draw_never" + SPOT), 700)
	var dart := BoxMesh.new()
	dart.size = Vector3.ONE
	_darts = _crowd(dart, _rock, 260)
	for i in 26:
		_streaks.append(Vector3(randf_range(-22, 22), randf_range(2, 50), randf_range(-160, 10)))
	hud = preload("res://scripts/deep_hud.gd").new()
	hud.view = self


func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	_mats.append(m)
	return m


## Many copies of one small shape, drawn together
func _crowd(shape: Mesh, mat: Material, most: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = shape
	many.instance_count = most
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-400, -200, -500), Vector3(800, 500, 600))
	add_child(node)
	return many


## Show a mission, or nothing. The sights are drawn over it by deep_hud.gd, as a child of the layer given.
func open(to: DeepSim, layer: Node) -> void:
	if to and _skin == null:
		_build()
		layer.add_child(hud)
		layer.move_child(hud, 0)
	sim = to
	for n: Node in _nodes.values() + _pieces.values():
		n.queue_free()
	_nodes.clear()
	_pieces.clear()
	if hud:
		hud.sim = to


func show_view(on: bool) -> void:
	visible = on
	set_process(on)
	get_viewport().disable_3d = not on
	get_viewport().msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED
	if _skin:
		hud.visible = on
		if on:
			camera.make_current()


## Where a spot in the game is on the screen, or a spot far off it when it is behind the camera
func on_screen(x: float, y: float, z: float) -> Vector2:
	var at := _curve(Vector3(x, y, -z))
	if camera.is_position_behind(at):
		return Vector2(-9999, -9999)
	return camera.unproject_position(at)


## The same curve as in the shaders
func _curve(at: Vector3) -> Vector3:
	var d := maxf(0.0, -at.z)
	var c := sim.course(sim.dist)
	return at + Vector3(c.y * BEND * d * d, c.z * CLIMB * d * d, 0)


func _process(dt: float) -> void:
	if sim == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var c := sim.course(sim.dist)
	for m in _mats:
		m.set_shader_parameter("bend", c.y * BEND)
		m.set_shader_parameter("climb", c.z * CLIMB)
	var went := clampf(sim.dist - _last, 0.0, 5.0)
	_last = sim.dist
	_yaw += c.y * went * 0.0016
	_sky.set_shader_parameter("yaw", _yaw)
	_water.set_shader_parameter("dist", fmod(sim.dist, 5000.0))
	_move_camera(dt, c)
	_place_canyon()
	_place_plane(now)
	_place_things(now)
	_place_spots(went)
	_beam.visible = sim.slab >= 0
	if _beam.visible:
		var on := sim.slab_time > 1.7
		var span: Array = DeepSim.SLABS[sim.slab]
		var tall: float = span[1] - span[0]
		_beam.scale = Vector3(1, tall if on else tall * minf(1.0, sim.slab_time * 1.5), 1)
		_beam.position = Vector3(0, (span[0] + span[1]) / 2.0, -26.0)
		var blink := 0.12 + 0.1 * absf(sin(sim.slab_time * 9.0))
		_sheet.set_shader_parameter("tint", Color(1.0, 0.7, 0.4, 0.42) if on else Color(1.0, 0.1, 0.12, blink))


func _move_camera(dt: float, c: Vector3) -> void:
	var up := lerpf(4.6, 3.6, smoothstep(30.0, 50.0, sim.at.y))
	var want := Vector3(sim.at.x * 0.86, maxf(5.2, sim.at.y * 0.94 + up), BACK)
	var look := Vector3(-0.09, 0.0, 0.0)
	if sim.won_for > 0.8:   # swing around the plane as it climbs out
		var k := smoothstep(0.8, 4.0, sim.won_for)
		want = Vector3(sim.at.x + sin(k * 1.9) * 13.0, sim.at.y + 2.0 + k * 1.0, cos(k * 1.9) * 15.0)
		look = Vector3(-0.09, k * 1.9 * 0.96, 0.0)
	_eye = _eye.lerp(want, 1.0 - exp(-dt * 12.0)) if _eye.distance_to(want) < 40.0 else want
	camera.position = _eye
	if sim.shake > 0.3:
		camera.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * sim.shake * 0.13
	_roll = lerpf(_roll, -sim.p.bank * 0.1 - c.y * 0.07, 1.0 - exp(-dt * 5.0))
	camera.rotation = look + Vector3(0, 0, 0.0 if sim.calm else _roll)


# ---- The canyon

func _wobble(a: float, b: float) -> float:
	return _noise.get_noise_2d(a, b)


## The middle of the river
func _river(d: float) -> float:
	return sin(d * 0.013) * 7.0 + sin(d * 0.031) * 2.5


func _place_canyon() -> void:
	var first := floori((sim.dist - 30.0) / PIECE)
	var last := floori((sim.dist + 350.0) / PIECE)
	var made := 0
	for i in range(first, last + 1):
		if not _pieces.has(i) and (made < 1 or _pieces.size() < 7):
			made += 1
			var m := MeshInstance3D.new()
			m.mesh = _piece(i * PIECE)
			m.material_override = _rock
			m.extra_cull_margin = 150.0
			add_child(m)
			_pieces[i] = m
	for i: int in _pieces.keys():
		if i < first:
			_pieces[i].queue_free()
			_pieces.erase(i)
		else:
			_pieces[i].position.z = sim.dist - i * PIECE


## The points across one side of the canyon, from the river out to the desert above
func _slice(d: float, side: float) -> Array[Vector2]:
	var half := sim.course(d).x
	var lake := smoothstep(29.0, 33.0, half)
	var river := _river(d) * (1.0 - lake)
	var out: Array[Vector2] = []
	var bank := river + side * (4.2 + _wobble(d * 2.0, side * 40.0) * 2.0)
	out.append(Vector2(river, -1.5))
	out.append(Vector2(bank, -0.9))
	out.append(Vector2(bank + side * 1.2, lerpf(1.0, -0.9, lake)))
	var foot := side * (half + _wobble(d * 1.6, 90.0 * side) * 2.5)
	out.append(Vector2(lerpf(bank + side * 1.2, foot, 0.5), lerpf(1.2 + _wobble(d * 3.0, side * 20.0), -0.9, lake)))
	out.append(Vector2(foot, 2.0))
	# Steep cliffs with two ledges
	for step: Array in [[1.4, 7.0], [1.9, 12.5], [5.2, 13.5], [6.2, 19.5], [6.6, 25.0], [9.8, 26.3], [10.8, 32.0], [11.4, 38.0]]:
		var jag := _wobble(d * 2.3, step[1] * 9.0 + side * 200.0) * 5.0
		out.append(Vector2(foot + side * maxf(0.5, step[0] + jag), step[1] + _wobble(d * 0.8, side * 77.0) * 1.5))
	out.append(Vector2(foot + side * (14.0 + _wobble(d * 2.0, side * 300.0) * 4.0), DeepSim.RIM))
	out.append(Vector2(side * (half + 40.0), DeepSim.RIM + _wobble(d, side * 400.0) * 4.0))
	var mesa := maxf(0.0, _wobble(d * 0.55, side * 500.0) - 0.12) * 110.0
	out.append(Vector2(side * (half + 58.0), DeepSim.RIM + minf(26.0, mesa * 1.6)))
	out.append(Vector2(side * (half + 100.0), DeepSim.RIM + minf(30.0, mesa * 1.8)))
	out.append(Vector2(side * (half + 260.0), DeepSim.RIM - 6.0))
	return out


func _piece(from: float) -> ArrayMesh:
	var s := Shapes.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = int(from) * 31 + 5
	for side: float in [-1.0, 1.0]:
		var old := _slice(from, side)
		for r in int(PIECE / STEP):
			var z := -r * STEP
			var new := _slice(from + (r + 1) * STEP, side)
			for i in old.size() - 1:
				var a := Vector3(old[i].x, old[i].y, z)
				var b := Vector3(old[i + 1].x, old[i + 1].y, z)
				var c := Vector3(new[i + 1].x, new[i + 1].y, z - STEP)
				var d := Vector3(new[i].x, new[i].y, z - STEP)
				var col := SAND
				if i < 2:
					col = Color("7c6a5a")
				elif i >= 4 and i < 13:
					col = STRATA[(i * 3 + int(_wobble(from * 0.2, i * 60.0) * 3.0) + 9) % STRATA.size()]
				elif i >= 13:
					col = Color("eab273") if i != 14 else Color("d27a48")
				col = col.lightened(luck.randf() * 0.07)
				# Faces look up and in toward the river
				var out := (a + c) / 2.0 + Vector3(side * 30.0, -30.0, 0)
				quad_split(s, a, b, c, d, col, out, (r + i) % 2 == 0)
			old = new
		_plant(s, luck, from, side)
	return s.mesh(false)


func quad_split(s: Shapes, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, inside: Vector3, flip: bool) -> void:
	if flip:
		s.tri(a, b, c, col, inside)
		s.tri(a, c, d, col, inside)
	else:
		s.tri(a, b, d, col, inside)
		s.tri(b, c, d, col, inside)


## Boulders and cactuses on the floor, and dead trees on the edge. They make the speed easy to see.
func _plant(s: Shapes, luck: RandomNumberGenerator, from: float, side: float) -> void:
	for i in 5:
		var d := luck.randf() * PIECE
		var half := sim.course(from + d).x
		if half > 29.0:
			continue
		var x := _river(from + d) + side * luck.randf_range(7.0, 20.0)
		if absf(x) > half - 1.0:
			continue
		var at := Vector3(x, 0.8, -d)
		if luck.randf() < 0.45:
			s.ball(at, luck.randf_range(0.7, 1.7), Color("c46a3f"), 0.75)
		else:
			var tall := luck.randf_range(1.8, 3.2)
			var green := Color("5f8a4c")
			s.box(at + Vector3(0, tall / 2.0, 0), Vector3(0.45, tall, 0.45), green)
			s.box(at + Vector3(0.6, tall * 0.55, 0), Vector3(1.0, 0.35, 0.35), green)
			s.box(at + Vector3(1.0, tall * 0.72, 0), Vector3(0.35, tall * 0.4, 0.35), green)
	for i in 3:
		var d := luck.randf() * PIECE
		var x := side * (sim.course(from + d).x + luck.randf_range(20.0, 44.0))
		s.ball(Vector3(x, DeepSim.RIM, -d), luck.randf_range(1.0, 2.4), Color("b8623c") if i else Color("6f8f55"), 0.8)


# ---- Models

func _model(mesh: Mesh, to: Node3D, at := Vector3.ZERO, mat: Material = _skin) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.extra_cull_margin = 60.0
	to.add_child(m)
	return m


func _make_plane() -> void:
	var pale := Color("dfe8ee")
	var steel := Color("5f85a3")
	var navy := Color("2457a5")
	var s := Shapes.new()
	s.body([[-3.7, 0.0, 0.03, 0.03], [-2.6, 0.02, 0.26, 0.2], [-1.4, 0.05, 0.42, 0.36], [0.2, 0.05, 0.52, 0.42], [0.9, 0.05, 0.54, 0.42], [1.25, 0.05, 0.54, 0.42], [2.5, 0.08, 0.42, 0.32]],
		[Color("c8322b"), pale, pale, pale, navy, pale])
	s.body([[-1.9, 0.28, 0.05, 0.03], [-1.3, 0.36, 0.22, 0.2], [-0.6, 0.4, 0.25, 0.26], [0.2, 0.38, 0.1, 0.1]], [Color("6fd2f5"), Color("9fe6ff"), Color("4aa9d6")])
	for side: float in [-1.0, 1.0]:
		var w := PackedVector3Array([Vector3(0.4 * side, 0.02, -0.9), Vector3(2.35 * side, 0.2, -0.75), Vector3(2.5 * side, 0.22, -0.35), Vector3(1.75 * side, 0.14, 1.5), Vector3(0.4 * side, 0.02, 1.9)])
		s.slab(w, Vector3(0, 0.14, 0), steel)
		s.slab(PackedVector3Array([Vector3(2.36 * side, 0.2, -0.75), Vector3(2.52 * side, 0.22, -0.35), Vector3(2.28 * side, 0.2, 0.25), Vector3(2.05 * side, 0.18, -0.78)]), Vector3(0, 0.2, 0), Color("c8322b"))
		s.loft([Shapes.ring(Vector3(1.32 * side, 0.02, 0.15), Vector3.RIGHT * 0.62, Vector3.BACK * 0.62, 12), Shapes.ring(Vector3(1.32 * side, 0.32, 0.15), Vector3.RIGHT * 0.6, Vector3.BACK * 0.6, 12)], [Color("2b4254")])
		s.slab(PackedVector3Array([Vector3(0.3 * side, 0.2, 1.5), Vector3(0.95 * side, 1.25, 2.3), Vector3(0.98 * side, 1.25, 2.75), Vector3(0.32 * side, 0.2, 2.5)]), Vector3(0.1, 0, 0), navy)
		s.body([[1.6, 0.0, 0.2, 0.2], [2.75, 0.02, 0.23, 0.23]], [Color("34495a")], 8, 0.33 * side)
		s.body([[2.72, 0.02, 0.17, 0.17], [2.8, 0.02, 0.15, 0.15]], [Shapes.glow(Color("fff2c0"))], 8, 0.33 * side)
	_model(s.mesh(), _plane)
	for side: float in [-1.0, 1.0]:
		var fan := Shapes.new()
		for k in 3:
			fan.box(Vector3.ZERO, Vector3(1.05, 0.03, 0.13), Color("a9cfe2"), Basis(Vector3.UP, TAU * k / 6.0))
		_fans.append(_model(fan.mesh(false), _plane, Vector3(1.32 * side, 0.35, 0.15), _rock))
		var flame := Shapes.new()
		flame.body([[0.0, 0.0, 0.16, 0.16], [0.5, 0.0, 0.2, 0.2], [1.8, 0.0, 0.02, 0.02]], [Shapes.glow(Color("ffe9a8")), Shapes.glow(Color("ff9b3d"))], 8)
		_flames.append(_model(flame.mesh(false), _plane, Vector3(0.33 * side, 0.02, 2.75), _rock))
	_plane.scale = Vector3.ONE * 0.78


func _place_plane(now: float) -> void:
	_plane.visible = sim.dead_for == 0.0 and (sim.p.safe <= 0.0 or sim.won_for > 0.0 or sim.calm or fmod(now, 0.16) < 0.1)
	_plane.position = Vector3(sim.at.x, sim.at.y + sin(now * 2.1) * 0.06, 0)
	var climb := 0.6 if sim.won_for > 0.8 else clampf(sim.vel.y / 60.0, -0.45, 0.45)
	_plane.rotation = Vector3(climb, -sim.p.bank * 0.28, -sim.p.bank * 0.95)
	for f in _fans:
		f.rotation.y = now * 30.0
	for f in _flames:
		f.scale = Vector3(1, 1, 0.8 + 0.35 * sin(now * 47.0 + f.position.x))
	var over := absf(sim.at.x) > sim.course(sim.dist).x + 3.0
	var ground := DeepSim.RIM + 1.2 if over else 1.7
	_shadow.visible = _plane.visible and sim.won_for == 0.0
	var size := 1.3 + clampf((sim.at.y - ground) / 40.0, 0.0, 1.0) * 0.5
	_shadow.position = Vector3(sim.at.x, ground, 0)
	_shadow.scale = Vector3(size, 1, size)


## The model for one kind of thing. Rocks and lasers are each made to measure.
func _shape(t: DeepSim.Thing) -> Mesh:
	if t.kind == "rock":
		return _rock_mesh(t)
	if t.kind == "laser":
		var l := Shapes.new()
		var a: Vector2 = t.parts[0][0]
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(side * (absf(a.x) - 2.0), t.y0, 0), Vector3(5.0, 4.0, 4.0), INK)
			l.box(Vector3(side * (absf(a.x) - 5.0), t.y0, 0), Vector3(2.0, 2.4, 2.4), HULL)
		var bar := Shapes.glow(Color("ff3040"))
		var core := Shapes.glow(Color("ffd9c9"))
		l.box(Vector3(0, t.y0, 0), Vector3(absf(a.x) * 2.0 - 10.0, 0.55, 0.5), core)
		for y: float in [-0.5, 0.5]:
			l.box(Vector3(0, t.y0 + y, 0), Vector3(absf(a.x) * 2.0 - 10.0, 0.28, 0.6), bar)
		return l.mesh()
	if _meshes.has(t.kind):
		return _meshes[t.kind]
	var s := Shapes.new()
	var hot := Shapes.glow(EMBER)
	var pale := Shapes.glow(Color("ffd9a0"))
	match t.kind:
		"wasp":   # these face you, so their front is +z
			s.body([[2.0, 0, 0.05, 0.05], [0.9, 0, 0.65, 0.5], [-0.6, 0, 0.8, 0.6], [-1.8, 0, 0.25, 0.25]], [HULL], 6)
			s.ball(Vector3(0, 0.05, 1.15), 0.42, hot)
			for side: float in [-1.0, 1.0]:
				s.slab(PackedVector3Array([Vector3(0.5 * side, 0, 0.7), Vector3(2.6 * side, 1.1, 1.4), Vector3(2.3 * side, 0.9, -0.6), Vector3(0.5 * side, 0, -1.3)]), Vector3(0, 0.16, 0), PLUM)
				s.slab(PackedVector3Array([Vector3(0.4 * side, -0.1, 0.5), Vector3(1.6 * side, -1.1, 0.9), Vector3(1.3 * side, -0.9, -0.7), Vector3(0.4 * side, -0.1, -1.0)]), Vector3(0, 0.14, 0), INK)
				s.box(Vector3(2.45 * side, 1.0, 0.6), Vector3(0.18, 0.3, 1.2), hot)
		"lancer":
			s.body([[4.2, 0, 0.04, 0.04], [1.5, 0, 0.5, 0.5], [-1.5, 0, 0.85, 0.7], [-3.0, 0, 0.5, 0.4]], [Color("7a6f9c"), HULL, PLUM], 6)
			for k in 4:
				var turn := Basis(Vector3.BACK, TAU * k / 4.0 + PI / 4.0)
				s.slab(PackedVector3Array([turn * Vector3(0.4, 0, 1.0), turn * Vector3(2.4, 0, -2.0), turn * Vector3(2.0, 0, -3.2), turn * Vector3(0.4, 0, -2.0)]), turn * Vector3(0, 0.16, 0), PLUM)
				s.box(turn * Vector3(0.62, 0, 0.6), Vector3(0.2, 0.2, 2.4), hot)
		"turret":
			s.loft([Shapes.ring(Vector3(0, -3, 0), Vector3.RIGHT * 2.6, Vector3.BACK * 2.6, 6), Shapes.ring(Vector3(0, 0, 0), Vector3.RIGHT * 2.0, Vector3.BACK * 2.0, 6), Shapes.ring(Vector3(0, 0.6, 0), Vector3.RIGHT * 1.7, Vector3.BACK * 1.7, 6)], [INK, HULL])
			s.ball(Vector3(0, 1.0, 0), 1.35, HULL)
			s.ball(Vector3(0, 1.5, 1.0), 0.5, hot)
			for side: float in [-0.5, 0.5]:
				s.box(Vector3(side, 1.9, 1.6), Vector3(0.32, 0.32, 3.0), INK, Basis(Vector3.RIGHT, -0.5))
		"relay":
			for k in 3:
				var a := TAU * k / 3.0
				s.loft([Shapes.ring(Vector3(cos(a) * 3.0, -5, sin(a) * 3.0), Vector3.RIGHT * 0.4, Vector3.BACK * 0.4, 5), Shapes.ring(Vector3(cos(a) * 0.8, 1, sin(a) * 0.8), Vector3.RIGHT * 0.3, Vector3.BACK * 0.3, 5)], [INK])
			s.loft([Shapes.ring(Vector3(0, -1.5, 0), Vector3.RIGHT * 1.0, Vector3.BACK * 1.0, 8), Shapes.ring(Vector3(0, 1.0, 0), Vector3.RIGHT * 1.9, Vector3.BACK * 1.9, 8), Shapes.ring(Vector3(0, 1.7, 0), Vector3.RIGHT * 1.6, Vector3.BACK * 1.6, 8)], [HULL, PLUM])
			s.ball(Vector3(0, 3.0, 0), 1.5, hot)
			s.ball(Vector3(0, 3.2, 0.9), 0.75, pale)
			for side: float in [-1.0, 1.0]:
				s.slab(PackedVector3Array([Vector3(1.4 * side, 1.4, 0), Vector3(3.1 * side, 4.0, 0), Vector3(2.5 * side, 5.6, 0), Vector3(2.1 * side, 3.4, 0)]), Vector3(0, 0, 0.35), PLUM)
			s.box(Vector3(0, 6.2, 0), Vector3(0.2, 3.0, 0.2), INK)
			s.ball(Vector3(0, 7.8, 0), 0.35, pale)
		"seeker":
			s.body([[1.4, 0, 0.05, 0.05], [0.7, 0, 0.35, 0.35], [-1.6, 0, 0.35, 0.35]], [Color("ff5040"), Color("d9d2e6")], 6)
			s.box(Vector3(0, 0, -1.4), Vector3(1.8, 0.1, 0.6), INK)
			s.box(Vector3(0, 0, -1.4), Vector3(0.1, 1.8, 0.6), INK)
			s.ball(Vector3(0, 0, 0.5), 0.5, Shapes.glow(Color("ff4030")))
		"crate", "repair":
			var col := Color("f2b53a") if t.kind == "crate" else Color("f4f7f2")
			s.box(Vector3.ZERO, Vector3(2.4, 2.4, 2.4), col)
			var mark := Shapes.glow(Color("c8322b"))
			for turn: float in [0.0, PI / 2.0]:
				var b := Basis(Vector3.UP, turn)
				s.box(Vector3.ZERO, b * Vector3(1.6, 0.55, 2.5), mark)
				if t.kind == "repair":
					s.box(Vector3.ZERO, b * Vector3(0.55, 1.6, 2.5), mark)
		"pod":
			s.loft([Shapes.ring(Vector3(0, 0, -3.0), Vector3.RIGHT * 2.0, Vector3.UP * 2.0, 8), Shapes.ring(Vector3(0, 0, 0), Vector3.RIGHT * 3.4, Vector3.UP * 3.4, 8), Shapes.ring(Vector3(0, 0, 2.4), Vector3.RIGHT * 2.9, Vector3.UP * 2.9, 8)], [PLUM, HULL])
			s.loft([Shapes.ring(Vector3(0, 0, 2.3), Vector3.RIGHT * 2.1, Vector3.UP * 2.1, 8), Shapes.ring(Vector3(0, 0, 3.0), Vector3.RIGHT * 1.6, Vector3.UP * 1.6, 8)], [hot])
			s.ball(Vector3(0, 0, 2.9), 0.9, pale)
		"core":
			s.loft([Shapes.ring(Vector3(0, 0, -9), Vector3.RIGHT * 4.0, Vector3.UP * 2.5, 8), Shapes.ring(Vector3(0, 0, -3), Vector3.RIGHT * 9.0, Vector3.UP * 5.4, 8), Shapes.ring(Vector3(0, 0, 2), Vector3.RIGHT * 7.4, Vector3.UP * 5.0, 8), Shapes.ring(Vector3(0, 0, 4), Vector3.RIGHT * 4.4, Vector3.UP * 4.0, 8)], [INK, HULL, PLUM])
			for side: float in [-1.0, 1.0]:   # the claws that hold it over the river
				s.slab(PackedVector3Array([Vector3(6.0 * side, 1.0, 0), Vector3(16.0 * side, 5.5, -2), Vector3(18.5 * side, 1.0, -1), Vector3(14.0 * side, 2.0, 0), Vector3(7.5 * side, -3.0, 0)]), Vector3(0, 0, 1.6), PLUM)
				s.slab(PackedVector3Array([Vector3(18.5 * side, 1.4, -1), Vector3(19.6 * side, -5.0, 1.5), Vector3(17.2 * side, -9.5, 3.0), Vector3(16.6 * side, 0.6, -1)]), Vector3(0, 0, 1.3), INK)
				s.slab(PackedVector3Array([Vector3(3.0 * side, -4.0, 1), Vector3(5.6 * side, -5.0, 0), Vector3(4.6 * side, -13.0, 3), Vector3(3.6 * side, -11.0, 3)]), Vector3(0, 0, 1.2), INK)
				s.box(Vector3(5.6 * side, 3.4, 2.2), Vector3(1.6, 0.5, 0.8), hot)
				s.box(Vector3(5.6 * side, -3.2, 2.2), Vector3(1.6, 0.5, 0.8), hot)
			s.box(Vector3(0, 6.5, -1), Vector3(2.2, 6.0, 2.2), PLUM)
		"heart":
			s.ball(Vector3.ZERO, 3.3, hot)
			s.ball(Vector3(-0.5, 0.6, 1.5), 1.9, pale)
		"lid":   # the shutter over the core until the pods are gone
			s.loft([Shapes.ring(Vector3(0, 0, 0), Vector3.RIGHT * 3.6, Vector3.UP * 3.6, 6), Shapes.ring(Vector3(0, 0, 1.4), Vector3.RIGHT * 2.4, Vector3.UP * 2.4, 6)], [Color("8b82a8")])
			s.box(Vector3(0, 0, 1.5), Vector3(4.4, 0.3, 0.3), INK)
	_meshes[t.kind] = s.mesh()
	return _meshes[t.kind]


## Seven-sided lumps of layered stone along each part
func _rock_mesh(t: DeepSim.Thing) -> ArrayMesh:
	var s := Shapes.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = int(t.x * 7.0 + sim.dist)
	var chain: Array = []
	var arch := t.parts.size() > 6
	if arch:   # the ring itself is one piece, so that it has no seams
		var line: Array[Vector2] = [t.parts[0][0]]
		for i in t.parts.size() - 2:
			line.append(t.parts[i][1])
		chain.append([line, t.parts[0][2]])
		chain.append([[t.parts[-2][0], t.parts[-2][1]], t.parts[-2][2]])
		chain.append([[t.parts[-1][0], t.parts[-1][1]], t.parts[-1][2]])
	else:
		for part: Array in t.parts:
			var a: Vector2 = part[0]
			var b: Vector2 = part[1]
			var n := maxi(2, int(a.distance_to(b) / 5.0))
			var line: Array[Vector2] = []
			for i in n + 1:
				line.append(a.lerp(b, float(i) / n))
			chain.append([line, part[2]])
	for c: Array in chain:
		var line: Array = c[0]
		var rings := []
		var cols := []
		for i in line.size():
			var way: Vector2 = ((line[mini(i + 1, line.size() - 1)] as Vector2) - line[maxi(i - 1, 0)]).normalized()
			var across := Vector3(way.y, -way.x, 0)
			var ring := PackedVector3Array()
			var fat: float = c[1] * (luck.randf_range(0.94, 1.12))
			for j in 7:
				var a := TAU * j / 7.0
				var r := fat * luck.randf_range(0.9, 1.08)
				ring.append(Vector3(line[i].x, line[i].y, 0) + across * cos(a) * r + Vector3.BACK * sin(a) * r)
			rings.append(ring)
			cols.append(STRATA[(i * 2 + 1) % STRATA.size()].lightened(0.16))
		s.loft(rings, cols)
	return s.mesh()


func _place_things(now: float) -> void:
	var alive := {}
	for t in sim.things:
		if t.parts and t.z < -13.0:
			continue
		alive[t] = true
		if not _nodes.has(t):
			var made := _model(_shape(t), self)
			if t.kind == "core":
				for extra: String in ["heart", "lid"]:
					var part := DeepSim.Thing.new()
					part.kind = extra
					_model(_shape(part), made, Vector3(0, 0, 3.4))
			if t.kind in ["wasp", "lancer", "turret", "relay"]:
				made.scale = Vector3.ONE * 1.55
			_nodes[t] = made
		var n: MeshInstance3D = _nodes[t]
		var hit: Material = _white if t.flash > 0.0 else _skin
		if t.parts:
			n.position = Vector3(0, t.y - t.y0 if t.move else 0.0, -t.z)
			continue
		n.position = Vector3(t.x, t.y, -t.z)
		match t.kind:
			"wasp":
				n.rotation = Vector3(-0.1, PI if t.age > 9.0 else 0.0, clampf(-t.vx / 18.0, -0.9, 0.9))
				n.material_override = hit
			"lancer":
				n.rotation.z = now * (9.0 if t.charge >= 1.1 else 1.2 + t.charge * 5.0)
				n.material_override = hit
			"turret":
				n.rotation.y = clampf((sim.at.x - t.x) / maxf(20.0, t.z), -0.8, 0.8)
				n.material_override = hit
			"relay":
				n.rotation.y = now * 0.9
				n.material_override = hit
			"crate", "repair":
				n.rotation = Vector3(0.3, now * 2.0, 0)
			"pod":
				n.rotation.z = now * 0.8
				n.material_override = hit
			"core":
				n.rotation = Vector3(sim.won_for * 0.25, 0, clampf(-t.vx / 30.0, -0.3, 0.3) + sim.won_for * 0.12)
				n.get_child(0).material_override = hit
				n.get_child(0).scale = Vector3.ONE * (1.0 + 0.06 * sin(now * 7.0))
				n.get_child(1).visible = not sim.pods.is_empty()
	for t: DeepSim.Thing in _nodes.keys():
		if not alive.has(t):
			_nodes[t].queue_free()
			_nodes.erase(t)


# ---- Bullets, fire and smoke

var _n := 0

func _spot(at: Vector3, r: float, col: Color, kind := 0.0) -> void:
	if _n >= _spots.instance_count or r <= 0.0:
		return
	_spots.set_instance_transform(_n, Transform3D(Basis.from_scale(Vector3.ONE * r), at))
	_spots.set_instance_color(_n, col)
	_spots.set_instance_custom_data(_n, Color(kind, 0, 0, 0))
	_n += 1


func _dart(from: Vector3, to: Vector3, thick: float, col: Color) -> void:
	if _n >= _darts.instance_count or from.distance_squared_to(to) < 0.01:
		return
	var way := to - from
	var up := Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT
	var turn := Basis.looking_at(way, up)
	_darts.set_instance_transform(_n, Transform3D(turn * Basis.from_scale(Vector3(thick, thick, way.length())), (from + to) / 2.0))
	_darts.set_instance_color(_n, Shapes.glow(col))
	_n += 1


func _place_spots(went: float) -> void:
	_n = 0
	for b in sim.bits:
		var k := b.age / b.life
		var at := Vector3(b.x, b.y, -b.z)
		match b.kind:
			"smoke":
				_spot(at, b.r * (0.6 + k * 1.3), Color(0.24, 0.18, 0.28, 0.75 * (1.0 - k)))
			"fire":
				_spot(at, b.r * (0.7 + k * 0.5) * (1.0 - k * 0.6), Color("ffd25c").lerp(Color("e0402a"), k))
			"flash":
				_spot(at, b.r * (0.8 + k * 0.4), Color(1, 0.97, 0.85, 1.0 - k * 0.5))
			"spark":
				_spot(at, b.r * (1.0 - k), Color("ffe48a"))
			"ring":
				_spot(at, b.r * (0.3 + k), Color(1, 0.93, 0.75, 0.8 * (1.0 - k)), 1.0)
			"trail":
				_spot(at, b.r * (0.5 + k), Color(1, 0.96, 0.92, 0.7 * (1.0 - k)))
			"spray":
				_spot(at, b.r * (1.0 - k * 0.5), Color(0.92, 0.99, 1.0, 0.85 * (1.0 - k)))
	for b in sim.bolts:
		_spot(Vector3(b.x, b.y, -b.z), 1.0, Color("ff5a2c"), 2.0)
	if sim.p.muzzle > 0.0 and _plane.visible:
		for side: float in [-1.0, 1.0]:
			_spot(Vector3(sim.at.x + side * 0.8, sim.at.y - 0.1, -1.6), 0.45, Color("ffe9a0"))
	_spots.visible_instance_count = _n

	_n = 0
	for s in sim.tracers:
		var at := Vector3(s.x, s.y, -s.z)
		_dart(at, at + Vector3(-s.vx, -s.vy, DeepSim.TRACER_SPEED) * 0.018, 0.2, Color("fff0a0"))
	for m in sim.missiles:
		_dart(Vector3(m.x, m.y, -m.z), Vector3(m.x, m.y, -m.z + 2.4), 0.45, Color("f4f7f2"))
	for t in sim.things:
		if t.kind == "lancer" and t.charge > 0.0 and t.charge < 1.1:
			var from := Vector3(t.x, t.y, -t.z)
			var end := Vector3(t.x0, t.y0, 4.0)
			for k in 10:
				_dart(from.lerp(end, k / 10.0), from.lerp(end, (k + 0.75) / 10.0), 0.1 + t.charge * 0.28, Color("ff2a35"))
	if not sim.calm:   # dust that streaks past
		for i in _streaks.size():
			_streaks[i].z += went * 1.2
			if _streaks[i].z > 14.0:
				_streaks[i] = Vector3(sim.at.x + randf_range(-20, 20), clampf(sim.at.y + randf_range(-16, 22), 2.0, 70.0), randf_range(-170, -90))
			_dart(_streaks[i], _streaks[i] + Vector3(0, 0, 3.4), 0.055, Color(1, 0.95, 0.85))
	_darts.visible_instance_count = _n
