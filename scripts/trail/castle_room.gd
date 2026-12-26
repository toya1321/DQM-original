extends Node3D
# The whole keep: five storeys joined by stairs, sized like the exterior.

var h := 5.0
# Open well through the upper floors: the whole keep is visible from below.
var atrium := Rect2(-5.0, -9.0, 10.0, 6.0)
# half width, back, front: storeys step back like the towers outside.
var floors: Array = [[22.0, -20.0, 3.8], [18.0, -20.0, 1.5], [15.0, -18.0, 1.5], [12.0, -16.0, 1.0], [10.0, -14.0, 1.0]]
# x, foot z, head z. Stair i joins storey i to storey i + 1.
var stairs: Array = [[0.0, -10.0, -18.0], [-11.5, -4.0, -12.0], [9.0, -4.0, -12.0], [-8.0, -4.0, -12.0]]
var stair_half := 1.6
const NAMES := ["1階　大広間", "2階　回廊と書庫", "3階　玉座の間", "4階　王族の間", "5階　展望の間"]

var footprints: Array = []
var camera_boxes: Array = []
var floor_blocks: Array = [[], [], [], [], []]
var levels: Array = []
var _batches: Array = [{}, {}, {}, {}, {}]
var _materials: Dictionary = {}
var _meshes: Dictionary = {}


func stair_rect(i: int) -> Rect2:
	var s: Array = stairs[i]
	return Rect2(s[0] - stair_half, s[2], stair_half * 2.0, s[1] - s[2])


func build_room(_id: String) -> void:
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
	_dressing()
	_front_wall(0, "wall", 2.2)
	for i in range(1, 5):
		_front_wall(i, "wall", 0.0)
	_great_chandelier()
	_flush()
	show_floor(0)


func show_floor(_storey_now: int) -> void:
	pass


# --- materials and batched shapes ----------------------------------------

func _mat(name: String) -> Material:
	if _materials.has(name):
		return _materials[name]
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.85
	mat.metallic_specular = 0.25
	var paint := {"wall": ["castle_wall", Color("#d9d2cc"), 0.3], "trim": ["castle_wall", Color("#f2eadc"), 0.8], "dark": ["castle_wall", Color("#8d7b78"), 0.55],
		"floor": ["marble", Color("#bfb3a4"), 0.14], "red": ["carpet", Color(0.82, 0.76, 0.78), 0.42], "blue": ["carpet", Color(0.38, 0.75, 2.4), 0.42], "wood": ["wood", Color("#b98a66"), 0.5]}
	var flat := {"gold": Color("#d9ad55"), "steel": Color("#d5deec"), "linen": Color("#f0e9da"), "leaf": Color("#4f8444"), "flame": Color("#ffd27a"), "water": Color("#6bb4cc"), "black": Color("#17121a"), "velvet": Color("#8e1f35"), "marblewhite": Color("#e9e4d8")}
	if paint.has(name):
		var entry: Array = paint[name]
		mat.albedo_texture = load("res://assets/town/%s.webp" % entry[0])
		mat.albedo_color = entry[1]
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * entry[2]
	elif name in ["tapestry", "shade", "glow"]:
		mat.albedo_texture = load("res://assets/town/%s.webp" % name)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if name == "tapestry" else BaseMaterial3D.TRANSPARENCY_ALPHA
		if name != "tapestry":
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if name == "glow":
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = true
	elif name == "glass":
		mat.albedo_texture = load("res://assets/town/stained_glass.webp")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	for storey in 5:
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


# --- architecture ---------------------------------------------------------

func _storey(i: int) -> void:
	var half: float = floors[i][0]
	var back: float = floors[i][1]
	var front: float = floors[i][2]
	var hole := stair_rect(i - 1) if i > 0 else Rect2()
	var x := -half
	while x < half - 0.1:
		var z := back
		while z < front - 0.05:
			var cell := Rect2(x, z, minf(1.0, half - x), minf(1.0, front - z))
			if (not hole.has_area() or not hole.has_point(cell.get_center())) and (i == 0 or not atrium.has_point(cell.get_center())):
				_box(i, Vector3(cell.get_center().x, -0.1, cell.get_center().y), Vector3(cell.size.x, 0.2, cell.size.y), "floor")
				if i > 0:
					# Plaster underside, seen from the storey below.
					_box(i, Vector3(cell.get_center().x, -0.24, cell.get_center().y), Vector3(cell.size.x, 0.08, cell.size.y), "dark" if int(floor(x)) % 4 == 0 or int(floor(z)) % 4 == 0 else "trim")
			z += 1.0
		x += 1.0
	var tall := h - 0.2
	if i > 0:
		_balustrade(i)
	_ceiling(i)
	_box(i, Vector3(0, tall * 0.5, back - 0.2), Vector3(half * 2.0 + 0.8, tall, 0.4), "wall")
	for side in [-1.0, 1.0]:
		_box(i, Vector3(side * (half + 0.2), tall * 0.5, (back + front) * 0.5), Vector3(0.4, tall, front - back), "wall")
		# Low front parapet, open in the middle of the ground floor.
		var gap := 2.2 if i == 0 else 0.0
		_box(i, Vector3(side * (gap + half) * 0.5, 0.22, front + 0.12), Vector3(half - gap, 0.44, 0.24), "dark")
		for k in int((half - gap) / 1.2):
			_box(i, Vector3(side * (gap + 0.6 + k * 1.2), 0.54, front + 0.12), Vector3(0.3, 0.24, 0.34), "trim")
	# Plinth, cornice, pilasters and tall windows.
	_box(i, Vector3(0, 0.18, back + 0.08), Vector3(half * 2.0, 0.36, 0.16), "dark")
	_box(i, Vector3(0, tall - 0.14, back + 0.12), Vector3(half * 2.0, 0.26, 0.3), "trim")
	var bays := int(half * 2.0 / 3.6)
	for k in bays + 1:
		var px := -half + half * 2.0 * k / bays
		_box(i, Vector3(px, tall * 0.5, back + 0.16), Vector3(0.5, tall, 0.32), "trim")
		if k < bays:
			var wx := px + half / bays
			_add(i, "quad", Transform3D(Basis.from_scale(Vector3(1.5, 3.5, 1)), Vector3(wx, i * h + 2.35, back + 0.03)), "glass")
			_box(i, Vector3(wx, 0.38, back + 0.18), Vector3(1.4, 0.12, 0.34), "trim")
	var bay_z := int((front - back) / 3.6)
	for k in bay_z:
		var z := back + (front - back) * (k + 0.5) / bay_z
		for side in [-1.0, 1.0]:
			_box(i, Vector3(side * (half - 0.1), tall * 0.5, z), Vector3(0.26, tall, 0.5), "trim")
			_sconce(i, Vector3(side * (half - 0.3), 1.55, z))
			var mid := z + (front - back) * 0.5 / bay_z
			if k < bay_z - 1:
				_add(i, "quad", Transform3D(Basis(Vector3.UP, -side * PI * 0.5) * Basis.from_scale(Vector3(1.25, 3.0, 1)), Vector3(side * (half - 0.02), i * h + 2.2, mid)), "glass")
	for x_at in [-half * 0.5, half * 0.5]:
		var light := OmniLight3D.new()
		light.position = Vector3(x_at, i * h + 2.4, (back + front) * 0.5)
		light.light_color = Color("#ffdcae")
		light.light_energy = 0.4
		light.omni_range = half
		levels[i].add_child(light)


func _sconce(i: int, at: Vector3) -> void:
	_box(i, at, Vector3(0.16, 0.12, 0.16), "gold")
	_round(i, at + Vector3.UP * 0.2, Vector3(0.12, 0.26, 0.12), "flame", "ball")
	_quad(i, at + Vector3.UP * 0.22, Vector2(1.1, 1.1), "glow")


func _column(i: int, x: float, z: float) -> void:
	var tall := h - 0.2
	_box(i, Vector3(x, 0.14, z), Vector3(0.86, 0.28, 0.86), "dark")
	_round(i, Vector3(x, 0.36, z), Vector3(0.7, 0.16, 0.7), "gold")
	_round(i, Vector3(x, tall * 0.5, z), Vector3(0.52, tall - 0.5, 0.52), "trim")
	_round(i, Vector3(x, tall - 0.3, z), Vector3(0.72, 0.16, 0.72), "gold")
	_box(i, Vector3(x, tall - 0.1, z), Vector3(0.9, 0.22, 0.9), "trim")
	_block(i, Vector2(x, z), Vector2(0.8, 0.8))


func _carpet(i: int, centre: Vector2, size: Vector2, colour := "red") -> void:
	_box(i, Vector3(centre.x, 0.012, centre.y), Vector3(size.x, 0.02, size.y), colour)
	for side in [-1.0, 1.0]:
		_box(i, Vector3(centre.x + side * size.x * 0.5, 0.02, centre.y), Vector3(0.12, 0.03, size.y), "gold")


func _chandelier(i: int, x: float, z: float) -> void:
	_box(i, Vector3(x, 2.75, z), Vector3(0.04, 0.5, 0.04), "gold")
	for ring: Array in [[0.75, 2.45, 10], [0.4, 2.7, 6]]:
		for k in ring[2]:
			var turn: float = TAU * k / ring[2]
			var at := Vector3(x + cos(turn) * ring[0], ring[1], z + sin(turn) * ring[0])
			_box(i, at, Vector3(TAU * ring[0] / ring[2] * 1.05, 0.06, 0.06), "gold", Vector3(0, -turn - PI * 0.5, 0))
			_round(i, at + Vector3.UP * 0.1, Vector3(0.04, 0.1, 0.04), "flame", "ball")


func _banner(i: int, x: float, colour: String) -> void:
	var back: float = floors[i][1]
	_box(i, Vector3(x, 1.75, back + 0.36), Vector3(0.82, 1.7, 0.05), colour)
	_box(i, Vector3(x, 2.65, back + 0.38), Vector3(1.0, 0.09, 0.09), "gold")
	_box(i, Vector3(x, 1.9, back + 0.4), Vector3(0.34, 0.34, 0.02), "gold", Vector3(0, 0, PI * 0.25))


func _armour(i: int, x: float, z: float) -> void:
	_box(i, Vector3(x, 0.14, z), Vector3(0.66, 0.28, 0.66), "dark")
	for leg in [-0.12, 0.12]:
		_round(i, Vector3(x + leg, 0.54, z), Vector3(0.18, 0.52, 0.18), "steel")
	_round(i, Vector3(x, 1.02, z), Vector3(0.46, 0.5, 0.36), "steel")
	_round(i, Vector3(x, 1.43, z), Vector3(0.28, 0.32, 0.28), "steel", "ball")
	_box(i, Vector3(x, 1.63, z), Vector3(0.05, 0.16, 0.24), "red")
	_box(i, Vector3(x + 0.34, 1.05, z + 0.1), Vector3(0.05, 2.1, 0.05), "wood")
	_round(i, Vector3(x + 0.34, 2.2, z + 0.1), Vector3(0.14, 0.24, 0.14), "steel", "cone")
	# Shield, pauldrons, visor and breastplate crest.
	_box(i, Vector3(x - 0.3, 0.92, z + 0.24), Vector3(0.38, 0.52, 0.05), "gold")
	_box(i, Vector3(x - 0.3, 0.92, z + 0.27), Vector3(0.28, 0.42, 0.03), "velvet")
	for side in [-0.28, 0.28]:
		_round(i, Vector3(x + side, 1.22, z), Vector3(0.26, 0.2, 0.26), "steel", "ball")
	_box(i, Vector3(x, 1.43, z + 0.14), Vector3(0.2, 0.04, 0.02), "black")
	_box(i, Vector3(x, 1.02, z + 0.19), Vector3(0.14, 0.14, 0.02), "gold", Vector3(0, 0, PI * 0.25))
	_block(i, Vector2(x, z), Vector2(0.7, 0.7))


func _plant(i: int, x: float, z: float) -> void:
	_round(i, Vector3(x, 0.25, z), Vector3(0.6, 0.5, 0.6), "gold", "cone")
	for k in 5:
		_round(i, Vector3(x + sin(k * 2.4) * 0.2, 0.7 + k * 0.13, z + cos(k * 2.4) * 0.2), Vector3(0.48, 0.42, 0.48), "leaf", "ball")
	_block(i, Vector2(x, z), Vector2(0.65, 0.65))


func _table(i: int, x: float, z: float, wide: float, deep: float, cloth := "") -> void:
	_box(i, Vector3(x, 0.55, z), Vector3(wide, 0.1, deep), "wood")
	if not cloth.is_empty():
		_box(i, Vector3(x, 0.61, z), Vector3(wide + 0.1, 0.03, deep + 0.1), cloth)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(i, Vector3(x + sx * (wide * 0.5 - 0.12), 0.27, z + sz * (deep * 0.5 - 0.12)), Vector3(0.12, 0.54, 0.12), "wood")
	_block(i, Vector2(x, z), Vector2(wide, deep))


func _chair(i: int, x: float, z: float, facing: float) -> void:
	_box(i, Vector3(x, 0.3, z), Vector3(0.45, 0.1, 0.45), "red")
	_box(i, Vector3(x, 0.15, z), Vector3(0.38, 0.3, 0.38), "wood")
	_box(i, Vector3(x - facing * 0.22, 0.68, z), Vector3(0.08, 0.74, 0.45), "wood")


func _shelf(i: int, x: float, z: float, wide: float) -> void:
	_box(i, Vector3(x, 0.9, z), Vector3(wide, 1.8, 0.5), "wood")
	for row in 3:
		var bx := x - wide * 0.5 + 0.14
		var k := row
		while bx < x + wide * 0.5 - 0.12:
			_box(i, Vector3(bx, 0.45 + row * 0.55, z + 0.2), Vector3(0.11, 0.36 + (k % 3) * 0.04, 0.16), ["red", "blue", "leaf", "gold", "linen"][k % 5])
			bx += 0.14
			k += 1
	_block(i, Vector2(x, z), Vector2(wide, 0.55))


func _bed(i: int, x: float, z: float, colour: String) -> void:
	_box(i, Vector3(x, 0.24, z), Vector3(2.0, 0.48, 2.6), "wood")
	_box(i, Vector3(x, 0.54, z + 0.15), Vector3(1.85, 0.16, 2.25), colour)
	_box(i, Vector3(x, 0.66, z - 0.85), Vector3(1.4, 0.16, 0.45), "linen")
	_box(i, Vector3(x, 0.95, z - 1.32), Vector3(2.1, 1.4, 0.14), "gold")
	for sx in [-1.0, 1.0]:
		for sz in [-1.25, 1.25]:
			_round(i, Vector3(x + sx, 1.1, z + sz), Vector3(0.12, 2.2, 0.12), "gold")
	_box(i, Vector3(x, 2.25, z), Vector3(2.25, 0.18, 2.75), colour)
	_block(i, Vector2(x, z), Vector2(2.1, 2.7))


func _stairway(i: int) -> void:
	var x: float = stairs[i][0]
	var foot: float = stairs[i][1]
	var head: float = stairs[i][2]
	var run := foot - head
	for k in 28:
		var z := foot - run * (k + 0.5) / 28.0
		var y := h * (k + 1) / 28.0
		_box(i, Vector3(x, y - 0.16, z), Vector3(stair_half * 2.0, 0.3, run / 28.0 + 0.02), "trim")
		_box(i, Vector3(x, y - 0.0, z), Vector3(stair_half, 0.025, run / 28.0 + 0.02), "red")
		if k % 2 == 0:
			for side in [-1.0, 1.0]:
				_round(i, Vector3(x + side * (stair_half + 0.08), y + 0.32, z), Vector3(0.14, 0.66, 0.14), "trim")
	var pitch := atan(h / run)
	for side in [-1.0, 1.0]:
		_box(i, Vector3(x + side * (stair_half + 0.08), h * 0.5 + 0.7, (foot + head) * 0.5), Vector3(0.18, 0.14, sqrt(run * run + h * h)), "gold", Vector3(pitch, 0, 0))
		for end: Array in [[foot, 0.0], [head, h]]:
			_box(i, Vector3(x + side * (stair_half + 0.1), end[1] + 0.5, end[0]), Vector3(0.34, 1.0, 0.34), "dark")
			_round(i, Vector3(x + side * (stair_half + 0.1), end[1] + 1.12, end[0]), Vector3(0.3, 0.3, 0.3), "gold", "ball")


# --- rooms -----------------------------------------------------------------

func _ground_floor() -> void:
	_carpet(0, Vector2(0, -2.6), Vector2(3.4, 12.6))
	for side in [-1.0, 1.0]:
		for z in [-17.0, -13.0, -9.0, -5.0, -1.0]:
			_column(0, side * 5.2, z)
		for z in [-7.0, -2.5]:
			_armour(0, side * 3.2, z)
		_banner(0, side * 3.6, "blue")
		_plant(0, side * 3.2, 2.4)
		_chandelier(0, side * 2.0, -4.0)
		# Front doors.
		_box(0, Vector3(side * 2.45, 1.3, 3.6), Vector3(0.5, 2.6, 0.5), "trim")
	# West wing: banquet hall.
	_table(0, -13.0, -7.0, 2.2, 9.0, "linen")
	for k in 7:
		var z := -10.6 + k * 1.2
		_chair(0, -14.6, z, 1.0)
		_chair(0, -11.4, z, -1.0)
		_round(0, Vector3(-13, 0.78, z), Vector3(0.18, 0.3, 0.18), "gold", "cone")
	_block(0, Vector2(-13, -7), Vector2(4.0, 9.2))
	_box(0, Vector3(-21.6, 1.0, -8), Vector3(0.6, 2.0, 2.6), "dark")
	_box(0, Vector3(-21.28, 0.6, -8), Vector3(0.1, 1.2, 1.6), "black")
	for k in 4:
		_round(0, Vector3(-21.2, 0.35, -8.5 + k * 0.33), Vector3(0.2, 0.55, 0.2), "flame", "cone")
	_block(0, Vector2(-21.5, -8), Vector2(0.9, 2.6))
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
	for side in [-1.0, 1.0]:
		for z in [-13.0, -9.0, -5.0, -1.0]:
			_column(1, side * 6.2, z)
		for k in 3:
			var x: float = side * (3.6 + k * 3.6)
			_box(1, Vector3(x, 1.7, -18.64), Vector3(1.3, 1.5, 0.08), "gold")
			_box(1, Vector3(x, 1.7, -18.59), Vector3(1.05, 1.25, 0.04), ["blue", "leaf", "red"][k])
			_round(1, Vector3(x, 1.85, -18.54), Vector3(0.42, 0.5, 0.08), "linen", "ball")
		_plant(1, side * 3.0, 0.4)
	# Library to the east, guest beds to the west.
	for k in 4:
		for z in [-15.0, -11.5, -8.0]:
			_shelf(1, 7.6 + k * 2.6, z, 2.0)
	_table(1, 12.0, -4.0, 3.6, 1.4)
	_chandelier(1, 12.0, -5.0)
	for k in 2:
		_bed(1, -15.8, -16.0 + k * 4.0, "blue")
	_table(1, -8.0, -15.0, 1.6, 1.0, "linen")
	_chair(1, -9.2, -15.0, 1.0)
	_chair(1, -6.8, -15.0, -1.0)


func _throne_floor() -> void:
	_carpet(2, Vector2(0, -12.2), Vector2(3.2, 5.8))
	for side in [-1.0, 1.0]:
		for z in [-12.0, -8.0, -4.0]:
			_column(2, side * 6.2, z)
			_banner(2, side * (5.0 + (z + 12.0) * 0.8), "red")
		_armour(2, side * 2.6, -13.6)
		_plant(2, side * 12.6, -16.6)
		_chandelier(2, side * 10.0, -9.0)
	for step in 3:
		_box(2, Vector3(0, 0.05 + step * 0.1, -16.3 - step * 0.25), Vector3(6.4 - step * 0.8, 0.1, 3.0 - step * 0.5), "trim")
	for x in [-0.8, 0.8]:
		_box(2, Vector3(x, 0.62, -17.0), Vector3(1.0, 0.5, 0.8), "red")
		_box(2, Vector3(x, 1.55, -17.45), Vector3(1.15, 1.9, 0.16), "gold")
		_box(2, Vector3(x, 1.45, -17.35), Vector3(0.78, 1.45, 0.05), "red")
		_round(2, Vector3(x, 2.62, -17.45), Vector3(0.36, 0.36, 0.36), "gold", "ball")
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
	_box(4, Vector3(0, 0.3, -11.0), Vector3(1.4, 0.6, 1.4), "dark")
	_round(4, Vector3(0, 0.9, -11.0), Vector3(0.3, 0.6, 0.3), "gold")
	_round(4, Vector3(0, 1.55, -11.0), Vector3(0.85, 0.85, 0.85), "water", "ball")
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
	_box(i, Vector3(x, 0.35, z), Vector3(0.8, 0.7, 0.8), "dark")
	_box(i, Vector3(x, 0.74, z), Vector3(0.95, 0.1, 0.95), "gold")
	_round(i, Vector3(x, 1.25, z), Vector3(0.62, 0.95, 0.5), "marblewhite", "cone")
	_round(i, Vector3(x, 1.6, z), Vector3(0.4, 0.45, 0.3), "marblewhite")
	_round(i, Vector3(x, 2.0, z), Vector3(0.3, 0.34, 0.3), "marblewhite", "ball")
	_block(i, Vector2(x, z), Vector2(0.9, 0.9))


func _dressing() -> void:
	for i in 5:
		var half: float = floors[i][0]
		var back: float = floors[i][1]
		var front: float = floors[i][2]
		var middle := (back + front) * 0.5
		# Contact shadows where walls meet the floor.
		_floor_shade(i, Vector3(0, 0, back + 0.55), half * 2.0, 1.1, PI)
		for side in [-1.0, 1.0]:
			_floor_shade(i, Vector3(side * (half - 0.5), 0, middle), front - back, 1.0, side * PI * 0.5)
			# Wainscot and a gilded rail along the side walls.
			_box(i, Vector3(side * (half - 0.04), 0.3, middle), Vector3(0.1, 0.6, front - back), "dark")
			_box(i, Vector3(side * (half - 0.08), 0.63, middle), Vector3(0.14, 0.07, front - back), "gold")
		_box(i, Vector3(0, 0.63, back + 0.18), Vector3(half * 2.0, 0.07, 0.14), "gold")
		# Velvet drapes and swags framing every back window.
		var bays := int(half * 2.0 / 3.6)
		for k in bays:
			var x := -half + half * 2.0 * (k + 0.5) / bays
			for side in [-1.0, 1.0]:
				for fold in 3:
					_box(i, Vector3(x + side * (0.86 + fold * 0.11), 2.5 - fold * 0.04, back + 0.26 + (fold % 2) * 0.07), Vector3(0.12, 3.6, 0.1), "velvet")
				_box(i, Vector3(x + side * 0.97, 1.6, back + 0.38), Vector3(0.36, 0.08, 0.1), "gold")
			for part in 7:
				var sag := sin(PI * part / 6.0)
				_box(i, Vector3(x - 0.96 + part * 0.32, 4.45 - sag * 0.3, back + 0.36), Vector3(0.34, 0.26, 0.1), "velvet")
				_box(i, Vector3(x - 0.96 + part * 0.32, 4.33 - sag * 0.3, back + 0.4), Vector3(0.34, 0.05, 0.08), "gold")
	# Arcades along the two great halls and the gallery.
	for side in [-1.0, 1.0]:
		for z in [-17.0, -13.0, -9.0, -5.0]:
			_arch(0, side * 5.2, z, z + 4.0)
		for z in [-13.0, -9.0, -5.0]:
			_arch(1, side * 6.2, z, z + 4.0)
		for z in [-12.0, -8.0]:
			_arch(2, side * 6.2, z, z + 4.0)
		# Crest banners hang on the columns, facing the visitor.
		for z in [-13.0, -5.0]:
			_quad(0, Vector3(side * 5.2, 2.8, z + 0.34), Vector2(0.9, 1.8), "tapestry")
		for z in [-12.0, -4.0]:
			_quad(2, Vector3(side * 6.2, 2.6, z + 0.34), Vector2(0.62, 1.25), "tapestry")
		_quad(2, Vector3(side * 3.6, 2.7, -17.55), Vector2(1.6, 3.2), "tapestry")
		_statue(0, side * 8.4, -18.4)
		_statue(2, side * 5.6, -15.8)
		_statue(4, side * 3.6, -12.4)
		# Borders that give the carpets their weave.
		for edge in [1.45, 1.2]:
			_box(0, Vector3(side * edge, 0.028, -2.6), Vector3(0.06, 0.012, 12.4), "gold")
			_box(2, Vector3(side * (edge - 0.1), 0.028, -12.2), Vector3(0.06, 0.012, 5.6), "gold")
	# A velvet canopy above the two thrones.
	_box(2, Vector3(0, 2.75, -17.1), Vector3(4.2, 0.18, 1.9), "velvet")
	for k in 15:
		_box(2, Vector3(-1.96 + k * 0.28, 2.56, -16.16), Vector3(0.24, 0.22 + (k % 2) * 0.1, 0.06), "gold" if k % 2 == 0 else "velvet")
	for side in [-1.0, 1.0]:
		_box(2, Vector3(side * 2.0, 1.45, -17.7), Vector3(0.35, 2.5, 0.25), "velvet")


func _balustrade(i: int) -> void:
	var a := atrium
	_block(i, a.get_center(), a.size)
	for span: Array in [[Vector2(a.get_center().x, a.position.y), a.size.x, true], [Vector2(a.get_center().x, a.end.y), a.size.x, true], [Vector2(a.position.x, a.get_center().y), a.size.y, false], [Vector2(a.end.x, a.get_center().y), a.size.y, false]]:
		var mid: Vector2 = span[0]
		var long: float = span[1]
		var along := Vector3(1, 0, 0) if span[2] else Vector3(0, 0, 1)
		var thin := Vector3(0, 0, 1) if span[2] else Vector3(1, 0, 0)
		var centre := Vector3(mid.x, 0, mid.y)
		# Deep gilded edge, clearly visible from the floor below.
		_box(i, centre + Vector3(0, -0.34, 0), along * (long + 0.3) + thin * 0.3 + Vector3(0, 0.5, 0), "trim")
		_box(i, centre + Vector3(0, -0.58, 0), along * (long + 0.36) + thin * 0.36 + Vector3(0, 0.08, 0), "gold")
		_box(i, centre + Vector3(0, 0.66, 0), along * (long + 0.2) + thin * 0.2 + Vector3(0, 0.12, 0), "gold")
		var posts := int(long / 0.55)
		for k in posts + 1:
			_round(i, centre + along * (long * k / posts - long * 0.5) + Vector3(0, 0.33, 0), Vector3(0.13, 0.6, 0.13), "marblewhite")


# Closes the strip above each storey that the narrower one above does not cover.
func _ceiling(i: int) -> void:
	var plan: Array = floors[i]
	var above: Array = floors[i + 1] if i < 4 else [0.0, plan[2], plan[2]]
	var side_width: float = plan[0] - above[0]
	if side_width > 0.1:
		for side in [-1.0, 1.0]:
			_box(i, Vector3(side * (above[0] + side_width * 0.5), h - 0.12, (plan[1] + plan[2]) * 0.5), Vector3(side_width, 0.16, plan[2] - plan[1]), "dark")
	if i == 4:
		for x in [-7.5, 7.5]:
			_box(i, Vector3(x, h - 0.12, (plan[1] + plan[2]) * 0.5), Vector3(5.0, 0.16, plan[2] - plan[1]), "dark")
		for z: Array in [[plan[1], atrium.position.y], [atrium.end.y, plan[2]]]:
			_box(i, Vector3(0, h - 0.12, (z[0] + z[1]) * 0.5), Vector3(10.0, 0.16, z[1] - z[0]), "dark")
		# Stained-glass skylight over the well.
		for gx in 4:
			_quad(i, Vector3(-3.75 + gx * 2.5, h - 0.1, -6.0), Vector2(2.5, 6.0), "glass", Vector3(PI * 0.5, 0, 0))


func _great_chandelier() -> void:
	var centre := Vector3(0, 0, atrium.get_center().y)
	_box(4, centre + Vector3(0, 1.5, 0), Vector3(0.08, 7.0, 0.08), "gold")
	for ring: Array in [[2.3, -2.6, 20], [1.5, -1.6, 14], [0.8, -0.7, 8]]:
		for k in ring[2]:
			var turn: float = TAU * k / ring[2]
			var at := centre + Vector3(cos(turn) * ring[0], ring[1], sin(turn) * ring[0])
			_box(4, at, Vector3(TAU * ring[0] / ring[2] * 1.05, 0.09, 0.09), "gold", Vector3(0, -turn - PI * 0.5, 0))
			_round(4, at + Vector3.UP * 0.2, Vector3(0.08, 0.22, 0.08), "flame", "ball")
			_quad(4, at + Vector3.UP * 0.2, Vector2(0.7, 0.7), "glow")
			_round(4, at + Vector3.DOWN * 0.25, Vector3(0.07, 0.3, 0.07), "linen", "cone")


# Faces inward only: seen from inside the room, invisible to a camera behind it.
func _front_wall(i: int, material: String, door: float) -> void:
	var half: float = floors[i][0]
	var z: float = floors[i][2] + 0.24
	var inward := Vector3(0, PI, 0)
	if door <= 0.0:
		_quad(i, Vector3(0, h * 0.5, z), Vector2(half * 2.0, h), material, inward)
		return
	for side in [-1.0, 1.0]:
		_quad(i, Vector3(side * (half + door) * 0.5, h * 0.5, z), Vector2(half - door, h), material, inward)
	var head := minf(2.6, h - 0.4)
	_quad(i, Vector3(0, (h + head) * 0.5, z), Vector2(door * 2.0, h - head), material, inward)
	_quad(i, Vector3(0, head * 0.5, z), Vector2(door * 2.0, head), "wood", inward)
