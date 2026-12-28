extends Node3D
## Stone basins, flowing streams and shallow water. This uses no screen texture.

const RoyalProps := preload("res://scripts/trail/royal_props.gd")
const WATER := preload("res://scripts/trail/fountain_water.gdshader")
const STREAM := preload("res://scripts/trail/fountain_stream.gdshader")

var _water_materials: Array[ShaderMaterial] = []


func build() -> void:
	RoyalProps.place(self, "GrandiaFountain", Vector3.ZERO)
	var bowls := [Vector3(3.382, 0.580, 0), Vector3(1.47, 1.777, 1), Vector3(0.378, 2.795, 2)]
	for bowl: Vector3 in bowls:
		var material := ShaderMaterial.new()
		material.shader = WATER
		material.set_shader_parameter("radius", bowl.x)
		material.set_shader_parameter("tier", bowl.z)
		var disk := SurfaceTool.new()
		disk.begin(Mesh.PRIMITIVE_TRIANGLES)
		disk.set_material(material)
		for step in 64:
			var a := TAU * step / 64.0
			var b := TAU * (step + 1) / 64.0
			for point in [Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * bowl.x, Vector3(cos(b), 0, sin(b)) * bowl.x]:
				disk.set_normal(Vector3.UP)
				disk.add_vertex(point)
		_add_water("BasinWater", disk.commit(), Vector3.UP * bowl.y)
		_water_materials.append(material)
	var jet_material := ShaderMaterial.new()
	jet_material.shader = STREAM
	var jet := SurfaceTool.new()
	jet.begin(Mesh.PRIMITIVE_TRIANGLES)
	jet.set_material(jet_material)
	for step in 4:
		var a := TAU * step / 4.0
		var direction := Vector3(cos(a), 0, sin(a))
		_stream(jet, direction * 0.04 + Vector3.UP * 2.993, direction * 0.37 + Vector3.UP * 2.795, 0.48, 0.029, direction)
		_stream(jet, direction * 0.46 + Vector3.UP * 2.817, direction * 1.12 + Vector3.UP * 1.78, 0.19, 0.039, direction)
		_stream(jet, direction * 1.54 + Vector3.UP * 1.83, direction * 2.31 + Vector3.UP * 0.58, 0.26, 0.047, direction)
	_add_water("FountainJets", jet.commit(), Vector3.ZERO)
	_water_materials.append(jet_material)


func set_daylight(day: float) -> void:
	for material in _water_materials:
		material.set_shader_parameter("daylight", day)


func _add_water(label: String, surface: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = surface
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, true)


func _stream(tool: SurfaceTool, start: Vector3, end: Vector3, lift: float, radius: float, out: Vector3) -> void:
	const SEGMENTS := 20
	const SIDES := 6
	var sideways := out.cross(Vector3.UP)
	for segment in SEGMENTS:
		for side in SIDES:
			for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var t := (segment + corner.x) / SEGMENTS
				var v := (side + corner.y) / SIDES
				var centre := start.lerp(end, t) + Vector3.UP * (4.0 * lift * t * (1.0 - t))
				var tangent := end - start + Vector3.UP * (4.0 * lift * (1.0 - 2.0 * t))
				var normal := (sideways * cos(v * TAU) + tangent.normalized().cross(sideways) * sin(v * TAU)).normalized()
				tool.set_uv(Vector2(t, v))
				tool.set_normal(normal)
				tool.add_vertex(centre + normal * (radius * lerpf(1.0, 0.51, t)))
