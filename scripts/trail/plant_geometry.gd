extends RefCounted

const BARK := preload("res://scripts/trail/tree_bark.gdshader")
const SPRAYS := preload("res://scripts/trail/canopy_spray.gdshader")
const LEAF_ART := preload("res://assets/terrain/leaf_spray.webp")
const NEEDLE_ART := preload("res://assets/terrain/pine_spray.webp")
const LEAVES := preload("res://scripts/trail/foliage.gdshader")
const BARK_COLOR := preload("res://assets/terrain/bark_albedo.webp")
const BARK_DETAIL := preload("res://assets/terrain/bark_detail.webp")
const SAGE := Color("#829b78")
const IVY := Color("#5a754c")
const NEEDLES := Color("#526a49")
const OCHRE := Color("#b5ae74")

var _bark_material: ShaderMaterial
var _leaf_material: ShaderMaterial
var _grass_material: ShaderMaterial
var _meshes: Dictionary = {}
var _spray_materials: Dictionary = {}


func tree(kind: String, variant: int) -> ArrayMesh:
	var key := "%s_%d" % [kind, variant]
	if not _meshes.has(key):
		_meshes[key] = _make_tree(kind == "pine", 91 + variant * 67)
	return _meshes[key]


func ground(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		_meshes[kind] = _make_ground(kind)
	return _meshes[kind]


func _bark() -> ShaderMaterial:
	if _bark_material == null:
		_bark_material = ShaderMaterial.new()
		_bark_material.shader = BARK
		_bark_material.set_shader_parameter("albedo_map", BARK_COLOR)
		_bark_material.set_shader_parameter("detail_map", BARK_DETAIL)
	return _bark_material


func _foliage(thin_grass: bool) -> ShaderMaterial:
	if thin_grass:
		if _grass_material == null:
			_grass_material = ShaderMaterial.new()
			_grass_material.shader = LEAVES
			_grass_material.set_shader_parameter("sway", 0.080)
			_grass_material.set_shader_parameter("blade", 1.0)
		return _grass_material
	if _leaf_material == null:
		_leaf_material = ShaderMaterial.new()
		_leaf_material.shader = LEAVES
	return _leaf_material


func _make_tree(conifer: bool, seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	bark.set_material(_bark())
	var canopy := SurfaceTool.new()
	canopy.begin(Mesh.PRIMITIVE_TRIANGLES)
	canopy.set_material(_foliage(false))
	var sprays := SurfaceTool.new()
	sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
	sprays.set_material(_spray_material(conifer))
	var height := rng.randf_range(1.95, 2.44) * (1.16 if conifer else 1.0)
	var curve := Vector3(rng.randf_range(-0.32, 0.32), 0, rng.randf_range(0.1, 0.32))
	var trunk := PackedVector3Array([Vector3(0.0, -0.07, 0.0)])
	for step in range(1, 7):
		var ratio := step / 6.0
		var bend := 0.42 * sin(ratio * 4.0) + ratio * 0.64
		trunk.append(curve * bend + Vector3(0.035 * sin(ratio * 8), ratio * height, 0))
	_tube(bark, trunk, PackedFloat32Array([0.152, 0.114, 0.090, 0.066, 0.046, 0.026, 0.006]), 9)
	for index in 4:
		var angle := index * TAU / 4.0 + rng.randf_range(-0.35, 0.35)
		var side := Vector3(cos(angle), 0, sin(angle))
		_tube(bark, PackedVector3Array([Vector3.UP * 0.13, side * 0.17 + Vector3.UP * 0.018, side * 0.31 - Vector3.UP * 0.047]),
			PackedFloat32Array([0.092, 0.059, 0.011]), 5)
	var count := 12 if conifer else 8
	for index in count:
		_grow_branch(bark, canopy, sprays, trunk, rng, index, count, conifer)
	var crown_center := trunk[-2].lerp(trunk[-1], 0.62)
	_spray(canopy, crown_center, Vector3(0.10, 0.18, 0.10), 18, rng, conifer)
	_cluster(sprays, crown_center, 0.64 if conifer else 0.79, 1.8)
	bark.generate_tangents()
	var result := bark.commit()
	canopy.commit(result)
	sprays.commit(result)
	return result


func _grow_branch(bark: SurfaceTool, canopy: SurfaceTool, sprays: SurfaceTool, trunk: PackedVector3Array, rng: RandomNumberGenerator, index: int, count: int, conifer: bool) -> void:
	var fraction := float(index) / (count - 1)
	var angle := index * 2.39996 + rng.randf_range(-0.39, 0.39)
	var outward := Vector3(cos(angle), 0, sin(angle))
	var cross := Vector3(-outward.z, 0, outward.x)
	var spine := lerpf(2.0, 5.55, fraction)
	var lower := floori(spine)
	var join := trunk[lower].lerp(trunk[lower + 1], fposmod(spine, 1.0))
	var radius := lerpf(0.90, 0.31, fraction) if conifer else (0.61 + 0.47 * sin(PI * (fraction * 0.77 + 0.14)))
	radius *= rng.randf_range(0.81, 1.15)
	var lift := rng.randf_range(0.27, 0.55) if not conifer else rng.randf_range(-0.13, 0.10)
	var wrist := join + outward * radius * 0.58 + cross * rng.randf_range(-0.14, 0.16) + Vector3.UP * lift * 0.49
	var tip := join + outward * radius + cross * rng.randf_range(-0.13, 0.20) + Vector3.UP * lift
	var thickness := lerpf(0.059, 0.018, fraction)
	_tube(bark, PackedVector3Array([join, wrist, tip]), PackedFloat32Array([thickness, thickness * 0.54, 0.005]), 6)
	for fork in [-1.0, 1.0]:
		var twig := wrist.lerp(tip, 0.28)
		var shoot: Vector3 = twig + outward * radius * 0.28 + cross * fork * rng.randf_range(0.16, 0.34) + Vector3.UP * (0.11 if conifer else 0.26)
		_tube(bark, PackedVector3Array([twig, twig.lerp(shoot, 0.53) + Vector3.UP * 0.039, shoot]),
			PackedFloat32Array([thickness * 0.42, thickness * 0.26, 0.003]), 5)
		_spray(canopy, shoot, outward * 0.10 + cross * fork * 0.065, 8 if conifer else 11, rng, conifer)
		_cluster(sprays, shoot + Vector3.UP * 0.03, 0.69 if conifer else 0.81, angle + fork * 0.69)
	_spray(canopy, tip, outward * 0.09 + Vector3.UP * 0.04, 9 if conifer else 14, rng, conifer)
	_cluster(sprays, tip + outward * 0.105, 0.71 if conifer else 0.90, angle)


func _spray_material(conifer: bool) -> ShaderMaterial:
	if not _spray_materials.has(conifer):
		var material := ShaderMaterial.new()
		material.shader = SPRAYS
		material.set_shader_parameter("foliage_map", NEEDLE_ART if conifer else LEAF_ART)
		_spray_materials[conifer] = material
	return _spray_materials[conifer]


func _cluster(tool: SurfaceTool, center: Vector3, scale: float, angle: float) -> void:
	for axis in 3:
		var turn := angle + axis * TAU / 3.0
		var right := Vector3(cos(turn), 0.0, sin(turn)) * scale * (0.53 if axis == 0 else 0.50)
		var tilt := Vector3(-sin(turn), 0, cos(turn)) * (0.62 if axis == 0 else -0.42)
		var up := (Vector3.UP + tilt).normalized() * scale * 0.47
		var normal := up.cross(right).normalized()
		# Crossed sprays mark the volume of the canopy. Their transparent gaps
		# let the branches and the adjacent clusters show through.
		var corners := [center - right - up, center + right - up, center + right + up, center - right + up]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for vertex in [0, 1, 2, 0, 2, 3]:
			tool.set_color(Color(0.91, 0.99, 0.89) if axis % 2 == 0 else Color.WHITE)
			tool.set_normal(normal)
			tool.set_uv(uv[vertex])
			tool.add_vertex(corners[vertex])


func _spray(tool: SurfaceTool, center: Vector3, along: Vector3, count: int, rng: RandomNumberGenerator, conifer: bool) -> void:
	for index in count:
		# Cluster leaf origins in three dimensions and leave gaps between boughs.
		var azimuth := rng.randf() * TAU
		var spread := pow(rng.randf(), 0.52) * (0.25 if conifer else 0.30)
		var local := Vector3(cos(azimuth) * spread, rng.randf_range(-0.21, 0.22), sin(azimuth) * spread)
		var start := center + along + local
		var direction := (local * Vector3(1.0, 0.42, 1.0) + along * 0.8 + Vector3.UP * rng.randf_range(-0.066, 0.17)).normalized()
		var length := rng.randf_range(0.15, 0.30) if conifer else rng.randf_range(0.145, 0.269)
		var width := length * (0.20 if conifer else rng.randf_range(0.31, 0.55))
		var tilt := rng.randf_range(-0.63, 0.64)
		var dye := NEEDLES if conifer else IVY
		dye = dye.lerp(SAGE, rng.randf_range(0.05, 0.56)).lightened(rng.randf_range(-0.12, 0.14))
		_leaf(tool, start, direction, length, width, tilt, dye, 0.65 + rng.randf() * 0.33)


func _tube(tool: SurfaceTool, points: PackedVector3Array, radii: PackedFloat32Array, sides: int, dye := Color.WHITE) -> void:
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	var uv_v := PackedFloat32Array([0.0])
	for index in points.size():
		var prior := points[maxi(0, index - 1)]
		var next := points[mini(points.size() - 1, index + 1)]
		var axis := prior.direction_to(next)
		var reference := Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT)) < 0.84 else Vector3.FORWARD
		var side := axis.cross(reference).normalized()
		var front := side.cross(axis).normalized()
		var ring := PackedVector3Array()
		var radial := PackedVector3Array()
		for edge in sides + 1:
			var angle := edge * TAU / sides
			var direction := side * cos(angle) + front * sin(angle)
			radial.append(direction)
			ring.append(points[index] + direction * radii[index] * (1.0 + 0.065 * sin(edge % sides * 2.7)))
		rings.append(ring)
		normals.append(radial)
		if index > 0:
			uv_v.append(uv_v[-1] + points[index].distance_to(points[index - 1]))
	for row in range(rings.size() - 1):
		for col in sides:
			for corner in [Vector2i(col, row), Vector2i(col + 1, row + 1), Vector2i(col, row + 1), Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col + 1, row + 1)]:
				tool.set_color(dye)
				tool.set_uv(Vector2(float(corner.x) / sides, uv_v[corner.y]))
				tool.set_normal(normals[corner.y][corner.x])
				tool.add_vertex(rings[corner.y][corner.x])


func _leaf(tool: SurfaceTool, foot: Vector3, direction: Vector3, length: float, width: float, tilt: float, color: Color, motion: float) -> void:
	var forward := direction.normalized()
	var side := (Vector3.FORWARD if absf(forward.y) > 0.92 else Vector3.UP).cross(forward).normalized()
	side = side.rotated(forward, tilt)
	var normal := forward.cross(side).normalized()
	var mid := foot + forward * length * 0.48
	var center := mid + normal * width * 0.19
	var end := foot + forward * length - normal * length * 0.090
	var flat := [foot, mid + side * width * 0.47, center, mid - side * width * 0.47, end]
	var uvs := [Vector2(0.5, 0), Vector2(1, 0.48), Vector2(0.5, 0.48), Vector2(0, 0.48), Vector2(0.5, 1)]
	for index in [0, 1, 2, 0, 2, 3, 1, 4, 2, 2, 4, 3]:
		tool.set_color(color)
		tool.set_uv(uvs[index])
		tool.set_uv2(Vector2(motion * (0.52 + uvs[index].y * 0.48), 0))
		tool.set_normal(normal)
		tool.add_vertex(flat[index])


func _make_ground(kind: String) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 408 if kind == "shrub" else 75
	var plant := SurfaceTool.new()
	plant.begin(Mesh.PRIMITIVE_TRIANGLES)
	plant.set_material(_foliage(kind != "shrub"))
	if kind == "flower":
		for index in 4:
			var angle := index * 2.39996
			var direction := Vector3(cos(angle), 0, sin(angle))
			var stem := direction * (0.04 + index * 0.023)
			var height := 0.21 + rng.randf_range(0.04, 0.16)
			var tilt := (Vector3.UP + direction * 0.28).normalized()
			_leaf(plant, stem, tilt, height, 0.021, 0, SAGE, 1.0)
			_leaf(plant, stem + tilt * height * 0.42, direction + Vector3.UP * 0.45, 0.127, 0.042, 0.14, SAGE, 0.6)
			var head := stem + tilt * height
			var dye: Color = [Color("#ffe2a2"), Color("#e7ad98"), Color("#efeee0"), Color("#c9acf1")][index]
			for petal in 5:
				var radial := direction.rotated(Vector3.UP, petal * TAU / 5.0)
				_leaf(plant, head, radial + Vector3.UP * 0.26, 0.080, 0.046, 0.09, dye, 1.0)
			_leaf(plant, head + Vector3.UP * 0.025 - direction * 0.02, direction, 0.052, 0.044, 0, Color("#dca14e"), 1.0)
		return plant.commit()
	if kind == "shrub":
		var stems := SurfaceTool.new()
		stems.begin(Mesh.PRIMITIVE_TRIANGLES)
		stems.set_material(_bark())
		for index in 6:
			var angle := index * 2.39996
			var spread := Vector3(cos(angle), 0, sin(angle))
			var top := spread * rng.randf_range(0.10, 0.31) + Vector3.UP * rng.randf_range(0.28, 0.68)
			var bend := top * 0.49 + Vector3.UP * 0.027
			_tube(stems, PackedVector3Array([Vector3.ZERO, bend, top]), PackedFloat32Array([0.018, 0.012, 0.003]), 4)
			for leaf_id in 7:
				var portion := lerpf(0.22, 0.98, leaf_id / 6.0)
				var foot := bend.lerp(top, (portion - 0.49) / 0.51)
				var outward := spread.rotated(Vector3.UP, -0.73 if leaf_id % 2 == 0 else 0.58)
				var color := IVY.lerp(SAGE, rng.randf_range(0.36, 0.95))
				_leaf(plant, foot, outward + Vector3.UP * 0.39, rng.randf_range(0.13, 0.26), rng.randf_range(0.045, 0.09), rng.randf_range(-0.28, 0.37), color, portion)
		stems.generate_tangents()
		var shrub := stems.commit()
		plant.commit(shrub)
		return shrub
	for index in (9 if kind == "reed" else 7):
		var angle := index * 2.39996
		var direction := Vector3(cos(angle), 0, sin(angle))
		var height := rng.randf_range(0.29, 0.59) if kind == "reed" else rng.randf_range(0.13, 0.29)
		var dye := SAGE.lerp(OCHRE, rng.randf_range(0.12, 0.53))
		_grass_blade(plant, direction, height, dye, rng)
	return plant.commit()


func _grass_blade(tool: SurfaceTool, direction: Vector3, height: float, color: Color, rng: RandomNumberGenerator) -> void:
	var side := direction.cross(Vector3.UP)
	var start := direction * rng.randf_range(0.016, 0.14)
	var blade_width := rng.randf_range(0.013, 0.027)
	var mid := start + direction * height * 0.18 + Vector3.UP * height * 0.56
	var end := start + direction * height * 0.70 + Vector3.UP * height * 0.90
	var points := [start - side * blade_width, start + side * blade_width, mid - side * blade_width * 0.68, mid + side * blade_width * 0.68, end]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 0.56), Vector2(1, 0.56), Vector2(0.5, 1)]
	for index in [0, 1, 3, 0, 3, 2, 2, 3, 4]:
		tool.set_color(color)
		tool.set_uv(uv[index])
		tool.set_uv2(Vector2(uv[index].y, 0))
		tool.set_normal(Vector3.UP.lerp(direction, 0.31).normalized())
		tool.add_vertex(points[index])
