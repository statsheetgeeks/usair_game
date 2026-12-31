extends Node3D
## Shows a mission flown from behind the plane in 3D. It only reads the game's state (deep_sim.gd) and never
## changes it. The camera is worked out from where the plane is, every time, with nothing left over from the
## last picture, so the two can't fall out of step.

const BACK := 17.0                 ## how far the camera is behind the plane
const FAR := 1500.0
const HAZE := Color("dcebe6")
const SEA := Color("2f7396")
const INK := Color("20303a")

const HEAD := """shader_type spatial;
render_mode unshaded, world_vertex_coords%s;
uniform vec3 haze = vec3(0.863, 0.922, 0.902);
varying float far;
float fog(float d) { return smoothstep(160.0, 1150.0, d) * 0.92; }
"""
const SKIN := """
void vertex() { far = -VERTEX.z; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = dot(n, normalize(vec3(-0.5, 0.75, 0.42)));
	float lit = d > 0.45 ? 1.0 : d > 0.0 ? 0.83 : 0.62;
	vec3 c = COLOR.rgb * lit;
	if (d <= 0.0) c = mix(c, vec3(0.10, 0.22, 0.38), 0.24);
	c = mix(c, COLOR.rgb, 1.0 - COLOR.a);
	ALBEDO = mix(c, haze, fog(far));
}"""
const EDGE := """
uniform float width = 0.06;
void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(UV.x, UV.y, UV2.x, 0.0)).xyz);
	far = -VERTEX.z;
	VERTEX += n * width * (1.0 + clamp(far, 0.0, 260.0) * 0.016);
}
void fragment() {
	if (far < -8.0) discard;
	ALBEDO = mix(vec3(0.08, 0.12, 0.16), haze, fog(far));
}"""
## The pattern repeats every 512 meters, so that it can go on forever without a jump, and it fades out in the
## distance, where it would only flicker.
const WATER := """
uniform float dist = 0.0;
uniform float clock = 0.0;
varying vec2 spot;
void vertex() { far = -VERTEX.z; spot = vec2(VERTEX.x, dist - VERTEX.z) * 0.012271846; }
void fragment() {
	float w = sin(spot.y * 34.0 + sin(spot.x * 41.0 + spot.y * 9.0) * 1.7 + clock) + sin(spot.x * 73.0 - spot.y * 23.0 - clock * 1.3);
	float w2 = sin(spot.y * 17.0 - clock * 0.6 + sin(spot.x * 13.0) * 1.2);
	float near = 1.0 - smoothstep(60.0, 330.0, far);
	vec3 c = mix(vec3(0.165, 0.42, 0.565), vec3(0.20, 0.475, 0.615), smoothstep(-0.05, 0.05, w2) * (1.0 - smoothstep(200.0, 700.0, far)));
	c = mix(c, vec3(0.28, 0.56, 0.68), smoothstep(0.62, 0.72, w) * near);
	c = mix(c, vec3(0.80, 0.93, 0.94), smoothstep(1.66, 1.74, w) * near);
	ALBEDO = mix(c, haze, fog(far));
}"""
const SKY := """shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() { ALBEDO = COLOR.rgb; }"""
const CLOUD := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D pic : filter_linear_mipmap;
void fragment() { vec4 c = texture(pic, UV); ALBEDO = mix(c.rgb, vec3(0.92, 0.95, 0.93), 0.35); ALPHA = c.a * COLOR.a; }"""
const SPOT := """
varying vec4 kind;
void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	far = -mid.z;
	kind = INSTANCE_CUSTOM;
	vec2 q = (UV - 0.5) * 2.0;
	if (kind.x > 2.5 || kind.x > 0.5 && kind.x < 1.5) VERTEX = mid + vec3(q.x * size, 0.0, q.y * size * 1.5);
	else VERTEX = mid + (INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y) * size;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float soft = 1.0 - smoothstep(0.9, 1.0, r);
	vec3 c = COLOR.rgb;
	float a = COLOR.a * soft * smoothstep(9.0, 17.0, far);   // nothing may cover the picture from close by
	if (kind.x > 0.5 && kind.x < 1.5) a *= smoothstep(0.70, 0.80, r);
	if (kind.x > 1.5 && kind.x < 2.5) { c = mix(vec3(1.0, 0.98, 0.85), c, smoothstep(0.42, 0.56, r)); c = mix(c, vec3(0.35, 0.05, 0.1), smoothstep(0.80, 0.88, r)); }
	ALBEDO = mix(c, haze, fog(far));
	ALPHA = a;
}"""
const GLASS := """
uniform vec4 tint = vec4(1.0);
void vertex() { far = -VERTEX.z; }
void fragment() { ALBEDO = mix(tint.rgb, haze, fog(far)); ALPHA = tint.a; }"""

var sim: DeepSim
var hud: Node2D                    ## the sights drawn over the picture
var button := Rect2()              ## where the red button is
var thumb: Array = []              ## where the steering thumb came down and where it is now
var camera := Camera3D.new()
var _skin: ShaderMaterial
var _bare: ShaderMaterial          ## the same without an outline
var _dark: ShaderMaterial          ## shadows on the sea
var _blur: ShaderMaterial          ## turning propellers
var _water: ShaderMaterial
var _meshes := {}
var _nodes := {}                   ## the model of each thing in the game
var _plane := Node3D.new()
var _shadow := MeshInstance3D.new()
var _sky := Node3D.new()
var _spots: MultiMesh
var _darts: MultiMesh
var _caps: Array[Vector3] = []     ## white caps on the waves, which show the speed
var _last := 0.0
var _time := 0.0
var _warm := 0                     ## pictures left in which every model is shown once, so that none is late


func _init() -> void:
	visible = false
	set_process(false)


## Make everything the first time a mission with depth is opened, so nothing has to be made in flight.
func _build() -> void:
	_skin = _shader(HEAD % "" + SKIN)
	_bare = _shader(HEAD % "" + SKIN)
	_skin.next_pass = _shader(HEAD % ", cull_front" + EDGE)
	_water = _shader(HEAD % "" + WATER)
	_dark = _shader(HEAD % ", cull_disabled" + GLASS.replace("ALPHA = tint.a;", ""))
	_dark.set_shader_parameter("tint", Color(0.10, 0.29, 0.41))
	_blur = _shader(HEAD % ", cull_disabled, depth_draw_never" + GLASS)
	_blur.set_shader_parameter("tint", Color(0.93, 0.95, 0.9, 0.3))
	add_child(camera)
	camera.fov = 74
	camera.far = FAR + 200.0
	camera.near = 1.0
	_make_sky()

	var water := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(3200, FAR + 60.0)
	sheet.subdivide_depth = 12
	sheet.subdivide_width = 6
	water.mesh = sheet
	water.position = Vector3(0, 0, -FAR / 2.0 + 30.0)
	water.material_override = _water
	add_child(water)

	add_child(_plane)
	_model(_shape("b26"), _plane)
	for side: float in [-1.0, 1.0]:
		_disc(_plane, Vector3(1.32 * side, 0.02, -1.95), 0.86)
	_shadow.mesh = _shape("b26")
	_shadow.material_override = _dark
	add_child(_shadow)

	_spots = _crowd(QuadMesh.new(), _shader(HEAD % ", cull_disabled, depth_draw_never" + SPOT), 500)
	var dart := BoxMesh.new()
	dart.size = Vector3.ONE
	_darts = _crowd(dart, _bare, 200)
	for i in 70:
		_caps.append(Vector3(randf_range(-90, 90), 0.1, randf_range(-420, 20)))
	hud = preload("res://scripts/deep_hud.gd").new()
	hud.view = self


func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


## A dome colored at its corners, which is light work for a phone, a low sun and a row of clouds
func _make_sky() -> void:
	add_child(_sky)
	var bands := [[-0.05, HAZE], [0.0, HAZE], [0.05, Color("cfe6e6")], [0.14, Color("a5d3e2")], [0.32, Color("6cb2d8")], [0.6, Color("3f8dc6")], [1.0, Color("2b6fae")]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in bands.size() - 1:
		for j in 24:
			var corner := func(b: int, k: int) -> void:
				var up: float = asin(clampf(bands[b][0], -1.0, 1.0))
				var a := TAU * k / 24.0
				st.set_color(bands[b][1])
				st.add_vertex(Vector3(cos(up) * sin(a), sin(up), -cos(up) * cos(a)) * (FAR - 40.0))
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				corner.call(c[0], c[1])
	var dome := MeshInstance3D.new()
	dome.mesh = st.commit()
	dome.material_override = _shader(SKY)
	dome.sorting_offset = -900.0
	_sky.add_child(dome)
	var sun := MeshInstance3D.new()
	var round := SphereMesh.new()
	round.radius = 48.0
	round.height = 96.0
	sun.mesh = round
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("fff8dc")
	sun.material_override = glow
	sun.position = Vector3(-250, 380, -1290)
	_sky.add_child(sun)
	var puffs := _shader(CLOUD)
	puffs.set_shader_parameter("pic", preload("res://art/front/cloud.png"))
	for c: Array in [[-420, 120, 620], [180, 95, 460], [560, 165, 760], [-60, 250, 420], [-760, 210, 640], [330, 330, 520]]:
		var cloud := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2(c[2], c[2] * 0.36)
		cloud.mesh = card
		cloud.material_override = puffs
		cloud.position = Vector3(c[0], c[1], -1330.0 + c[1] * 0.2)
		cloud.sorting_offset = -800.0
		_sky.add_child(cloud)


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
	node.custom_aabb = AABB(Vector3(-400, -50, -900), Vector3(800, 400, 1000))
	add_child(node)
	return many


## Show a mission, or nothing. The sights are drawn over it by deep_hud.gd, as a child of the layer given.
func open(to: DeepSim, layer: Node) -> void:
	if to and _skin == null:
		_build()
		layer.add_child(hud)
		layer.move_child(hud, 0)
		_warm = 4
	sim = to
	for n: Node in _nodes.values():
		n.queue_free()
	_nodes.clear()
	_last = 0.0
	if hud:
		hud.sim = to


## behind is true while a page covers the picture. The first pictures are drawn there, out of sight.
func show_view(on: bool, behind := false) -> void:
	var draw := on or behind and _warm > 0
	visible = draw
	set_process(draw)
	get_viewport().disable_3d = not draw
	get_viewport().msaa_3d = Viewport.MSAA_2X if draw else Viewport.MSAA_DISABLED
	# Phones with very sharp screens draw the 3D part a little smaller, to stay fast
	var wide := minf(get_window().size.x, get_window().size.y)
	get_viewport().scaling_3d_scale = clampf(1080.0 / maxf(1.0, wide), 0.6, 1.0) if draw else 1.0
	if hud:
		hud.visible = on
	if draw:
		camera.make_current()


## Where a spot in the game is on the screen, or a spot far off it when it is behind the camera
func on_screen(x: float, y: float, z: float) -> Vector2:
	var at := Vector3(x, y, -z)
	if camera.is_position_behind(at):
		return Vector2(-9999, -9999)
	return camera.unproject_position(at)


func _process(dt: float) -> void:
	if sim == null:
		return
	if _warm > 0:
		_warm_up()
		return
	place(dt)


func _warm_up() -> void:
	_warm -= 1
	var kinds := ["scout", "destroyer", "carrier", "crate", "repair", "torpedo"]
	if _warm > 0:
		camera.position = Vector3(0, 12, BACK)
		for k: String in kinds:
			if not _nodes.has(k):
				_nodes[k] = _model(_shape(k), self, Vector3(0, 8, -60))
		_n = 0
		for k in 4:
			_spot(Vector3(0, 6, -40), 1.0, Color.WHITE, k)
		_spots.visible_instance_count = _n
		_n = 0
		_dart(Vector3(0, 5, -30), Vector3(0, 5, -34), 0.2, Color.WHITE)
		_darts.visible_instance_count = _n
	else:
		for k: String in kinds:
			if _nodes.has(k):   # another mission may have been opened meanwhile
				_nodes[k].queue_free()
				_nodes.erase(k)
		if hud and not hud.visible:
			show_view(false)


## Put everything where the game says it is now.
func place(dt: float) -> void:
	_time += dt
	_move_camera()
	_water.set_shader_parameter("dist", fposmod(sim.dist, 512.0))
	_water.set_shader_parameter("clock", fposmod(_time, TAU * 10.0))
	_place_plane()
	_place_things()
	_place_spots()


func _move_camera() -> void:
	# The plane drifts a little toward the side it is steering to, which shows where it is going
	var at := Vector3(sim.at.x * 0.9 - sim.vel.x * 0.03, sim.at.y * 0.9 + 4.6 - sim.vel.y * 0.04, BACK)
	var away := maxf(0.0, sim.won_for)
	at += Vector3(0, smoothstep(0.0, 3.6, away) * 2.0, smoothstep(0.0, 3.6, away) * 14.0)
	if sim.shake > 0.05 and not sim.calm:   # a quick sway that dies away, not a jump to a new spot each time
		at += Vector3(sin(_time * 41.0), sin(_time * 53.0 + 1.0), 0) * sim.shake * 0.07
	camera.position = at
	camera.rotation = Vector3(-0.1, 0, 0.0 if sim.calm else -sim.p.bank * 0.07)
	_sky.position = Vector3(at.x, 0, at.z)


func _place_plane() -> void:
	_plane.visible = sim.dead_for == 0.0
	_plane.position = Vector3(sim.at.x, sim.at.y, 0)
	_plane.rotation = Vector3(clampf(sim.vel.y / 45.0, -0.4, 0.4), -sim.p.bank * 0.2, -sim.p.bank * 0.75)
	_shade(_shadow, _plane, 1.0)
	_shadow.visible = _plane.visible


## The same shape laid flat on the sea
func _shade(shadow: Node3D, of: Node3D, size: float) -> void:
	var flat := Basis(of.basis.x * Vector3(1, 0, 1), of.basis.y * Vector3(1, 0, 1), of.basis.z * Vector3(1, 0, 1))
	flat.y += Vector3(0, 0.004, 0)
	shadow.transform = Transform3D(flat * size, Vector3(of.position.x, 0.12, of.position.z))


# ---- Models

func _model(mesh: Mesh, to: Node3D, at := Vector3.ZERO, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat else _skin
	m.position = at
	to.add_child(m)
	return m


## A turning propeller, seen as a pale disc
func _disc(to: Node3D, at: Vector3, r: float) -> void:
	if not _meshes.has("disc"):
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 0.01
		c.radial_segments = 24
		c.rings = 1
		_meshes.disc = c
	var m := _model(_meshes.disc, to, at, _blur)
	m.rotation.x = PI / 2.0
	m.scale = Vector3(r, 1, r)


## The models use the colors of the pictures in the first Midway. Forward is -z.
func _shape(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var s := Shapes.new()
	var white := Color("f2f4ee")
	var gray := Color("77807f")
	var deck := Color("b08f5c")
	var hull := Color("5a6266")
	var pale := Color("98a3a8")
	match kind:
		"b26":
			var olive := Color("83864f")
			var dark := Color("6b6f42")
			var blue := Color("2a62a8")
			s.body([[-3.75, 0.0, 0.1, 0.1], [-3.45, 0.0, 0.34, 0.34], [-2.7, 0.04, 0.5, 0.52], [-1.2, 0.06, 0.55, 0.58], [0.6, 0.06, 0.53, 0.56], [2.0, 0.1, 0.36, 0.4], [3.3, 0.18, 0.12, 0.2]],
				[Color("cfe0e6"), olive, olive, olive, olive, dark], 12)
			s.body([[-2.6, 0.5, 0.1, 0.06], [-2.2, 0.62, 0.32, 0.22], [-1.5, 0.66, 0.32, 0.24], [-1.1, 0.6, 0.1, 0.08]], [Color("8fcbe0")], 10)
			s.ball(Vector3(0, 0.72, 0.9), 0.3, Color("8fcbe0"))
			s.box(Vector3(0, 0.86, 1.4), Vector3(0.07, 0.07, 0.8), INK)
			for side: float in [-1.0, 1.0]:
				s.slab(PackedVector3Array([Vector3(0.4 * side, 0.15, -1.05), Vector3(3.55 * side, 0.32, -0.72), Vector3(3.8 * side, 0.33, -0.45), Vector3(3.75 * side, 0.33, 0.1), Vector3(3.5 * side, 0.32, 0.2), Vector3(0.4 * side, 0.15, 0.55)]), Vector3(0, 0.17, 0), dark)
				for band: Array in [[2.32, 0.52, white], [2.42, 0.32, blue]]:   # the wide stripe near each tip
					s.slab(PackedVector3Array([Vector3((band[0]) * side, 0.255, -0.86), Vector3((band[0] + band[1]) * side, 0.28, -0.81), Vector3((band[0] + band[1]) * side, 0.28, 0.3), Vector3(band[0] * side, 0.255, 0.35)]), Vector3(0, 0.2 + (0.03 if band[2] == blue else 0.0), 0), band[2])
				var x := 1.32 * side
				s.body([[-1.95, 0.02, 0.1, 0.1], [-1.8, 0.02, 0.4, 0.42], [-1.4, 0.02, 0.45, 0.47], [0.2, 0.02, 0.4, 0.42], [1.15, 0.04, 0.12, 0.16]], [INK, pale, olive, olive], 10, x)
				s.slab(PackedVector3Array([Vector3(0.1 * side, 0.3, 2.35), Vector3(1.45 * side, 0.42, 2.6), Vector3(1.5 * side, 0.42, 3.05), Vector3(0.1 * side, 0.3, 3.2)]), Vector3(0, 0.12, 0), dark)
			s.slab(PackedVector3Array([Vector3(0, 0.35, 1.9), Vector3(0, 1.6, 2.75), Vector3(0, 1.6, 3.35), Vector3(0, 0.25, 3.35)]), Vector3(0.13, 0, 0), olive)
			s.body([[-2.0, -0.62, 0.05, 0.05], [-1.7, -0.62, 0.15, 0.15], [0.7, -0.62, 0.15, 0.15], [1.1, -0.62, 0.05, 0.05]], [Color("c8322b"), pale, pale], 8)
		"scout":
			var body := Color("cdd1bf")
			var under := Color("a9ae9c")
			s.body([[-2.3, 0, 0.3, 0.3], [-1.9, 0, 0.44, 0.44], [-1.2, 0, 0.44, 0.46], [-0.9, 0.02, 0.4, 0.44], [0.4, 0.04, 0.34, 0.38], [2.4, 0.12, 0.08, 0.14]], [INK, INK, body, body, body], 10)
			s.body([[-0.8, 0.42, 0.08, 0.05], [-0.4, 0.55, 0.24, 0.22], [0.3, 0.55, 0.24, 0.22], [0.9, 0.42, 0.06, 0.05]], [Color("8fcbe0")], 8)
			for side: float in [-1.0, 1.0]:
				s.slab(PackedVector3Array([Vector3(0.3 * side, -0.12, -0.95), Vector3(2.7 * side, 0.16, -0.62), Vector3(2.95 * side, 0.18, -0.3), Vector3(2.7 * side, 0.16, 0.12), Vector3(0.3 * side, -0.12, 0.5)]), Vector3(0, 0.13, 0), under)
				for band: Array in [[1.6, 0.6, white], [1.71, 0.38, Color("c8322b")]]:
					var h: float = 0.03 + (band[0] - 1.6) * 0.117
					s.slab(PackedVector3Array([Vector3(band[0] * side, h, -0.78), Vector3((band[0] + band[1]) * side, h + band[1] * 0.117, -0.72), Vector3((band[0] + band[1]) * side, h + band[1] * 0.117, 0.25), Vector3(band[0] * side, h, 0.32)]), Vector3(0, 0.17 + (0.03 if band[2] != white else 0.0), 0), band[2])
				s.slab(PackedVector3Array([Vector3(0.05 * side, 0.12, 1.75), Vector3(0.95 * side, 0.14, 1.95), Vector3(0.95 * side, 0.14, 2.3), Vector3(0.05 * side, 0.12, 2.4)]), Vector3(0, 0.09, 0), under)
			s.slab(PackedVector3Array([Vector3(0, 0.2, 1.5), Vector3(0, 0.95, 2.05), Vector3(0, 0.95, 2.4), Vector3(0, 0.15, 2.5)]), Vector3(0.09, 0, 0), body)
		"destroyer":   # bow toward you, which is +z
			_ship_hull(s, 14.0, 2.7, 3.0, hull, gray)
			for z: float in [8.0, -7.0, -10.0]:
				s.box(Vector3(0, 3.6, z), Vector3(1.9, 1.2, 1.9), pale)
				for side: float in [-0.35, 0.35]:
					s.box(Vector3(side, 3.9, z + (1.7 if z > 0 else -1.7)), Vector3(0.2, 0.2, 2.2), INK)
			s.box(Vector3(0, 4.4, 3.6), Vector3(2.9, 2.8, 3.4), pale)
			s.box(Vector3(0, 6.3, 3.3), Vector3(2.2, 1.2, 2.2), gray)
			s.box(Vector3(0, 6.4, 4.45), Vector3(1.8, 0.4, 0.1), INK)
			s.box(Vector3(0, 8.8, 2.8), Vector3(0.18, 4.4, 0.18), INK)
			s.box(Vector3(0, 9.4, 2.8), Vector3(2.4, 0.14, 0.14), INK)
			for z: float in [-0.6, -3.6]:
				s.loft([Shapes.ring(Vector3(0, 3, z), Vector3.RIGHT * 0.8, Vector3.BACK * 1.0, 8), Shapes.ring(Vector3(0, 6.2, z - 0.5), Vector3.RIGHT * 0.7, Vector3.BACK * 0.9, 8)], [gray])
				s.loft([Shapes.ring(Vector3(0, 6.2, z - 0.5), Vector3.RIGHT * 0.75, Vector3.BACK * 0.95, 8), Shapes.ring(Vector3(0, 6.9, z - 0.6), Vector3.RIGHT * 0.72, Vector3.BACK * 0.92, 8)], [INK])
		"carrier":   # she lies along x, with her bow to the right
			var bow := [[-30.0, 2.6, 0.0], [-28.0, 4.2, 0.0], [10.0, 4.6, 0.0], [24.0, 3.2, 0.0], [31.0, 0.3, 0.0]]
			for i in bow.size() - 1:
				var a: Array = bow[i]
				var b: Array = bow[i + 1]
				var inside := Vector3((a[0] + b[0]) / 2.0, 3, 0)
				for side: float in [-1.0, 1.0]:
					s.quad(Vector3(a[0], -0.5, a[1] * 0.8 * side), Vector3(b[0], -0.5, b[1] * 0.8 * side), Vector3(b[0], 6.2, b[1] * side), Vector3(a[0], 6.2, a[1] * side), hull, inside)
					s.quad(Vector3(a[0], -0.4, a[1] * 0.83 * side), Vector3(b[0], -0.4, b[1] * 0.83 * side), Vector3(b[0], 0.9, b[1] * 0.86 * side), Vector3(a[0], 0.9, a[1] * 0.86 * side), Color("7c3b34"), inside)
			s.quad(Vector3(-30, -0.5, -2.1), Vector3(-30, -0.5, 2.1), Vector3(-30, 6.2, 2.6), Vector3(-30, 6.2, -2.6), hull, Vector3.ZERO)
			for i in 11:
				s.box(Vector3(-25.0 + i * 4.6, 5.9, 4.7), Vector3(0.5, 2.4, 0.5), pale)
			s.box(Vector3(-1.5, 7.4, 0), Vector3(58, 0.8, 11.0), deck)
			s.box(Vector3(-1.5, 7.3, 0), Vector3(58.6, 0.5, 11.6), INK)
			s.box(Vector3(-1.5, 7.84, 0), Vector3(54, 0.06, 0.5), white)
			for x: float in [-19.0, -2.0, 15.0]:
				s.box(Vector3(x, 7.82, 0), Vector3(5.6, 0.05, 6.0), Color("93754a"))
			s.box(Vector3(6, 10.0, -4.6), Vector3(6.5, 4.6, 2.4), pale)
			s.box(Vector3(6.4, 13.0, -4.6), Vector3(4.2, 1.8, 2.0), gray)
			s.box(Vector3(6.4, 13.1, -3.55), Vector3(3.6, 0.5, 0.1), INK)
			s.box(Vector3(5.6, 17.0, -4.6), Vector3(0.24, 7.0, 0.24), INK)
			s.box(Vector3(5.6, 18.0, -4.6), Vector3(3.0, 0.2, 0.2), INK)
			s.loft([Shapes.ring(Vector3(-0.5, 7.5, -5.4), Vector3.RIGHT * 1.5, Vector3.BACK * 1.2, 8), Shapes.ring(Vector3(-2.0, 11.5, -6.0), Vector3.RIGHT * 1.3, Vector3.BACK * 1.1, 8)], [INK])
			for x: float in [-22.0, -10.0, 13.0, 21.0]:
				s.box(Vector3(x, 6.4, 6.1), Vector3(2.0, 0.9, 1.4), gray)
				s.box(Vector3(x, 7.1, 7.0), Vector3(0.22, 0.22, 1.9), INK, Basis(Vector3.RIGHT, -0.5))
		"crate", "repair":
			s.box(Vector3.ZERO, Vector3(2.6, 2.6, 2.6), Color("e2a94a") if kind == "crate" else white)
			var mark := Shapes.glow(Color("c8322b") if kind == "crate" else Color("2a62a8"))
			for turn: float in [0.0, PI / 2.0]:
				s.box(Vector3.ZERO, Basis(Vector3.UP, turn) * Vector3(1.8, 0.6, 2.7), mark)
				if kind == "repair":
					s.box(Vector3.ZERO, Basis(Vector3.UP, turn) * Vector3(0.6, 1.8, 2.7), mark)
		"torpedo":
			s.body([[-1.5, 0, 0.05, 0.05], [-1.2, 0, 0.24, 0.24], [-0.7, 0, 0.24, 0.24], [1.3, 0, 0.2, 0.2]], [Color("c8322b"), Color("c8322b"), pale], 8)
	_meshes[kind] = s.mesh()
	return _meshes[kind]


## A narrow hull along z with its bow at +z
func _ship_hull(s: Shapes, half: float, wide: float, tall: float, col: Color, top: Color) -> void:
	var rows := [[-half, 0.75, 0.0], [-half * 0.7, 1.0, 0.0], [half * 0.35, 1.0, 0.1], [half * 0.75, 0.6, 0.5], [half, 0.03, 1.1]]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var inside := Vector3(0, tall / 2.0, (a[0] + b[0]) / 2.0)
		for side: float in [-1.0, 1.0]:
			s.quad(Vector3(a[1] * wide * 0.75 * side, -0.5, a[0]), Vector3(b[1] * wide * 0.75 * side, -0.5, b[0] - (0.8 if i == 3 else 0.0)), Vector3(b[1] * wide * side, tall + b[2], b[0]), Vector3(a[1] * wide * side, tall + a[2], a[0]), col, inside)
		s.quad(Vector3(-a[1] * wide, tall + a[2], a[0]), Vector3(a[1] * wide, tall + a[2], a[0]), Vector3(b[1] * wide, tall + b[2], b[0]), Vector3(-b[1] * wide, tall + b[2], b[0]), top, inside)
	s.quad(Vector3(-wide * 0.56, -0.5, -half), Vector3(wide * 0.56, -0.5, -half), Vector3(wide * 0.75, tall, -half), Vector3(-wide * 0.75, tall, -half), col, Vector3.ZERO)


func _place_things() -> void:
	var alive := {}
	for t: Variant in sim.things + sim.fish:
		alive[t] = true
		if not _nodes.has(t):
			var made: MeshInstance3D = _model(_shape("torpedo" if t is DeepSim.Fish else t.kind), self)
			if t is DeepSim.Thing and t.kind == "scout":
				made.scale = Vector3.ONE * 1.25
				_disc(made, Vector3(0, 0, -2.35), 0.8)
				var under := _model(_shape("scout"), made, Vector3.ZERO, _dark)
				under.top_level = true
			_nodes[t] = made
		var n: MeshInstance3D = _nodes[t]
		if t is DeepSim.Fish:
			n.position = Vector3(t.x, 0.15, -t.z)
			continue
		n.position = Vector3(t.x, t.y, -t.z)
		match t.kind:
			"scout":
				# Its nose points the way it really goes, which is the way it seems to go plus your own speed
				var way := Vector3(t.vel.x, t.vel.y, -(t.vel.z + sim.ground_speed * 0.35))
				if way.length_squared() > 1.0:
					var turn := Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, -t.bank)
					n.basis = turn * 1.25
				_shade(n.get_child(1), n, 1.0)
			"destroyer":
				n.rotation = Vector3(t.sinking * 0.05, 0, t.sinking * 0.16)
				n.position.y += sin(_time * 1.1 + t.x) * 0.15
			"carrier":
				var k := smoothstep(0.0, 3.2, t.turning)
				n.rotation = Vector3(0, (0.0 if t.way > 0.0 else PI) + k * 0.95 * t.way, 0)
				n.rotate_object_local(Vector3.RIGHT, -k * (1.0 - k) * 0.35)
				n.scale = Vector3.ONE * 1.5
			"crate", "repair":
				n.rotation = Vector3(0.25, _time * 1.8, 0)
	for t: Variant in _nodes.keys():
		if not alive.has(t):
			_nodes[t].queue_free()
			_nodes.erase(t)


# ---- Bullets, fire, smoke and foam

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
	var turn := Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT)
	_darts.set_instance_transform(_n, Transform3D(turn * Basis.from_scale(Vector3(thick, thick, way.length())), (from + to) / 2.0))
	_darts.set_instance_color(_n, Shapes.glow(col))
	_n += 1


func _flip(v: Vector3) -> Vector3:
	return Vector3(v.x, v.y, -v.z)


func _place_spots() -> void:
	var went := maxf(0.0, sim.dist - _last) if _last > 0.0 and sim.dist - _last < 20.0 else 0.0
	_last = sim.dist
	_n = 0
	for i in _caps.size():
		_caps[i].z += went
		if _caps[i].z > 24.0:
			_caps[i] = Vector3(sim.at.x + randf_range(-90, 90), 0.1, _caps[i].z - 440.0)
		var fade := smoothstep(-416.0, -340.0, _caps[i].z)
		_spot(_caps[i], 0.55 + (i % 4) * 0.2, Color(0.86, 0.95, 0.96, 0.75 * fade), 3.0)
	for t in sim.things:   # the white water where a ship cuts the sea
		if t.kind == "carrier":
			for k in 9:
				_spot(Vector3(t.x + t.way * (45.0 - k * 11.0), 0.15, -t.z + 7.0 + sin(_time * 3.0 + k) * 0.3), 2.2 + k * 0.15, Color(0.93, 0.98, 0.98, 0.8), 3.0)
		elif t.kind == "destroyer":
			for k in 6:
				for side: float in [-1.0, 1.0]:
					_spot(Vector3(t.x + side * (0.7 + k * 0.75), 0.15, -t.z + 14.0 - k * 3.4), 0.9 + k * 0.13, Color(0.93, 0.98, 0.98, 0.8 - k * 0.09), 3.0)
	for s in sim.spouts:
		var at := Vector3(s.x, 0.2, -s.z)
		if s.age < DeepSim.Spout.WARN:   # a ring closes in where the shell will land
			var k := s.age / DeepSim.Spout.WARN
			_spot(at, 6.5 - k * 3.4, Color(1.0, 0.32, 0.22, 0.45 + 0.45 * k), 1.0)
			_spot(at, 2.3, Color(1.0, 0.32, 0.22, 0.35 * k), 0.0)
		else:
			var k := (s.age - DeepSim.Spout.WARN) / (DeepSim.Spout.LASTS - DeepSim.Spout.WARN)
			var tall := 14.0 * sin(minf(1.0, k * 1.25 + 0.12) * PI * 0.5) * (1.0 - smoothstep(0.7, 1.0, k))
			for j in 14:
				var up := j / 13.0
				_spot(at + Vector3(sin(j * 2.4) * 0.35, tall * up, 0), (2.2 - up * 1.2) * (1.0 - k * 0.3), Color(0.92, 0.98, 1.0, 0.95 * (1.0 - smoothstep(0.65, 1.0, k))))
	for b in sim.bits:
		var k := b.age / b.life
		var at := _flip(b.at)
		match b.kind:
			"smoke":
				_spot(at, b.r * (0.6 + k * 1.3), Color(0.2, 0.22, 0.25, 0.7 * (1.0 - k)))
			"fire":
				_spot(at, b.r * (0.7 + k * 0.5) * (1.0 - k * 0.6), Color("ffd25c").lerp(Color("e0402a"), k))
			"flash":
				_spot(at, b.r * (0.8 + k * 0.4), Color(1, 0.97, 0.85, 0.9 * (1.0 - k)))
			"spark":
				_spot(at, b.r * (1.0 - k), Color("ffe48a"))
			"foam":
				_spot(at, b.r * (0.8 + k * 0.6), Color(0.93, 0.98, 1.0, 0.9 * (1.0 - k)))
			"wake":
				_spot(at, b.r * (0.7 + k * 0.9), Color(0.93, 0.99, 1.0, 0.85 * (1.0 - k)), 3.0)
	for b in sim.bolts:
		_spot(_flip(b.at), 0.9, Color("ff5a2c"), 2.0)
	_spots.visible_instance_count = _n

	_n = 0
	for s in sim.tracers:
		_dart(_flip(s.at), _flip(s.at - s.vel * 0.02), 0.18, Color("fff0a0"))
	_darts.visible_instance_count = _n
