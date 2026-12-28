extends RefCounted
## Spatial instancing for the town's static shapes. Each group can be culled independently.

const CELL := 15.0
const DETAIL_DISTANCE := 62.0
const WINDOW_PART := &"facade_window"
const TOWN_PAINT := preload("res://scripts/trail/town_surface.gdshader")
var _bases: Dictionary = {}
var _groups: Dictionary = {}
var _window_finishes: Dictionary = {}


func capture(parent: Node3D, only_primitives := true) -> void:
	for child in parent.get_children():
		var prop := child as MeshInstance3D
		if prop == null or prop.mesh == null or not prop.visible:
			continue
		var model := prop.mesh
		var pose := prop.transform
		var extent := pose.basis.get_scale().abs() * model.get_aabb().size
		var shadow := prop.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var trim := extent[extent.max_axis_index()] <= 1.25 and extent[extent.min_axis_index()] <= 0.34
		var normalised := _primitive(model)
		if not normalised.is_empty():
			pose.basis = pose.basis.scaled_local(normalised[1])
			model = normalised[0]
		elif only_primitives and not prop.has_meta("settlement_batch"):
			continue
		if prop.has_meta(WINDOW_PART):
			_add_window(model, prop.material_override, pose)
		else:
			add(model, prop.material_override, pose, shadow and not trim, trim)
		parent.remove_child(prop)
		prop.queue_free()


func _add_window(model: Mesh, surface: Material, pose: Transform3D) -> void:
	# Glazing, frames, and shutters stay with the façade at every distance.
	var paint := surface as ShaderMaterial
	if paint == null or paint.shader != TOWN_PAINT:
		add(model, surface, pose, false)
		return
	var finish := [paint.get_shader_parameter("paint_type"), paint.get_shader_parameter("albedo")]
	if not _window_finishes.has(finish):
		var shared := paint.duplicate() as ShaderMaterial
		shared.set_shader_parameter("tint", Color.WHITE)
		shared.set_shader_parameter("use_instance_tint", true)
		_window_finishes[finish] = shared
	add(model, _window_finishes[finish], pose, false, false, paint.get_shader_parameter("tint"))


func add(model: Mesh, surface: Material, pose: Transform3D, shadows: bool, trim := false, tint: Variant = null) -> void:
	var cell := Vector3(floorf(pose.origin.x / CELL), floorf(pose.origin.y / CELL), floorf(pose.origin.z / CELL))
	var key := [cell, model, surface, shadows, trim, tint != null]
	if not _groups.has(key):
		_groups[key] = {"poses": [], "tints": []}
	var group: Dictionary = _groups[key]
	group["poses"].append(Transform3D(pose.basis, pose.origin - (cell + Vector3.ONE * 0.5) * CELL))
	if tint != null:
		group["tints"].append(tint)


func finish(parent: Node3D, trim_distance := DETAIL_DISTANCE) -> void:
	for key: Array in _groups:
		var members: Array = _groups[key]["poses"]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = key[1]
		batch.use_colors = key[5]
		batch.instance_count = members.size()
		for i in members.size():
			batch.set_instance_transform(i, members[i])
			if batch.use_colors:
				batch.set_instance_color(i, _groups[key]["tints"][i])
		var group := MultiMeshInstance3D.new()
		group.name = "TownTrim" if key[4] else "TownStructure"
		if batch.use_colors:
			group.name = "TownWindows"
		group.position = (key[0] + Vector3.ONE * 0.5) * CELL
		group.multimesh = batch
		group.material_override = key[2]
		if not key[3]:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key[4]:
			group.visibility_range_end = trim_distance
			group.visibility_range_end_margin = 7.0
		parent.add_child(group)
	_groups.clear()


func _primitive(model: Mesh) -> Array:
	if model is BoxMesh:
		if not _bases.has("box"):
			var unit := BoxMesh.new()
			unit.size = Vector3.ONE
			_bases["box"] = unit
		return [_bases["box"], model.size]
	if model is PrismMesh:
		var key := ["prism", model.left_to_right]
		if not _bases.has(key):
			var unit := PrismMesh.new()
			unit.size = Vector3.ONE
			unit.left_to_right = model.left_to_right
			_bases[key] = unit
		return [_bases[key], model.size]
	if model is SphereMesh:
		var key := ["sphere", model.radial_segments, model.rings, model.is_hemisphere]
		if not _bases.has(key):
			var unit := SphereMesh.new()
			unit.radial_segments = model.radial_segments
			unit.rings = model.rings
			unit.is_hemisphere = model.is_hemisphere
			_bases[key] = unit
		return [_bases[key], Vector3(model.radius * 2.0, model.height, model.radius * 2.0)]
	if model is CylinderMesh:
		var diameter := maxf(model.top_radius, model.bottom_radius) * 2.0
		if diameter < 0.001:
			return []
		var key := ["cylinder", model.top_radius / diameter, model.bottom_radius / diameter, model.radial_segments,
			model.rings, model.cap_top, model.cap_bottom]
		if not _bases.has(key):
			var unit := CylinderMesh.new()
			unit.top_radius = key[1]
			unit.bottom_radius = key[2]
			unit.height = 1.0
			unit.radial_segments = key[3]
			unit.rings = key[4]
			unit.cap_top = key[5]
			unit.cap_bottom = key[6]
			_bases[key] = unit
		return [_bases[key], Vector3(diameter, model.height, diameter)]
	return []
