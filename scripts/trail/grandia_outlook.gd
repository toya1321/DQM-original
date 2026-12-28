extends "res://scripts/trail/town_proxy.gd"
## A low-detail view from inside the keep. Coordinates match the streets below.

const PlantGeometry := preload("res://scripts/trail/plant_geometry.gd")
const GrandiaFountain := preload("res://scripts/trail/grandia_fountain.gd")
const MEADOW := preload("res://assets/terrain/meadow_albedo.webp")
const KEEP_AT := Vector2(134.0, -203.0)
const OUTDOOR_LAYER := 2
var _window_material: StandardMaterial3D
var _fountain: GrandiaFountain


func build() -> void:
	var outlook := Node3D.new()
	outlook.name = "SouthernHorizon"
	add_child(outlook)
	_land(outlook)
	var city_art: Node3D = CapitalScenery.new()
	var roof: Material = city_art.roof_material()
	city_art.free()
	build_city_roofs(_locate, roof)
	_ramparts()
	_groves()
	_lights()
	_fountain = GrandiaFountain.new()
	_fountain.position = _locate(City.FOUNTAIN)
	add_child(_fountain)
	_fountain.build()
	var collector := StaticBatches.new()
	collector.capture(self, false)
	collector.finish(self, 275.0)
	for model in find_children("*", "GeometryInstance3D", true, false):
		model.layers = OUTDOOR_LAYER
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_daylight(day: float) -> void:
	if _window_material:
		_window_material.emission_energy_multiplier = lerpf(1.32, 0.02, day)
	if _fountain:
		_fountain.set_daylight(day)


func _locate(point: Vector2) -> Vector3:
	var base := _terrain_height(point)
	return Vector3(point.x - KEEP_AT.x, base - 7.31, point.y - KEEP_AT.y)


func _terrain_height(point: Vector2) -> float:
	var hills := 2.85 + sin(point.x * 0.079 + point.y * 0.16) * 1.12 + cos(point.y * 0.12) * 1.28
	var far := smoothstep(-99, -25, point.y) * smoothstep(12.0, 63.0, absf(point.x - 131.0))
	hills += far * (9.0 + 8.5 * sin(point.x * 0.19) * cos(point.y * 0.095))
	return City.approach_height(point, hills)


func _land(outlook: Node3D) -> void:
	var land := SurfaceTool.new()
	land.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 52:
		for column in 65:
			var at := Vector2(10 + column * 3.65, -211 + row * 3.54)
			var points := [at, at + Vector2(3.65, 0), at + Vector2(3.65, 3.54), at + Vector2(0, 3.54)]
			for index in [0, 1, 2, 0, 2, 3]:
				var point: Vector2 = points[index]
				var vertex := _locate(point)
				var tone := 0.5 + 0.23 * sin(point.x * 0.17 + point.y * 0.10) + 0.17 * cos(point.x * 0.22 - point.y * 0.27)
				var moss := Color("#72855b").lerp(Color("#b0a57b"), tone)
				if City.WALL.has_point(point):
					moss = moss.lerp(Color("#999376"), 0.32)
				land.set_color(moss.lerp(Color("#ece8db"), 0.69))
				var rise_x := _terrain_height(point + Vector2.RIGHT) - _terrain_height(point - Vector2.RIGHT)
				var rise_z := _terrain_height(point + Vector2.DOWN) - _terrain_height(point - Vector2.DOWN)
				land.set_normal(Vector3(-rise_x, 2.0, -rise_z).normalized())
				land.add_vertex(vertex)
	var turf := MeshInstance3D.new()
	turf.name = "LowlandContours"
	turf.mesh = land.commit()
	var matte := StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo = true
	matte.albedo_texture = MEADOW
	matte.uv1_triplanar = true
	matte.uv1_world_triplanar = true
	matte.uv1_scale = Vector3.ONE * 0.14
	matte.roughness = 0.98
	turf.material_override = matte
	outlook.add_child(turf)
	var routes := SurfaceTool.new()
	routes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for route: Array in City.STREETS:
		for i in range(1, route.size()):
			var start: Vector2 = route[i - 1]
			var finish: Vector2 = route[i]
			var steps := maxi(1, ceili(start.distance_to(finish) / 1.8))
			var shoulder := (finish - start).normalized().orthogonal() * 0.88
			for step in steps:
				var a := start.lerp(finish, float(step) / steps)
				var b := start.lerp(finish, float(step + 1) / steps)
				for p: Vector2 in [a + shoulder, a - shoulder, b - shoulder, a + shoulder, b - shoulder, b + shoulder]:
					routes.set_normal(Vector3.UP)
					routes.add_vertex(_locate(p) + Vector3.UP * 0.28)
	var streets := MeshInstance3D.new()
	streets.mesh = routes.commit()
	var limestone := StandardMaterial3D.new()
	limestone.albedo_color = Color("#b3a17e")
	limestone.cull_mode = BaseMaterial3D.CULL_DISABLED
	streets.material_override = limestone
	outlook.add_child(streets)


func _ramparts() -> void:
	for side: float in [-1.0, 1.0]:
		var x := 134.0 + side * 36.5
		for step in 11:
			var z := -203.0 + step * 9.45
			var centre := _locate(Vector2(x, z))
			_box(centre + Vector3.UP * 1.42, Vector3(1.52, 2.85, 9.47), Color("#c5b798"), "stone")
		for z: float in [-175.0, -147.0, -119.0, -96.0]:
			var at := _locate(Vector2(x, z))
			_box(at + Vector3.UP * 2.42, Vector3(3.95, 4.9, 4.41), Color("#ded0ae"), "stone")
	for i in 12:
		var at := _locate(Vector2(100.0 + i * 6.1, -92.5))
		_box(at + Vector3.UP * 1.31, Vector3(6.15, 2.70, 1.5), Color("#c5b798"), "stone")


func _groves() -> void:
	var foliage := PlantGeometry.new()
	var meshes: Array[Mesh] = [foliage.tree("oak", 0), foliage.tree("oak", 1), foliage.tree("pine", 0)]
	for i in 62:
		var side := -1.0 if i % 2 == 0 else 1.0
		var point := Vector2(134.0 + side * (7.0 + 30.0 * (i % 9) / 9.0), -168.2 + (i % 7) * 5.6)
		if i < City.AVENUE_TREES.size():
			point = City.AVENUE_TREES[i]
		elif i >= 18:
			var band := (i - 18) % 6
			point = Vector2(133.5 + side * (42.0 + band * 4.81 + 2.9 * sin(i * 2.17)), -137.0 + (i % 21) * 4.96)
		var tree := MeshInstance3D.new()
		tree.mesh = meshes[i % 3]
		tree.position = _locate(point)
		tree.rotation.y = 1.25 * i
		var height := 0.96 + 0.37 * absf(sin(i * 1.75))
		tree.scale = Vector3(0.84, height, 0.84)
		add_child(tree)


func _lights() -> void:
	_window_material = StandardMaterial3D.new()
	_window_material.albedo_color = Color("#5f5545")
	_window_material.emission_enabled = true
	_window_material.emission = Color("#f5b462")
	var window := BoxMesh.new()
	window.size = Vector3(0.39, 0.54, 0.08)
	for id: String in City.LOTS:
		var lot: Dictionary = City.LOTS[id]
		if id == "royal_keep":
			continue
		var centre := _locate(lot["at"])
		var yaw := City.door_yaw(id)
		for side: float in [-1.0, 1.0]:
			var shift := Vector3(lot["size"].x * 0.27 * side, lot["h"] * 0.56, -lot["size"].y * 0.5 - 0.055)
			_add(window, centre + shift.rotated(Vector3.UP, yaw), _window_material)
			get_child(get_child_count() - 1).rotation.y = yaw
