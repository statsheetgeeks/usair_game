class_name Shapes extends RefCounted
## Builds the simple 3D models of the missions with depth out of triangles, so there are no model files.
## Forward is -z, up is +y, and lengths are in meters. Colors with no alpha glow: light doesn't change them.

var _at := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


static func glow(col: Color) -> Color:
	return Color(col, 0.0)


## A triangle that faces away from the point inside
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, inside: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		return
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		var swap := b
		b = c
		c = swap
		n = -n
	n = n.normalized()
	_at.append_array([a, b, c])
	_normals.append_array([n, n, n])
	_colors.append_array([col, col, col])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, inside: Vector3) -> void:
	tri(a, b, c, col, inside)
	tri(a, c, d, col, inside)


func box(mid: Vector3, size: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	var p: Array[Vector3] = []
	for i in 8:
		p.append(mid + turn * (Vector3(-1 if i & 1 else 1, -1 if i & 2 else 1, -1 if i & 4 else 1) * size / 2.0))
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], col, mid)


## Rings of points joined into a skin, closed at both ends. cols has one color for each gap between rings.
func loft(rings: Array, cols: Array) -> void:
	var mids: Array[Vector3] = []
	for r: PackedVector3Array in rings:
		var m := Vector3.ZERO
		for v in r:
			m += v / r.size()
		mids.append(m)
	for i in rings.size() - 1:
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i + 1]
		var inside := (mids[i] + mids[i + 1]) / 2.0
		for j in a.size():
			var k := (j + 1) % a.size()
			quad(a[j], a[k], b[k], b[j], cols[mini(i, cols.size() - 1)], inside)
	for end: int in [0, rings.size() - 1]:
		var r: PackedVector3Array = rings[end]
		var inside := mids[1] if end == 0 else mids[end - 1]
		for j in range(1, r.size() - 1):
			tri(r[0], r[j], r[j + 1], cols[0 if end == 0 else cols.size() - 1], inside)


## A round body along z: each row is [z, height of its middle, half its width, half its height]
func body(rows: Array, cols: Array, sides := 10, x := 0.0) -> void:
	var rings := []
	for r: Array in rows:
		rings.append(ring(Vector3(x, r[1], r[0]), Vector3.RIGHT * r[2], Vector3.UP * r[3], sides))
	loft(rings, cols)


static func ring(mid: Vector3, u: Vector3, v: Vector3, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for j in sides:
		var a := TAU * (j + 0.5) / sides
		out.append(mid + u * cos(a) + v * sin(a))
	return out


## A flat shape with some thickness, such as a wing. The points go around its edge.
func slab(points: PackedVector3Array, thick: Vector3, col: Color) -> void:
	var mid := Vector3.ZERO
	for v in points:
		mid += v / points.size()
	for side: float in [-0.5, 0.5]:
		for j in range(1, points.size() - 1):
			tri(points[0] + thick * side, points[j] + thick * side, points[j + 1] + thick * side, col, mid)
	for j in points.size():
		var k := (j + 1) % points.size()
		quad(points[j] - thick / 2.0, points[k] - thick / 2.0, points[k] + thick / 2.0, points[j] + thick / 2.0, col, mid)


## A faceted ball
func ball(mid: Vector3, r: float, col: Color, flat := 1.0) -> void:
	var rings := []
	for i in 6:
		var a := PI * (i + 0.02) / 5.04 if i < 5 else PI * 0.996
		rings.append(ring(mid + Vector3.UP * cos(a) * r * flat, Vector3.RIGHT * sin(a) * r, Vector3.BACK * sin(a) * r, 9))
	loft(rings, [col])


## outlined adds what the dark outline needs: which way each corner points, smoothed over the faces that meet there.
func mesh(outlined := true) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _at
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	if outlined:
		var sums := {}
		for i in _at.size():
			var key := _at[i].snappedf(0.01)
			sums[key] = sums.get(key, Vector3.ZERO) + _normals[i]
		var xy := PackedVector2Array()
		var zz := PackedVector2Array()
		for v in _at:
			var n: Vector3 = sums[v.snappedf(0.01)].normalized()
			xy.append(Vector2(n.x, n.y))
			zz.append(Vector2(n.z, 0))
		data[Mesh.ARRAY_TEX_UV] = xy
		data[Mesh.ARRAY_TEX_UV2] = zz
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return m
