extends Node3D
# The whole keep: five storeys joined by stairs, sized like the exterior.

const RoyalProps := preload("res://scripts/trail/royal_props.gd")
const WallDressing := preload("res://scripts/trail/castle_wall_dressing.gd")
const CastleWindows := preload("res://scripts/trail/castle_windows.gd")
const GrandiaHall := preload("res://scripts/trail/grandia_hall.gd")
const Hearth := preload("res://scripts/trail/royal_hearth.gd")
const PlantGeometry := preload("res://scripts/trail/plant_geometry.gd")
const RoomEnclosure := preload("res://scripts/trail/room_enclosure.gd")
const GrandiaOutlook := preload("res://scripts/trail/grandia_outlook.gd")

var h := 5.0
var _sconces: Array = [[], [], [], [], []]
# A two-storey opening links the ground hall to the gallery.
var atrium := Rect2(-GrandiaHall.AXIS, -8.3, GrandiaHall.AXIS * 2.0, 8.55)
# half width, back, front: storeys step back like the towers outside.
var floors: Array = [[22.0, -20.0, 3.8], [18.0, -20.0, 3.8], [15.0, -18.0, 1.5], [12.0, -16.0, 1.0], [10.0, -14.0, 4.05]]
# x, foot z, head z. Stair i joins storey i to storey i + 1.
var stairs: Array = [[0.0, -8.3, -17.3], [-11.5, -4.0, -12.0], [9.0, -4.0, -12.0], [-8.0, -4.0, -12.0]]
var stair_half := 1.6
const NAMES := ["1階　大広間", "2階　回廊と書庫", "3階　玉座の間", "4階　王族の間", "5階　展望の間"]
const TERRACE_DOORS := 1.0

var footprints: Array = []
var camera_boxes: Array = []
var floor_blocks: Array = [[], [], [], [], []]
var floor_angles: Array = [[], [], [], [], []]
var floor_partitions: Array = [[], [], [], [], []]
var levels: Array = []
var _batches: Array = [{}, {}, {}, {}, {}]
var _materials: Dictionary = {}
var _meshes: Dictionary = {}
var _plant_models := PlantGeometry.new()
var windows := CastleWindows.new(false)
var _wall_dressing := WallDressing.new()
var _lamps: Array[OmniLight3D] = []
var _lamplight: Array[float] = []
var _daylight: Array[SpotLight3D] = []
var _hearths: Array[Hearth] = []
var _window_glass: StandardMaterial3D
var _outlook: GrandiaOutlook
var _grand_hall: GrandiaHall


func stair_rect(i: int) -> Rect2:
	var s: Array = stairs[i]
	var half := 2.22 if i == 0 and _grand_hall != null else stair_half
	return Rect2(s[0] - half, s[2], half * 2.0, s[1] - s[2])


func floor_rect(i: int) -> Rect2:
	var plan: Array = floors[i]
	return Rect2(-plan[0], plan[1], plan[0] * 2.0, plan[2] - plan[1])


func floor_openings(i: int) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	if i > 0:
		holes.append(stair_rect(i - 1))
		if i == 1 and atrium.has_area():
			holes.append(atrium)
	return holes


func build_room(_id: String) -> void:
	_grand_hall = GrandiaHall.new()
	for i in 5:
		var level := Node3D.new()
		add_child(level)
		levels.append(level)
		_storey(i)
	for i in stairs.size():
		_stairway(i)
	_ground_floor()
	_gallery()
	_throne_floor()
	_royal_floor()
	_top_floor()
	_wings()
	_dressing()
	var door_size := 0.61
	var door_edge := (RoyalProps.RADIUS + 0.58) * door_size
	_grand_hall.build(self, floors[0][2] + 0.24, door_edge)
	_entrance(door_size, door_edge)
	for i in range(1, 5):
		if i in [2, 4]:
			_loggia(i)
		else:
			_front_wall(i)
	_outlook = GrandiaOutlook.new()
	_outlook.name = "GrandiaFromTheKeep"
	add_child(_outlook)
	_outlook.build()
	windows.finish(self)
	_flush()
	show_floor(0)


func show_floor(_storey_now: int) -> void:
	pass


func update_light(day: float, sun_color: Color, sun: Vector3) -> void:
	windows.set_daylight(day)
	if _grand_hall:
		_grand_hall.set_light(day, sun_color, sun)
	if _outlook:
		_outlook.set_daylight(day)
	if _window_glass:
		_window_glass.emission = Color("#7687a4").lerp(sun_color.lerp(Color("#9ec7dc"), 0.30), day)
		_window_glass.emission_energy_multiplier = lerpf(0.11, 0.72, day)
	for i in _lamps.size():
		_lamps[i].light_energy = _lamplight[i] * lerpf(1.0, 0.21, day)
	for opening in _daylight:
		var facing: Vector3 = opening.get_meta("window_out")
		var sunward := clampf(facing.dot(sun) * 1.72 + 0.14, 0.06, 1.0)
		opening.light_color = Color("#b6d6f0").lerp(sun_color, sunward)
		opening.light_energy = day * lerpf(0.52, 1.95, sunward)
	for fire in _hearths:
		fire.set_daylight(day)


func _lit(lamp: OmniLight3D) -> void:
	lamp.light_cull_mask = 1
	_lamps.append(lamp)
	_lamplight.append(lamp.light_energy)


func _lantern(i: int, at: Vector3, yaw := 0.0, power := 2.0) -> void:
	var bracket := Node3D.new()
	bracket.position = at + Vector3.UP * i * h
	bracket.rotation.y = yaw
	levels[i].add_child(bracket)
	_lit(RoyalProps.lantern(bracket, Vector3.ZERO, 0.64, power))


func _window_light(i: int, at: Vector3, inward: Vector3, reach: float) -> void:
	var light := SpotLight3D.new()
	light.position = at + Vector3.UP * i * h
	light.spot_angle = 54.0
	light.spot_range = reach
	light.spot_attenuation = 1.0
	light.light_cull_mask = 1
	light.set_meta("window_out", -inward)
	levels[i].add_child(light)
	var angle := (inward - Vector3.UP * 0.51).normalized()
	light.basis = Basis.looking_at(angle)
	_daylight.append(light)


func _timber_window(i: int, at: Vector3, size: Vector2, yaw := 0.0) -> void:
	if not _window_glass:
		_window_glass = StandardMaterial3D.new()
		_window_glass.albedo_color = Color("#809fba")
		_window_glass.roughness = 0.27
		_window_glass.emission_enabled = true
	var frame := Node3D.new()
	frame.position = at + Vector3.UP * i * h
	frame.rotation.y = yaw
	levels[i].add_child(frame)
	RoomEnclosure._piece(frame, Vector3.ZERO, Vector3(size.x + 0.14, size.y + 0.16, 0.15), _mat("wood"))
	RoomEnclosure._piece(frame, Vector3(0, 0, 0.085), Vector3(size.x, size.y, 0.04), _window_glass)
	for offset: float in [-0.5, 0.0, 0.5]:
		RoomEnclosure._piece(frame, Vector3(offset * size.x, 0, 0.115), Vector3(0.035, size.y, 0.036), _mat("wood"))
	for offset: float in [-0.5, -0.14, 0.24, 0.5]:
		RoomEnclosure._piece(frame, Vector3(0, offset * size.y, 0.116), Vector3(size.x, 0.034, 0.036), _mat("wood"))
	RoomEnclosure._piece(frame, Vector3(0, -size.y * 0.5 - 0.055, 0.13), Vector3(size.x + 0.25, 0.105, 0.29), _mat("trim"))


func _hearth(i: int, at: Vector3, yaw: float, size: float) -> void:
	var fire := Hearth.new()
	fire.name = "MasonryHearth"
	fire.position = at + Vector3.UP * i * h
	fire.rotation.y = yaw
	fire.scale = Vector3.ONE * size
	levels[i].add_child(fire)
	fire.build(_mat("dark"), _mat("trim"))
	_hearths.append(fire)
	var mid := at + (Vector3.BACK * (0.64 * size)).rotated(Vector3.UP, yaw)
	var wide := 3.12 * size
	var deep := 1.28 * size
	var plan := Vector2(wide, deep) if absf(sin(yaw)) < 0.5 else Vector2(deep, wide)
	_block(i, Vector2(mid.x, mid.z), plan)
	_bound(i, mid + Vector3.UP * (0.98 * size), Vector3(plan.x, 1.96 * size, plan.y))


func _partition(i: int, axis: Vector2, across: float, interval: Vector2, portals: Array, material: String) -> void:
	var fixed := Vector2(axis.y, axis.x) * across
	var cursor := interval.x
	const DEPTH := 0.28
	const HEAD := 2.24
	for opening: Vector2 in portals:
		_partition_span(i, fixed, axis, cursor, opening.x, h, h * 0.5, DEPTH, material, true)
		_partition_span(i, fixed, axis, opening.x, opening.y, h - HEAD, (HEAD + h) * 0.5, DEPTH, material, false)
		var surround := "trim" if material == "wall" else "wood"
		_partition_span(i, fixed, axis, opening.x - 0.11, opening.x + 0.065, HEAD, HEAD * 0.5, DEPTH + 0.10, surround, false)
		_partition_span(i, fixed, axis, opening.y - 0.065, opening.y + 0.11, HEAD, HEAD * 0.5, DEPTH + 0.10, surround, false)
		_partition_span(i, fixed, axis, opening.x - 0.17, opening.y + 0.17, 0.15, HEAD + 0.052, DEPTH + 0.12, surround, false)
		cursor = opening.y
	_partition_span(i, fixed, axis, cursor, interval.y, h, h * 0.5, DEPTH, material, true)


func _partition_span(i: int, base: Vector2, axis: Vector2, lo: float, hi: float, tall: float, y: float, depth: float, material: String, solid: bool) -> void:
	if hi - lo < 0.02 or tall < 0.02:
		return
	var centre := base + axis * ((lo + hi) * 0.5)
	var size := axis.abs() * (hi - lo) + axis.orthogonal().abs() * depth
	var at := Vector3(centre.x, y, centre.y)
	var dimensions := Vector3(size.x, tall, size.y)
	if solid:
		_solid_box(i, at, dimensions, material)
		floor_partitions[i].append(Rect2(centre - size * 0.5, size))
		_box(i, at + Vector3.DOWN * (tall * 0.5 - 0.13), Vector3(size.x + 0.024, 0.26, size.y + 0.024), "dark")
	else:
		_box(i, at, dimensions, material)
		_bound(i, at, dimensions)


# --- materials and batched shapes ----------------------------------------

func _mat(name: String) -> Material:
	if _grand_hall:
		match name:
			"hall_flags":
				return _grand_hall.floor_paint
			"hall_stone":
				return _grand_hall.limestone
			"hall_wood":
				return _grand_hall.heartwood
	if _materials.has(name):
		return _materials[name]
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.85
	mat.metallic_specular = 0.25
	var paint := {"wall": ["castle_wall", Color("#d9d2cc"), 0.3], "trim": ["castle_wall", Color("#f2eadc"), 0.8], "dark": ["castle_wall", Color("#8d7b78"), 0.55],
		"floor": ["marble", Color("#bfb3a4"), 0.14], "red": ["carpet", Color(0.82, 0.76, 0.78), 0.42], "blue": ["carpet", Color(0.38, 0.75, 2.4), 0.42], "wood": ["wood", Color("#b98a66"), 0.5],
		"oak": ["wood", Color("#806054"), 0.73], "plaster": ["plaster", Color("#e4d2b0"), 0.42],
		"flagstone": ["stone", Color("#c1b59e"), 0.52]}
	var flat := {"gold": Color("#d9ad55"), "steel": Color("#d5deec"), "linen": Color("#f0e9da"), "leaf": Color("#4f8444"), "flame": Color("#ffd27a"), "water": Color("#6bb4cc"), "black": Color("#17121a"), "velvet": Color("#8e1f35"), "marblewhite": Color("#e9e4d8")}
	if paint.has(name):
		var entry: Array = paint[name]
		mat.albedo_texture = load("res://assets/town/%s.webp" % entry[0])
		mat.albedo_color = entry[1]
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * entry[2]
	elif name in ["shade", "glow"]:
		mat.albedo_texture = load("res://assets/town/%s.webp" % name)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if name == "glow":
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = true
	else:
		mat.albedo_color = flat[name]
		if name == "flame":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if name in ["gold", "steel"]:
			mat.metallic = 0.65
			mat.roughness = 0.35
	_materials[name] = mat
	return mat


func _add(storey: int, kind: String, xform: Transform3D, material: String) -> void:
	var key := [kind, material]
	if not _batches[storey].has(key):
		_batches[storey][key] = []
	_batches[storey][key].append(xform)


func _box(storey: int, at: Vector3, size: Vector3, material: String, turn := Vector3.ZERO) -> void:
	_add(storey, "box", Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at + Vector3.UP * storey * h), material)


func _round(storey: int, at: Vector3, size: Vector3, material: String, kind := "drum") -> void:
	_add(storey, kind, Transform3D(Basis.from_scale(size), at + Vector3.UP * storey * h), material)


func _flush() -> void:
	var box := BoxMesh.new()
	var drum := CylinderMesh.new()
	drum.top_radius = 0.5
	drum.bottom_radius = 0.5
	drum.height = 1.0
	drum.radial_segments = 14
	var cone := drum.duplicate()
	cone.top_radius = 0.08
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_meshes = {"box": box, "drum": drum, "cone": cone, "ball": ball, "quad": quad}
	for storey in levels.size():
		var sconces: Array[Transform3D] = []
		sconces.assign(_sconces[storey])
		RoyalProps.batch(levels[storey], "WallSconce", sconces)
		for key: Array in _batches[storey]:
			var mesh: Mesh = _meshes[key[0]].duplicate()
			mesh.material = _mat(key[1])
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = _batches[storey][key].size()
			for i in batch.instance_count:
				batch.set_instance_transform(i, _batches[storey][key][i])
			var cluster := MultiMeshInstance3D.new()
			cluster.multimesh = batch
			if key[0] == "quad" or key[1] in ["flame", "gold"]:
				cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			levels[storey].add_child(cluster)


func _block(storey: int, at: Vector2, size: Vector2) -> void:
	floor_blocks[storey].append(Rect2(at - size * 0.5, size))


# Both the walk surface and camera use the same floor openings.
func _floor_tiles(i: int, plan: Rect2, holes: Array[Rect2], material: String, underside: bool) -> void:
	_floor_camera_bounds(i, plan, holes)
	var xs := _tile_edges(plan.position.x, plan.end.x, holes, 0)
	var zs := _tile_edges(plan.position.y, plan.end.y, holes, 1)
	for xi in xs.size() - 1:
		for zi in zs.size() - 1:
			var cell := Rect2(Vector2(xs[xi], zs[zi]), Vector2(xs[xi + 1] - xs[xi], zs[zi + 1] - zs[zi]))
			var middle := cell.get_center()
			var cut := false
			for hole in holes:
				if hole.has_point(middle):
					cut = true
					break
			if cut:
				continue
			_box(i, Vector3(middle.x, -0.1, middle.y), Vector3(cell.size.x, 0.2, cell.size.y), material)
			if underside:
				_box(i, Vector3(middle.x, -0.24, middle.y), Vector3(cell.size.x, 0.08, cell.size.y), "dark" if int(floor(middle.x)) % 4 == 0 or int(floor(middle.y)) % 4 == 0 else "trim")


func _floor_camera_bounds(i: int, plan: Rect2, holes: Array[Rect2]) -> void:
	var parts: Array[Rect2] = [plan]
	for hole in holes:
		var next: Array[Rect2] = []
		for part in parts:
			var cut := part.intersection(hole)
			if not cut.has_area():
				next.append(part)
				continue
			for section: Rect2 in [
				Rect2(part.position.x, part.position.y, part.size.x, cut.position.y - part.position.y),
				Rect2(part.position.x, cut.end.y, part.size.x, part.end.y - cut.end.y),
				Rect2(part.position.x, cut.position.y, cut.position.x - part.position.x, cut.size.y),
				Rect2(cut.end.x, cut.position.y, part.end.x - cut.end.x, cut.size.y),
			]:
				if section.has_area():
					next.append(section)
		parts = next
	for part in parts:
		var center := part.get_center()
		_bound(i, Vector3(center.x, -0.13, center.y), Vector3(part.size.x, 0.25, part.size.y))


func _tile_edges(first: float, last: float, holes: Array[Rect2], axis: int) -> Array[float]:
	var edges: Array[float] = [first, last]
	for step in range(1, ceili(last - first)):
		edges.append(first + step)
	for hole in holes:
		for coordinate: float in [hole.position[axis], hole.end[axis]]:
			if coordinate > first and coordinate < last and not edges.has(coordinate):
				edges.append(coordinate)
	edges.sort()
	return edges


func _solid_box(i: int, at: Vector3, size: Vector3, material: String) -> void:
	_box(i, at, size, material)
	_block(i, Vector2(at.x, at.z), Vector2(size.x, size.z))
	_bound(i, at, size)


func _bound(i: int, at: Vector3, size: Vector3) -> void:
	camera_boxes.append(AABB(at + Vector3.UP * i * h - size * 0.5, size))


# --- architecture ---------------------------------------------------------

func _storey(i: int) -> void:
	var half: float = floors[i][0]
	var back: float = floors[i][1]
	var front: float = TERRACE_DOORS if i == 4 else floors[i][2]
	if i == 0:
		_grand_hall.ground_floor(self)
	else:
		_floor_tiles(i, Rect2(-half, back, half * 2.0, front - back), floor_openings(i), "floor", true)
	if i == 4:
		_floor_tiles(i, Rect2(-half, front, half * 2.0, floors[i][2] - front), [], "flagstone", true)
	var tall := h
	_ceiling(i)
	_box(i, Vector3(0, tall * 0.5, back - 0.2), Vector3(half * 2.0 + 0.8, tall, 0.4), "wall")
	for side: float in [-1.0, 1.0]:
		var wing_end: float = GrandiaHall.WEST_END if i == 0 and side < 0.0 else front
		_box(i, Vector3(side * (half + 0.2), tall * 0.5, (back + wing_end) * 0.5), Vector3(0.4, tall, wing_end - back), "wall")
	# Plinth, cornice, pilasters and tall windows.
	_solid_box(i, Vector3(0, 0.18, back + 0.08), Vector3(half * 2.0, 0.36, 0.16), "dark")
	_box(i, Vector3(0, tall - 0.14, back + 0.12), Vector3(half * 2.0, 0.26, 0.3), "trim")
	var bays := int(half * 2.0 / 3.6)
	for k in bays + 1:
		var px := -half + half * 2.0 * k / bays
		_solid_box(i, Vector3(px, tall * 0.5, back + 0.16), Vector3(0.5, tall, 0.32), "trim")
		if i >= 2 and k < bays:
			var wx := px + half / bays
			windows.add_opening(Vector3(wx, i * h + 0.67, back + 0.01), Vector2(1.50, 3.61), 0.0)
			_wall_dressing.curtains(levels[i], Vector3(wx, i * h + 0.48, back + 0.018))
			_solid_box(i, Vector3(wx, 0.38, back + 0.18), Vector3(1.4, 0.12, 0.34), "trim")
	if i == 1:
		for x: float in [-7.2, 7.2]:
			_wall_dressing.painting(levels[i], Vector3(x, h + 2.55, back + 0.015), x > 0.0)
			_block(i, Vector2(x, back + 0.08), Vector2(1.50, 0.16))
			_bound(i, Vector3(x, 2.55, back + 0.08), Vector3(1.50, 2.23, 0.17))
	var bay_z := int((front - back) / 3.6)
	for k in bay_z:
		var z := back + (front - back) * (k + 0.5) / bay_z
		for side: float in [-1.0, 1.0]:
			if i == 0 and side < 0.0 and z >= GrandiaHall.WEST_END:
				continue
			_solid_box(i, Vector3(side * (half - 0.1), tall * 0.5, z), Vector3(0.26, tall, 0.5), "trim")
			_sconces[i].append(Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * (half - 0.226), i * h + 1.91, z)))
			var mid := z + (front - back) * 0.5 / bay_z
			if k < bay_z - 1 and not (i == 0 and side < 0.0 and (absf(mid + 8.0) < 1.2 or mid > GrandiaHall.WEST_END - 1.0)):
				windows.add_opening(Vector3(side * (half - 0.008), i * h + 0.68, mid), Vector2(1.38, 3.32), -side * PI * 0.5)
	for side: float in [-1.0, 1.0]:
		_window_light(i, Vector3(side * (half - 0.54), 2.30, lerpf(back, front, 0.42)), Vector3.RIGHT * -side, 16.8)
		_lantern(i, Vector3(side * (half - 0.39), 2.37, lerpf(back, front, 0.65)), -side * PI * 0.5, 2.75)
		_lantern(i, Vector3(side * half * 0.35, 2.66, back + 0.18), 0.0, 2.45)


func _column(i: int, x: float, z: float) -> void:
	var tall := h - 0.2
	_box(i, Vector3(x, 0.14, z), Vector3(0.86, 0.28, 0.86), "dark")
	_round(i, Vector3(x, 0.36, z), Vector3(0.7, 0.16, 0.7), "gold")
	_round(i, Vector3(x, tall * 0.5, z), Vector3(0.52, tall - 0.5, 0.52), "trim")
	_round(i, Vector3(x, tall - 0.3, z), Vector3(0.72, 0.16, 0.72), "gold")
	_box(i, Vector3(x, tall - 0.1, z), Vector3(0.9, 0.22, 0.9), "trim")
	_block(i, Vector2(x, z), Vector2(0.86, 0.86))
	_bound(i, Vector3(x, tall * 0.5, z), Vector3(0.73, tall, 0.73))


func _carpet(i: int, centre: Vector2, size: Vector2, colour := "red") -> void:
	_box(i, Vector3(centre.x, 0.012, centre.y), Vector3(size.x, 0.02, size.y), colour)
	for side in [-1.0, 1.0]:
		_box(i, Vector3(centre.x + side * size.x * 0.5, 0.02, centre.y), Vector3(0.12, 0.03, size.y), "gold")


func _chandelier(i: int, x: float, z: float) -> void:
	var size := 0.65 if h < 4.0 else 1.0
	var ceiling := (i + 1) * h - 0.27
	_lit(RoyalProps.chandelier(levels[i], Vector3(x, i * h + h * 0.65, z), ceiling, size, 1.38))

func _armour(i: int, x: float, z: float) -> void:
	_display_armour(i, x, z, false)

func _plant(i: int, x: float, z: float) -> void:
	RoyalProps.place(levels[i], "Jar", Vector3(x, i * h, z), Vector3(1.12, 0.86, 1.12))
	var shrub := MeshInstance3D.new()
	shrub.mesh = _plant_models.ground("shrub")
	shrub.position = Vector3(x, i * h + 0.54, z)
	shrub.scale = Vector3(0.85, 1.28, 0.85)
	shrub.rotation.y = x * 0.7 + z
	levels[i].add_child(shrub)
	_block(i, Vector2(x, z), Vector2(0.65, 0.65))


func _table(i: int, x: float, z: float, wide: float, deep: float, cloth := "", turn := 0.0) -> void:
	var model := "DiningTable" if cloth.is_empty() else "DressedTable"
	var scale_factor := Vector3(wide / 1.6, 1.0, deep / 1.05)
	if deep > 5.0:
		model = "BanquetTable"
		scale_factor = Vector3(wide / 2.2, 1.0, deep / 9.0)
	RoyalProps.place(levels[i], model, Vector3(x, i * h, z), scale_factor, turn)
	var outer := Vector2(wide, deep + (0.16 if not cloth.is_empty() else 0.0))
	var direction := Vector2(absf(cos(turn)), absf(sin(turn)))
	var footprint := Vector2(outer.dot(direction), outer.dot(Vector2(direction.y, direction.x)))
	_block(i, Vector2(x, z), footprint)
	_bound(i, Vector3(x, 0.32, z), Vector3(footprint.x, 0.65, footprint.y))


func _chair(i: int, x: float, z: float, facing: float, turn := 0.0) -> void:
	RoyalProps.place(levels[i], "DiningChair", Vector3(x, i * h, z), Vector3.ONE, facing * PI * 0.5 + turn)
	var size := Vector2(0.55, 0.46) if is_zero_approx(turn) else Vector2(0.46, 0.55)
	_block(i, Vector2(x, z), size)
	_bound(i, Vector3(x, 0.45, z), Vector3(size.x, 0.9, size.y))


func _shelf(i: int, x: float, z: float, wide: float) -> void:
	var model := "Bookcase" if int(absf(x * 3 + z * 7)) % 2 == 0 else "BookcaseAlt"
	RoyalProps.place(levels[i], model, Vector3(x, i * h, z), Vector3(wide / 1.99, 1.0, 1.0))
	_block(i, Vector2(x, z), Vector2(wide, 0.56))
	_bound(i, Vector3(x, 0.92, z), Vector3(wide, 1.84, 0.54))


func _bed(i: int, x: float, z: float, colour: String, cottage := false, yaw := 0.0) -> void:
	var model := "StateBed" if h >= 4.0 and not cottage else "GuestBed"
	model += "Blue" if colour == "blue" else "Red"
	var size := Vector3(0.60, 0.72, 0.69) if cottage else Vector3.ONE if h >= 4.0 else Vector3(0.94, 1.0, 0.94)
	RoyalProps.place(levels[i], model, Vector3(x, i * h, z), size, yaw)
	var plan := Vector2(2.18 * size.x, 2.64 * size.z)
	if absf(sin(yaw)) > 0.5:
		plan = Vector2(plan.y, plan.x)
	_block(i, Vector2(x, z), plan)
	_bound(i, Vector3(x, 0.43, z), Vector3(plan.x, 0.86, plan.y))


func _stairway(i: int) -> void:
	var x: float = stairs[i][0]
	var foot: float = stairs[i][1]
	var head: float = stairs[i][2]
	var run := foot - head
	var width := stair_rect(i).size.x
	var royal := i == 0 and _grand_hall != null
	var steps := 24 if royal else 28
	var tread := run / steps
	var rise := h / steps
	_stair_shell(i, x, foot, head, tread, rise, steps)
	if royal:
		var runner_edge := GrandiaHall.RUNNER_WIDTH * 0.5 + 0.015
		var exposed_nosing := width * 0.5 - runner_edge - 0.035
		for k in steps:
			for side: float in [-1.0, 1.0]:
				var at := Vector3(x + side * (runner_edge + exposed_nosing * 0.5), (k + 1) * rise - 0.033, foot - tread * k + 0.012)
				_box(0, at, Vector3(exposed_nosing, 0.062, 0.106), "hall_stone")
	var spindles: Array[Transform3D] = []
	for k in range(0, steps, 2):
		var z := foot - tread * (k + 0.58)
		var y := rise * (k + 1)
		for side: float in [-1.0, 1.0]:
			var edge := x + side * (width * 0.5 - 0.12)
			if royal:
				var scale_factor := Vector3(0.67, 0.98, 0.67)
				spindles.append(Transform3D(Basis.from_scale(scale_factor), Vector3(edge, y, z)))
			else:
				_round(i, Vector3(edge, y + 0.32, z), Vector3(0.105, 0.66, 0.105), "trim")
	if royal:
		RoyalProps.batch(levels[0], "HallBaluster", spindles)
	_stair_runner(i, x, foot, tread, rise, steps)
	var pitch := atan(h / run)
	for side: float in [-1.0, 1.0]:
		var rail_x := x + side * (width * 0.5 - 0.12)
		var rail_size := Vector2(0.19, 0.115) if royal else Vector2(0.16, 0.105)
		_box(i, Vector3(rail_x, h * 0.5 + 0.70, (foot + head) * 0.5),
			Vector3(rail_size.x, rail_size.y, sqrt(run * run + h * h)), "hall_wood" if royal else "wood", Vector3(pitch, 0, 0))
		for end: Array in [[foot + 0.13, 0.0], [head - 0.13, h]]:
			_box(i, Vector3(rail_x, end[1] + 0.45, end[0]), Vector3(0.24, 0.90, 0.24), "dark")
			_box(i, Vector3(rail_x, end[1] + 0.89, end[0]), Vector3(0.265, 0.093, 0.265), "trim")
			if royal:
				RoyalProps.place(levels[0], "HallFinial", Vector3(rail_x, end[1] + 0.92, end[0]), Vector3.ONE * 0.82)
				_bound(i, Vector3(rail_x, end[1] + 0.54, end[0]), Vector3(0.27, 1.08, 0.27))
			else:
				_round(i, Vector3(rail_x, end[1] + 0.98, end[0]), Vector3(0.17, 0.13, 0.17), "gold", "ball")


func _stair_shell(i: int, x: float, foot: float, head: float, tread: float, rise: float, steps: int) -> void:
	# Upper storey owns the landing. The solid flight ends exactly at the floor cut.
	var profile := PackedVector2Array([Vector2(foot, -0.17), Vector2(foot, 0.0)])
	for step in steps:
		var z := foot - step * tread
		profile.append(Vector2(z, (step + 1) * rise))
		profile.append(Vector2(head if step == steps - 1 else z - tread, (step + 1) * rise))
	profile.append(Vector2(head, -0.17))
	var half := stair_rect(i).size.x * 0.5
	var left := x - half + 0.003
	var right := x + half - 0.003
	var offset_y := i * h
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_mat("hall_stone" if i == 0 and _grand_hall else "trim"))
	for index in range(1, profile.size() - 2):
		var first := profile[index]
		var next := profile[index + 1]
		var normal := Vector3.UP if is_equal_approx(first.y, next.y) else Vector3.BACK
		_stair_span(tool, left, right, first, next, offset_y, normal)
	var mesh := tool.commit()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_mat("wall"))
	# Cap the rear, sole and lip. Use outward normals so the stone is visible beneath the landing.
	_stair_span(tool, left, right, profile[-2], profile[-1], offset_y, Vector3.FORWARD)
	_stair_span(tool, left, right, profile[-1], profile[0], offset_y, Vector3.DOWN)
	_stair_span(tool, left, right, profile[0], profile[1], offset_y, Vector3.BACK)
	var triangles := Geometry2D.triangulate_polygon(profile)
	for index in range(0, triangles.size(), 3):
		var q := profile[triangles[index]]
		var r := profile[triangles[index + 1]]
		var s := profile[triangles[index + 2]]
		for side in [left, right]:
			var normal := Vector3.LEFT if side == left else Vector3.RIGHT
			_stone_face(tool, Vector3(side, q.y + offset_y, q.x), Vector3(side, r.y + offset_y, r.x), Vector3(side, s.y + offset_y, s.x), normal)
	var stone := MeshInstance3D.new()
	stone.name = "StairMasonry"
	stone.mesh = tool.commit(mesh)
	levels[i].add_child(stone, true)
	# Short camera volumes follow the flight without filling the open space above the steps.
	const GROUP := 4
	for step in range(0, steps, GROUP):
		var count := mini(GROUP, steps - step)
		var top := (step + 1) * rise
		var depth := count * tread
		_bound(i, Vector3(x, (top - 0.17) * 0.5, foot - step * tread - depth * 0.5),
			Vector3(right - left, top + 0.17, depth))


func _stair_span(tool: SurfaceTool, left: float, right: float, first: Vector2, next: Vector2, height: float, normal: Vector3) -> void:
	var a := Vector3(left, first.y + height, first.x)
	var b := Vector3(right, first.y + height, first.x)
	var c := Vector3(right, next.y + height, next.x)
	var d := Vector3(left, next.y + height, next.x)
	_stone_face(tool, a, b, c, normal)
	_stone_face(tool, a, c, d, normal)


func _stone_face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var points := [a, b, c] if (b - a).cross(c - a).dot(normal) < 0.0 else [a, c, b]
	for point: Vector3 in points:
		tool.set_normal(normal)
		tool.add_vertex(point)


func _stair_runner(i: int, x: float, foot: float, tread: float, rise: float, steps: int) -> void:
	if not _materials.has("stair_runner"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = preload("res://assets/town/carpet.webp")
		material.albedo_color = Color("#e4bdba")
		material.roughness = 0.89
		_materials["stair_runner"] = material
	var ribbon := SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var royal := i == 0 and _grand_hall != null
	ribbon.set_material(_grand_hall.runner_paint if royal else _materials["stair_runner"])
	var distance := GrandiaHall.FRONT_RUNNER - foot if royal else 0.0
	var width := GrandiaHall.RUNNER_WIDTH * 0.5 if royal else stair_rect(i).size.x * 0.2425
	for step in steps:
		var z := foot - step * tread
		var y := i * h + step * rise
		var first := Vector3(x - width, y + 0.014, z + 0.012)
		var corner := first + Vector3.UP * rise
		var next := corner + Vector3.FORWARD * (tread + (0.012 if step == steps - 1 else 0.0))
		_runner_strip(ribbon, first, corner, width * 2.0, distance, rise, Vector3.BACK, royal)
		distance += rise
		_runner_strip(ribbon, corner, next, width * 2.0, distance, tread, Vector3.UP, royal)
		distance += tread
	var runner := MeshInstance3D.new()
	runner.name = "FittedStairRunner"
	runner.mesh = ribbon.commit()
	levels[i].add_child(runner, true)


func _runner_strip(tool: SurfaceTool, first: Vector3, end: Vector3, width: float, distance: float, extent: float, normal: Vector3, hall := false) -> void:
	for uv: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.RIGHT]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(uv.x, distance + uv.y * extent) if hall else Vector2(uv.x * width, distance + uv.y * extent) * 0.64)
		tool.add_vertex(first.lerp(end, uv.y) + Vector3.RIGHT * (uv.x * width))


# --- rooms -----------------------------------------------------------------

func _ground_floor() -> void:
	# West wing: banquet hall.
	_table(0, -13.0, -7.0, 2.2, 9.0, "linen")
	for z in [-10.0, -7.0, -4.0]:
		RoyalProps.place(levels[0], "Jar", Vector3(-13.0, 0.649, z), Vector3.ONE * 0.49, z)
	for k in 7:
		var z := -10.6 + k * 1.2
		_chair(0, -14.6, z, 1.0)
		_chair(0, -11.4, z, -1.0)
		for side in [-1.0, 1.0]:
			RoyalProps.place(levels[0], "PlaceSetting", Vector3(-13 + 0.72 * side, 0.618, z), Vector3.ONE, side * PI * 0.5)
	_block(0, Vector2(-13, -7), Vector2(4.0, 9.2))
	_hearth(0, Vector3(-21.97, 0, -8.0), PI * 0.5, 1.0)
	_chandelier(0, -13.0, -9.5)
	_chandelier(0, -13.0, -4.5)
	# East wing: guard hall.
	_carpet(0, Vector2(14.0, -8.0), Vector2(3.0, 13.0), "blue")
	for k in 4:
		_armour(0, 19.8, -15.0 + k * 4.2)
		_armour(0, 9.0, -15.0 + k * 4.2)
	_table(0, 14.0, -16.0, 3.4, 1.6)
	_chandelier(0, 14.0, -8.0)
	for z in [-15.0, -10.0, -5.0]:
		for side in [-1.0, 1.0]:
			_column(0, side * 17.5 if side < 0 else 21.0, z)


func _gallery() -> void:
	# Library to the east, guest beds to the west.
	for k in 3:
		for z in [-15.0, -11.5, -8.0]:
			_shelf(1, 11.6 + k * 2.48, z, 1.87)
	_table(1, 12.0, -4.0, 3.6, 1.4)
	_chandelier(1, 12.0, -5.0)
	for k in 2:
		_bed(1, -15.8, -16.0 + k * 4.0, "blue")
	_table(1, -10.5, -18.35, 1.6, 1.0, "linen")
	_chair(1, -11.65, -18.35, 1.0)
	_chair(1, -9.35, -18.35, -1.0)


func _throne_floor() -> void:
	_carpet(2, Vector2(0, -12.2), Vector2(3.2, 5.8))
	for side in [-1.0, 1.0]:
		for z in [-12.0, -8.0, -4.0]:
			_column(2, side * 6.2, z)
		_armour(2, side * 2.6, -13.6)
		_plant(2, side * 12.6, -16.6)
		_chandelier(2, side * 11.15, -9.0)
	for step in 3:
		_box(2, Vector3(0, 0.05 + step * 0.1, -16.3 - step * 0.25), Vector3(6.4 - step * 0.8, 0.1, 3.0 - step * 0.5), "trim")
	for x in [-0.8, 0.8]:
		RoyalProps.place(levels[2], "StateThrone", Vector3(x, 2 * h + 0.305, -17.05))
		_bound(2, Vector3(x, 1.46, -17.05), Vector3(1.12, 2.34, 0.94))
	_block(2, Vector2(0, -16.8), Vector2(6.4, 2.6))


func _royal_floor() -> void:
	_carpet(3, Vector2(0, -12.6), Vector2(2.6, 5.4))
	for side in [-1.0, 1.0]:
		var colour := "red" if side < 0.0 else "blue"
		_bed(3, side * 8.2, -14.55, colour)
		_shelf(3, side * 4.2, -15.4, 2.2)
		_table(3, side * 3.6, -15.2, 1.4, 0.9, "linen")
		_plant(3, side * 10.2, -1.9)
		_column(3, side * 3.0, -12.5)
		_chandelier(3, side * 6.0, -8.0)


func _top_floor() -> void:
	_carpet(4, Vector2(0, -11.6), Vector2(4.0, 4.0), "blue")
	for side in [-1.0, 1.0]:
		for z in [-12.6, -3.4]:
			_column(4, side * 6.0, z)
	RoyalProps.place(levels[4], "RoyalHeirloom", Vector3(0, 4 * h, -11.0))
	_bound(4, Vector3(0, 0.47, -11.0), Vector3(1.44, 0.94, 1.44))
	_block(4, Vector2(0, -11.0), Vector2(1.5, 1.5))


func _quad(i: int, at: Vector3, size: Vector2, material: String, turn := Vector3.ZERO) -> void:
	_add(i, "quad", Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3(size.x, size.y, 1)), at + Vector3.UP * i * h), material)


# A soft strip of shadow on the floor, darkest toward the given wall.
func _floor_shade(i: int, at: Vector3, long: float, deep: float, turn: float) -> void:
	var lay := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI * 0.5)
	_add(i, "quad", Transform3D(lay * Basis.from_scale(Vector3(long, deep, 1)), at + Vector3.UP * (i * h + 0.036)), "shade")


func _arch(i: int, x: float, z0: float, z1: float) -> void:
	# A round arch springing between two columns of a colonnade.
	var mid := (z0 + z1) * 0.5
	var half := absf(z1 - z0) * 0.5
	for k in 13:
		var angle := PI * k / 12.0
		_box(i, Vector3(x, h - 1.1 + sin(angle) * 0.62, mid + cos(angle) * half), Vector3(0.42, 0.24, half * PI / 11.0), "trim" if k % 2 == 0 else "wall", Vector3(PI * 0.5 - angle, 0, 0))


func _statue(i: int, x: float, z: float) -> void:
	_display_armour(i, x, z, true)


func _display_armour(i: int, x: float, z: float, stone: bool) -> void:
	var pedestal := 0.59 if stone else 0.34
	_box(i, Vector3(x, 0.07, z), Vector3(1.26, 0.14, 0.83), "dark")
	_box(i, Vector3(x, pedestal * 0.5, z), Vector3(1.11, pedestal, 0.72), "wall")
	_box(i, Vector3(x, pedestal - 0.024, z), Vector3(1.24, 0.064, 0.81), "trim")
	var left := -1.0 if x < 0.0 else 1.0
	RoyalProps.place(levels[i], "Armour", Vector3(x, i * h + pedestal, z), Vector3.ONE, -left * 0.22, stone)
	_block(i, Vector2(x, z), Vector2(1.26, 0.83))
	_bound(i, Vector3(x, 1.13, z), Vector3(1.23, 2.26, 0.74))

func _dressing() -> void:
	for i in 5:
		var half: float = floors[i][0]
		var back: float = floors[i][1]
		var front: float = TERRACE_DOORS if i == 4 else floors[i][2]
		_floor_shade(i, Vector3(0, 0, back + 0.55), half * 2.0, 1.1, PI)
		for side: float in [-1.0, 1.0]:
			var wing_end: float = GrandiaHall.WEST_END if i == 0 and side < 0.0 else front
			var wing_mid := (back + wing_end) * 0.5
			_floor_shade(i, Vector3(side * (half - 0.5), 0, wing_mid), wing_end - back, 1.0, side * PI * 0.5)
			_solid_box(i, Vector3(side * (half - 0.04), 0.3, wing_mid), Vector3(0.1, 0.6, wing_end - back), "dark")
			_box(i, Vector3(side * (half - 0.08), 0.63, wing_mid), Vector3(0.14, 0.07, wing_end - back), "gold")
		_box(i, Vector3(0, 0.63, back + 0.18), Vector3(half * 2.0, 0.07, 0.14), "gold")
	for side in [-1.0, 1.0]:
		for z in [-12.0, -8.0]:
			_arch(2, side * 6.2, z, z + 4.0)
		for z in [-12.0, -4.0]:
			_wall_dressing.banner(levels[2], Vector3(side * 6.2, 2.0 * h + 3.24, z + 0.25), 0.65, 1.53, Color("#294765"))
		_statue(0, side * 8.4, -18.4)
		_statue(2, side * 5.6, -15.8)
		_statue(4, side * 3.6, -12.4)
		# Borders that give the carpets their weave.
		for edge in [1.45, 1.2]:
			_box(2, Vector3(side * (edge - 0.1), 0.028, -12.2), Vector3(0.06, 0.012, 5.6), "gold")
	RoyalProps.place(levels[2], "ThroneCanopy", Vector3(0, 2.0 * h, -17.06))
	_bound(2, Vector3(0, 2.81, -17.14), Vector3(4.27, 0.37, 1.85))
	for side in [-1.0, 1.0]:
		var foot := Vector2(side * 2.017, -17.72)
		_block(2, foot, Vector2(0.30, 0.30))
		_bound(2, Vector3(foot.x, 1.65, foot.y), Vector3(0.30, 2.7, 0.30))


# Closes the strip above each storey that the narrower one above does not cover.
func _ceiling(i: int) -> void:
	var plan: Array = floors[i]
	var above: Array = floors[i + 1] if i < 4 else [0.0, plan[2], plan[2]]
	var side_width: float = plan[0] - above[0]
	if i < 4:
		if side_width > 0.1:
			for side in [-1.0, 1.0]:
				var wing_end: float = GrandiaHall.WEST_END if i == 0 and side < 0 else plan[2]
				var centre := Vector3(side * (above[0] + side_width * 0.5), h - 0.12, (plan[1] + wing_end) * 0.5)
				var size := Vector3(side_width, 0.16, wing_end - plan[1])
				_box(i, centre, size, "dark")
				_bound(i, centre, size)
		for end: Array in [[plan[1], above[1]], [above[2], plan[2]]]:
			var deep: float = end[1] - end[0]
			if deep > 0.04:
				var centre := Vector3(0, h - 0.12, (end[0] + end[1]) * 0.5)
				var size := Vector3(above[0] * 2.0, 0.16, deep)
				_box(i, centre, size, "dark")
				_bound(i, centre, size)
	else:
		var width: float = plan[0] * 2.0
		var deep: float = TERRACE_DOORS - plan[1]
		var centre := Vector3(0, h - 0.12, (plan[1] + TERRACE_DOORS) * 0.5)
		_box(i, centre, Vector3(width, 0.18, deep), "dark")
		_bound(i, centre, Vector3(width, 0.18, deep))
		for x: float in [-6.8, -3.4, 0.0, 3.4, 6.8]:
			_box(i, centre + Vector3(x, -0.14, 0), Vector3(0.29, 0.28, deep), "wood")


func _entrance(scale_factor: float, span: float) -> void:
	var z: float = floors[0][2] + 0.24
	var half: float = floors[0][0]
	_solid_box(0, Vector3((half + span) * 0.5, h * 0.5, z), Vector3(half - span, h, 0.41), "wall")
	RoyalProps.wall_over_arch(levels[0], Vector3(0, 0, z), h, 0.17, _mat("wall"), scale_factor)
	RoyalProps.gate(levels[0], Vector3(0, 0, z), _mat("wall"), _mat("trim"), true, scale_factor)
	for side in [-1.0, 1.0]:
		var leaf := RoyalProps.gate_leaf_centre(Vector3(0, 0, z), side, true, scale_factor)
		floor_angles[0].append([Vector2(leaf.x, leaf.z), Vector2(2.83, 0.32) * scale_factor, RoyalProps.gate_turn(side, true)])
		_block(0, Vector2(side * (RoyalProps.RADIUS + 0.305) * scale_factor, z), Vector2(0.61, 0.97) * scale_factor)


func _front_wall(i: int) -> void:
	var half: float = floors[i][0]
	var z: float = floors[i][2] + 0.24
	_box(i, Vector3(0, h * 0.5, z), Vector3(half * 2.0 + 0.40, h, 0.46), "wall")
	_bound(i, Vector3(0, h * 0.5, z), Vector3(half * 2.0, h, 0.40))


func _wings() -> void:
	# Wide openings preserve the parade route and the return corridor behind the stairs.
	for side: float in [-1.0, 1.0]:
		_partition(1, Vector2.DOWN, side * 6.83, Vector2(-19.65, -9.83), [Vector2(-16.37, -14.27)], "wall")
		_partition(3, Vector2.DOWN, side * 4.77, Vector2(-15.65, -4.06), [Vector2(-11.24, -9.48), Vector2(-6.81, -5.12)], "wall")
		_lantern(1, Vector3(side * 6.60, 2.63, -18.30), -side * PI * 0.5, 2.3)
		_lantern(3, Vector3(side * 4.56, 2.32, -12.26), -side * PI * 0.5, 2.2)
	_partition(1, Vector2.RIGHT, -6.65, Vector2(7.67, 17.77), [Vector2(10.63, 12.73), Vector2(15.33, 16.94)], "wall")
	_partition(2, Vector2.RIGHT, -10.82, Vector2(-14.75, 14.75),
		[Vector2(-12.9, -10.65), Vector2(-7.70, -5.40), Vector2(-3.00, 3.00), Vector2(5.40, 7.70)], "wall")
	_partition(4, Vector2.RIGHT, -2.47, Vector2(-9.70, 9.70),
		[Vector2(-8.23, -6.19), Vector2(-2.60, 2.60), Vector2(6.19, 8.23)], "wall")
	_carpet(4, Vector2(0, -0.71), Vector2(12.05, 1.72), "blue")
	for x: float in [-7.65, 7.65]:
		_lantern(4, Vector3(x * 0.70, 2.68, -2.24), PI, 2.14)


func _loggia(i: int) -> void:
	var plan := floor_rect(i)
	var open_terrace := i == 4
	var z := TERRACE_DOORS if open_terrace else plan.end.y + 0.075
	var sill := 0.0 if open_terrace else 0.58
	var span := 1.49 if i == 4 else 1.23
	var centres := [-6.75, -3.38, 0.0, 3.38, 6.75] if i == 4 else [-6.80, -3.45, 0.0, 3.45, 6.80]
	var cursor := plan.position.x
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.set_material(_mat("trim"))
	var spring := 3.08 if i == 4 else 2.94
	var rise := 1.34 if i == 4 else 1.06
	for centre: float in centres:
		var left := centre - span
		var right := centre + span
		_solid_box(i, Vector3((cursor + left) * 0.5, h * 0.5, z), Vector3(left - cursor, h, 0.59), "wall")
		if not open_terrace:
			_box(i, Vector3(centre, sill * 0.47, z), Vector3(span * 2.0, sill * 0.94, 0.55), "wall")
			_box(i, Vector3(centre, sill, z), Vector3(span * 2.0 + 0.12, 0.123, 0.81), "trim")
		for side: float in [-1.0, 1.0]:
			_box(i, Vector3(centre + side * (span + 0.043), (spring + sill) * 0.5, z - 0.301),
				Vector3(0.16, spring - sill, 0.165), "trim")
			_box(i, Vector3(centre + side * (span + 0.052), spring, z - 0.304), Vector3(0.26, 0.16, 0.21), "dark")
		for k in 16:
			var a := PI * k / 16.0
			var b := PI * (k + 1) / 16.0
			var x0 := centre - span * cos(a)
			var x1 := centre - span * cos(b)
			var y0 := i * h + spring + rise * sin(a)
			var y1 := i * h + spring + rise * sin(b)
			var top := (i + 1) * h
			for face: float in [-1.0, 1.0]:
				var edge := z + face * 0.308
				var n := face * Vector3.BACK
				_stone_face(stone, Vector3(x0, y0, edge), Vector3(x1, y1, edge), Vector3(x1, top, edge), n)
				_stone_face(stone, Vector3(x0, y0, edge), Vector3(x1, top, edge), Vector3(x0, top, edge), n)
			var north := z - 0.308
			var south := z + 0.308
			var under := Vector3(y1 - y0, x0 - x1, 0).normalized()
			_stone_face(stone, Vector3(x0, y0, north), Vector3(x1, y1, north), Vector3(x1, y1, south), under)
			_stone_face(stone, Vector3(x0, y0, north), Vector3(x1, y1, south), Vector3(x0, y0, south), under)
		cursor = right
	_solid_box(i, Vector3((cursor + plan.end.x) * 0.5, h * 0.5, z), Vector3(plan.end.x - cursor, h, 0.59), "wall")
	var arcade := MeshInstance3D.new()
	arcade.name = "OpenCityArcade"
	arcade.mesh = stone.commit()
	levels[i].add_child(arcade)
	_box(i, Vector3(0, h - 0.14, z - 0.28), Vector3(plan.size.x, 0.22, 0.19), "dark")
	for x: float in [-5.2, 0.0, 5.2]:
		_window_light(i, Vector3(x, 2.54, z - 0.60), Vector3.FORWARD, 12.0)
	if open_terrace:
		_terrace_rail(i, Vector2(0, plan.end.y - 0.11), Vector2.RIGHT, plan.size.x)
		for side: float in [-1.0, 1.0]:
			var span_z := plan.end.y - TERRACE_DOORS
			_terrace_rail(i, Vector2(side * (plan.size.x * 0.5 - 0.11), TERRACE_DOORS + span_z * 0.5),
				Vector2.DOWN, span_z)


func _terrace_rail(i: int, centre: Vector2, axis: Vector2, length: float) -> void:
	var at := Vector3(centre.x, 0, centre.y)
	var forward := Vector3(axis.x, 0, axis.y)
	var width := Vector3(axis.y, 0, axis.x)
	_box(i, at + Vector3.UP * 0.075, forward * length + width * 0.27 + Vector3.UP * 0.15, "dark")
	_box(i, at + Vector3.UP * 0.64, forward * length + width * 0.31 + Vector3.UP * 0.13, "trim")
	var segments := ceili(length / 0.52)
	for k in segments + 1:
		var p := at + forward * (float(k) * length / segments - length * 0.5)
		var pillar := k % 5 == 0 or k == segments
		var size := 0.27 if pillar else 0.126
		_round(i, p + Vector3.UP * 0.32, Vector3(size, 0.61, size), "trim" if pillar else "marblewhite")
	_block(i, centre, axis * length + Vector2(axis.y, axis.x) * 0.24)
	_bound(i, at + Vector3.UP * 0.34, forward * length + width * 0.24 + Vector3.UP * 0.66)
