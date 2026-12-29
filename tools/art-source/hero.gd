extends SceneTree
## Models the two planes on the title page and renders them to art/front. It needs a display:
## godot --path . --script res://tools/art-source/hero.gd

const SKIN := """shader_type spatial;
render_mode unshaded;
void fragment() {
	vec3 n = normalize(NORMAL);
	float d = dot(n, normalize(vec3(-0.45, 0.8, 0.45)));
	float lit = d > 0.45 ? 1.0 : d > -0.05 ? 0.8 : 0.56;
	vec3 c = COLOR.rgb * lit;
	if (d > 0.9) c = mix(c, vec3(1.0), 0.35);
	if (d <= -0.05) c = mix(c, vec3(0.1, 0.22, 0.4), 0.22);
	ALBEDO = c;
}"""
const EDGE := """shader_type spatial;
render_mode unshaded, cull_front;
uniform float width = 0.035;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = vec3(0.06, 0.09, 0.13); }"""

var _skin := ShaderMaterial.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_skin.shader = Shader.new()
	_skin.shader.code = SKIN
	var edge := ShaderMaterial.new()
	edge.shader = Shader.new()
	edge.shader.code = EDGE
	_skin.next_pass = edge
	DirAccess.make_dir_recursive_absolute("res://art/front")
	var hero := {"body": Color("d3dbe0"), "nose": Color("c8322b"), "band": Color("1f4f9c"), "top": Color("4c5a45"), "tail": Color("c8322b")}
	await _shoot(hero, Vector3(14, -40, -30), Vector2i(1200, 900), 9.6, "hero")
	var enemy := {"body": Color("7c8a86"), "nose": Color("d9a326"), "band": Color("7c8a86"), "top": Color("56645f"), "tail": Color("56645f")}
	await _shoot(enemy, Vector3(30, -52, -20), Vector2i(600, 500), 10.5, "enemy")
	quit()


func _shoot(cols: Dictionary, turn: Vector3, size: Vector2i, across: float, file: String) -> void:
	var vp := SubViewport.new()
	vp.size = size * 2
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 58
	cam.position = Vector3(0, 0, across / 2.0 / tan(deg_to_rad(29)) * float(size.y) / size.x + 2.6)
	vp.add_child(cam)
	var plane := _plane(cols)
	plane.basis = Basis.from_euler(turn * PI / 180.0)
	vp.add_child(plane)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	img.save_png("res://art/front/%s.png" % file)
	# Where the propeller and the guns are in the picture, for front.gd
	for spot: Array in [["propeller", Vector3(0, 0, 3.95)], ["gun", Vector3(2.35, -0.3, 1.25)], ["gun", Vector3(-2.35, -0.3, 1.25)], ["far ahead", Vector3(0, 0, 12)],
			["blade", Vector3(1.75, 0, 3.95)], ["blade", Vector3(0, 1.75, 3.95)]]:
		print(file, " ", spot[0], " ", cam.unproject_position(plane.basis * (spot[1] as Vector3)) / 2.0 - size / 2.0)
	vp.queue_free()


## Forward is +z, up is +y, and lengths are in meters.
func _plane(cols: Dictionary) -> Node3D:
	var all := Node3D.new()
	var body := [[4.45, 0.0, 0.02, 0.02], [4.36, 0.0, 0.13, 0.13], [4.18, 0.0, 0.24, 0.24], [3.95, 0.0, 0.33, 0.33], [3.76, 0.0, 0.38, 0.39],
		[3.7, 0.0, 0.42, 0.46], [3.2, -0.01, 0.46, 0.54], [2.78, -0.02, 0.475, 0.58], [2.7, -0.02, 0.475, 0.585], [2.0, -0.03, 0.49, 0.63], [1.0, -0.03, 0.5, 0.68], [0.0, -0.02, 0.5, 0.7], [-1.0, 0.0, 0.47, 0.67],
		[-1.9, 0.04, 0.41, 0.58], [-2.6, 0.08, 0.35, 0.5], [-2.68, 0.08, 0.34, 0.49], [-3.1, 0.11, 0.3, 0.43], [-3.18, 0.11, 0.29, 0.42], [-4.2, 0.17, 0.19, 0.31], [-5.0, 0.2, 0.1, 0.22], [-5.35, 0.22, 0.03, 0.1]]
	all.add_child(_loft(_rings(body), func(i: int, a: float) -> Color:
		var z: float = body[i][0]
		if z > 2.75:
			return cols.nose
		if z > 0.9 and absf(a - PI / 2.0) < 0.62:
			return cols.top
		if z < -2.65 and z > -3.15:
			return cols.band
		return cols.body))
	var glass := [[1.25, 0.6, 0.05, 0.03], [0.95, 0.6, 0.26, 0.24], [0.5, 0.6, 0.33, 0.44], [0.0, 0.6, 0.34, 0.5], [-0.6, 0.57, 0.31, 0.44], [-1.2, 0.52, 0.23, 0.3], [-1.75, 0.48, 0.08, 0.12]]
	all.add_child(_loft(_rings(glass), func(i: int, _a: float) -> Color: return Color("7fc4e4") if i != 2 else Color("cfd8dd")))
	var scoop := [[0.15, -0.72, 0.02, 0.02], [0.1, -0.8, 0.27, 0.2], [-0.6, -0.78, 0.31, 0.27], [-1.5, -0.62, 0.28, 0.26], [-2.6, -0.4, 0.1, 0.12]]
	all.add_child(_loft(_rings(scoop), func(i: int, _a: float) -> Color: return Color("26323c") if i == 0 else cols.body))
	for side: float in [-1.0, 1.0]:
		# [out from the middle, height, front edge, back edge, thickness]
		var wing := []
		for out: float in [0.0, 0.9, 1.8, 2.7, 3.15, 3.2, 3.55, 3.6, 3.95, 4.0, 4.35, 4.4, 4.7, 4.9, 5.1, 5.25, 5.4, 5.5, 5.58, 5.64, 5.68, 5.7]:
			var k := out / 5.7
			var tip := _tip(out, 4.7, 5.72)
			var front := lerpf(1.75 if out < 0.5 else 1.5, 0.62, k)
			var back := lerpf(-1.25, -0.62, k)
			var mid := (front + back) / 2.0
			wing.append([out * side, -0.42 + out * 0.09, lerpf(mid, front, tip), lerpf(mid, back, tip), lerpf(0.36, 0.13, k) * tip])
		all.add_child(_surface(wing, side, func(i: int) -> Color:
			var out := absf(wing[i][0])
			if out > 3.17 and out < 3.57 or out > 3.97 and out < 4.37:
				return cols.band
			return Color.WHITE if out > 3.57 and out < 3.97 and cols.band != cols.body else cols.body, false))
		var fin := []
		for out: float in [0.0, 0.6, 1.2, 1.4, 1.6, 1.75, 1.85, 1.92, 1.96, 1.98]:
			var k := out / 1.98
			var tip := _tip(out, 1.4, 1.99)
			fin.append([out * side, 0.3, lerpf(-4.5, lerpf(-3.75, -4.15, k), tip), lerpf(-4.5, lerpf(-5.15, -5.05, k), tip), 0.13 * tip])
		all.add_child(_surface(fin, side, func(_i: int) -> Color: return cols.body, false))
	var tail := []
	for out: float in [0.1, 0.5, 0.9, 1.2, 1.35, 1.5, 1.6, 1.68, 1.73, 1.75]:
		var k := out / 1.75
		var tip := _tip(out, 1.0, 1.77)
		tail.append([out + 0.15, 0.0, lerpf(-4.9, lerpf(-3.35, -4.4, k), tip), lerpf(-4.9, lerpf(-5.5, -5.4, k), tip), 0.14 * tip])
	all.add_child(_surface(tail, 1.0, func(i: int) -> Color: return cols.tail if i > 1 else cols.body, true))
	for side: float in [-1.0, 1.0]:
		for g in 6:   # exhausts along the nose
			var pipe := _rings([[2.55 - g * 0.23, 0.2, 0.05, 0.05], [2.4 - g * 0.23, 0.2, 0.05, 0.05]])
			for r: PackedVector3Array in pipe:
				for i in r.size():
					r[i].x += side * 0.47
			all.add_child(_loft(pipe, func(_i: int, _a: float) -> Color: return Color("5b4a3c")))
		for g in 3:
			var x := side * (2.1 + g * 0.24)
			var y := -0.42 + absf(x) * 0.09
			var barrel := [[1.55, y, 0.02, 0.02], [1.0, y, 0.02, 0.02]]
			var rings := _rings(barrel)
			for r: PackedVector3Array in rings:
				for i in r.size():
					r[i].x += x
			all.add_child(_loft(rings, func(_i: int, _a: float) -> Color: return Color("26323c")))
	return all



## How wide a wing is near its rounded tip, from 1 down to 0
func _tip(out: float, from: float, to: float) -> float:
	return sqrt(1.0 - pow(maxf(0.0, (out - from) / (to - from)), 2.0))


func _rings(rows: Array) -> Array:
	var out := []
	for r: Array in rows:
		var ring := PackedVector3Array()
		for j in 32:
			var a := TAU * j / 32.0
			ring.append(Vector3(cos(a) * r[2], r[1] + sin(a) * r[3], r[0]))
		out.append(ring)
	return out


## A wing or a tail: a thin, rounded section at each distance from the middle
func _surface(rows: Array, side: float, col: Callable, upright: bool) -> MeshInstance3D:
	var out := []
	for r: Array in rows:
		var ring := PackedVector3Array()
		for j in 32:
			var a := TAU * j / 32.0
			var back := (1.0 - cos(a)) / 2.0     # 0 at the front edge and 1 at the back
			var thick: float = sin(a) * r[4] * (1.0 - back * 0.75) * 0.62
			var z := lerpf(r[2], r[3], back)
			ring.append(Vector3(thick, r[0], z) if upright else Vector3(r[0], r[1] + thick, z))
		out.append(ring)
	return _loft(out, func(i: int, a: float) -> Color:
		var flap: bool = i > 0 and i < out.size() - 7 and cos(a) < -0.5   # the moving parts at the back are a shade darker
		return (col.call(i) as Color).darkened(0.12 if flap else 0.0), side > 0.0 and not upright)


func _loft(rings: Array, col: Callable, flip := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = rings[0].size()
	var tri := func(a: Vector3, b: Vector3, c: Vector3, shade: Color) -> void:
		st.set_smooth_group(0)
		for v: Vector3 in ([a, c, b] if flip else [a, b, c]):
			st.set_color(shade)
			st.add_vertex(v)
	for i in rings.size() - 1:
		for j in n:
			var k := (j + 1) % n
			var shade: Color = col.call(i, TAU * (j + 0.5) / n)
			tri.call(rings[i][j], rings[i + 1][j], rings[i][k], shade)
			tri.call(rings[i][k], rings[i + 1][j], rings[i + 1][k], shade)
	for e: int in [0, rings.size() - 1]:
		var mid := Vector3.ZERO
		for v: Vector3 in rings[e]:
			mid += v / n
		for j in n:
			var k := (j + 1) % n
			var shade: Color = col.call(mini(e, rings.size() - 2), 0.0)
			if e == 0:
				tri.call(mid, rings[e][j], rings[e][k], shade)
			else:
				tri.call(mid, rings[e][k], rings[e][j], shade)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _skin
	return m
