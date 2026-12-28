extends RefCounted
## The near meshes share topology across a patch. Distant patches use a smaller silhouette.

const FINISH := preload("res://scripts/trail/flower_finish.gdshader")
const LEAF := Color("#5a803a")
const STALK := Color("#546a32")
const PETALS := [Color("#fff2d6"), Color("#f37149"), Color("#b59aeb")]
const HEARTS := [Color("#d89924"), Color("#482631"), Color("#6852a5")]

static var _cache: Dictionary = {}
static var _finish: ShaderMaterial


static func get_mesh(species: int, detailed := true) -> ArrayMesh:
	var key := Vector2i(species, int(detailed))
	if not _cache.has(key):
		if _finish == null:
			_finish = ShaderMaterial.new()
			_finish.shader = FINISH
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(_finish)
		if species < 3:
			_flower_cluster(builder, species, detailed)
		else:
			_kitchen_greens(builder, species - 3)
		builder.index()
		_cache[key] = builder.commit()
	return _cache[key]


static func _flower_cluster(builder: SurfaceTool, species: int, detailed: bool) -> void:
	var count := 3 if detailed else 2
	for index in count:
		var angle := 0.78 + index * 2.39996
		var radial := Vector3(cos(angle), 0, sin(angle))
		var foot := radial * (0.031 + 0.028 * index)
		var bend := foot + radial * 0.049 + Vector3.UP * (0.14 + 0.031 * index)
		var head := bend + radial * (0.035 + index * 0.011) + Vector3.UP * (0.13 + 0.017 * index)
		if species == 2:
			head += radial * 0.045 + Vector3.UP * 0.05
		var centers: Array[Vector3] = [foot, head]
		if detailed:
			centers.insert(1, bend)
		_stalk(builder, centers, 0.016 if detailed else 0.02, 5 if detailed else 3)
		for leaf in (3 if detailed else 1):
			var start := foot.lerp(bend, 0.38 + 0.30 * leaf)
			var away := radial.rotated(Vector3.UP, 1.06 if leaf % 2 == 0 else -1.18)
			_leaf(builder, start, away, 0.110 + 0.015 * leaf, 0.023, 0.04, LEAF.lightened(leaf * 0.072))
		var axis := (Vector3.UP + radial * (0.18 + index * 0.22)).normalized()
		if species == 2:
			axis = (radial - Vector3.UP * 0.64).normalized()
		_corolla(builder, head, axis, species, 0.88 + 0.12 * index, detailed)


static func _corolla(builder: SurfaceTool, head: Vector3, axis: Vector3, species: int, size: float, detailed: bool) -> void:
	var tangent := axis.cross(Vector3.FORWARD).normalized()
	var lateral := axis.cross(tangent)
	var count: int = [10, 5, 5][species] if detailed else 5
	var breadth: float = [0.021, 0.048, 0.030][species] * size
	var reach: float = [0.089, 0.091, 0.065][species] * size
	var cup: float = [-0.012, 0.046, 0.082][species] * size
	var color: Color = PETALS[species]
	for index in count:
		var angle := index * TAU / count + 0.24
		var forward := tangent * cos(angle) + lateral * sin(angle)
		var side := axis.cross(forward)
		var root := head + forward * reach * 0.12
		var mid := head + forward * reach * 0.65 + axis * (cup * 0.68)
		var lip := head + forward * reach + axis * (cup + (index % 2) * 0.006)
		var edge_a := mid - side * breadth + axis * 0.008
		var edge_b := mid + side * breadth + axis * 0.011
		var core := color.darkened(0.22 if species == 0 else 0.40)
		var highlight := color.lightened(index % 3 * 0.095)
		if detailed:
			var upper_a := lip - side * breadth * 0.60 - forward * reach * 0.10
			var upper_b := lip + side * breadth * 0.60 - forward * reach * 0.10
			_face(builder, root, edge_a, mid, core, color, color, 1.0)
			_face(builder, root, mid, edge_b, core, color, color, 1.0)
			_face(builder, edge_a, upper_a, mid, color, highlight, color, 1.0)
			_face(builder, mid, upper_a, lip, color, highlight, highlight, 1.0)
			_face(builder, mid, lip, upper_b, color, highlight, highlight, 1.0)
			_face(builder, mid, upper_b, edge_b, color, highlight, color, 1.0)
		else:
			_face(builder, root, edge_a, lip, core, color, highlight, 1.0)
			_face(builder, root, lip, edge_b, core, highlight, color, 1.0)
	var heart: Color = HEARTS[species]
	var ring := 0.032 * size if species != 2 else 0.018 * size
	var points := 9 if detailed else 5
	var base := head + axis * 0.006
	var peak := base + axis * (0.042 if species == 2 else 0.022) * size
	for index in points:
		var a := TAU * index / points
		var b := TAU * (index + 1) / points
		var left := base + (tangent * cos(a) + lateral * sin(a)) * ring
		var right := base + (tangent * cos(b) + lateral * sin(b)) * ring
		_face(builder, left, peak, right, heart.darkened(0.25), heart.lightened(0.28), heart, 1.0)


static func _kitchen_greens(builder: SurfaceTool, variety: int) -> void:
	var colors := [Color("#7ca156"), Color("#578255"), Color("#92a873")]
	for index in 7:
		var angle := index * 2.39996
		var direction := Vector3(cos(angle), 0, sin(angle))
		var start := Vector3.UP * 0.015
		var width := 0.053 if variety == 0 else 0.022
		var rise := 0.09 + 0.036 * (index % 3)
		_leaf(builder, start, direction, 0.15 - 0.010 * index, width, rise, colors[variety].lightened((index % 3) * 0.095))
		if variety == 1:
			_leaf(builder, start + Vector3.UP * 0.04, direction.rotated(Vector3.UP, 0.33), 0.10, 0.027, rise + 0.045, colors[variety])


static func _leaf(builder: SurfaceTool, start: Vector3, forward: Vector3, length: float, width: float, rise: float, color: Color) -> void:
	var side := forward.cross(Vector3.UP)
	var ridge := start + forward * length * 0.48 + Vector3.UP * rise * 0.66
	var left := ridge + side * width - Vector3.UP * 0.014
	var right := ridge - side * width - Vector3.UP * 0.014
	var tip := start + forward * length + Vector3.UP * rise
	var base := color.darkened(0.33)
	var spine := color.lightened(0.19)
	_face(builder, start, left, ridge, base, color, spine, 0.54)
	_face(builder, start, ridge, right, base, spine, color, 0.54)
	_face(builder, ridge, left, tip, spine, color, color.lightened(0.11), 0.54)
	_face(builder, ridge, tip, right, spine, color.lightened(0.11), color, 0.54)


static func _stalk(builder: SurfaceTool, centers: Array[Vector3], diameter: float, sides: int) -> void:
	for row in range(centers.size() - 1):
		var bottom := centers[row]
		var top := centers[row + 1]
		var lower := diameter * (0.52 - row * 0.12)
		var upper := lower * 0.71
		for side in sides:
			var a := TAU * side / sides
			var b := TAU * (side + 1) / sides
			var start := Vector3(cos(a), 0, sin(a))
			var end := Vector3(cos(b), 0, sin(b))
			var tint := STALK.lightened(0.22 if side % 2 == 0 else 0.0)
			_face(builder, bottom + start * lower, top + start * upper, top + end * upper, tint, tint, tint, 0.38)
			_face(builder, bottom + start * lower, top + end * upper, bottom + end * lower, tint, tint, tint, 0.38)


static func _face(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dye_a: Color, dye_b: Color, dye_c: Color, tissue: float) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for point: Array in [[a, dye_a], [b, dye_b], [c, dye_c]]:
		var at: Vector3 = point[0]
		builder.set_normal(normal)
		builder.set_color(point[1])
		builder.set_uv2(Vector2(at.y * at.y * 7.0, tissue))
		builder.add_vertex(at)
