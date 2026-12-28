extends Node3D

const RoyalProps := preload("res://scripts/trail/royal_props.gd")

const CapitalScenery := preload("res://scripts/trail/capital_scenery.gd")
const TownScenery := preload("res://scripts/trail/town_scenery.gd")
const ItemCatalog := preload("res://scripts/item_catalog.gd")
const Layout := preload("res://scripts/trail/field_layout.gd")
const PlantGeometry := preload("res://scripts/trail/plant_geometry.gd")
const PINE := preload("res://assets/3d/pine.glb")
const OAK := preload("res://assets/3d/oak.glb")
const ROCK := preload("res://assets/3d/rock.glb")
const SOIL := preload("res://scripts/trail/field_soil.gdshader")
const PROP_SHADER := preload("res://scripts/trail/field_prop.gdshader")
const MATERIAL_TEXTURES := {
	"meadow": [preload("res://assets/terrain/meadow_albedo.webp"), preload("res://assets/terrain/meadow_detail.webp")],
	"trail": [preload("res://assets/terrain/trail_albedo.webp"), preload("res://assets/terrain/trail_detail.webp")],
	"forest": [preload("res://assets/terrain/forest_albedo.webp"), preload("res://assets/terrain/forest_detail.webp")],
	"cliff": [preload("res://assets/terrain/cliff_albedo.webp"), preload("res://assets/terrain/cliff_detail.webp")],
	"gravel": [preload("res://assets/terrain/gravel_albedo.webp"), preload("res://assets/terrain/gravel_detail.webp")],
	"timber": [preload("res://assets/terrain/timber_albedo.webp"), preload("res://assets/terrain/timber_detail.webp")],
}
const WATER := preload("res://scripts/trail/river.gdshader")
const WATERFALL := preload("res://scripts/trail/waterfall.gdshader")
const MIST := preload("res://scripts/trail/water_mist.gdshader")
const SLATE := Color("#6f7e83")
const STONE := Color("#a39979")
const TIMBER := Color("#926344")
const GOLD := Color("#e5b466")
const LOOT_ICON_HEIGHT := 0.52

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var loot_visuals: Dictionary = {}
var _materials: Dictionary = {}
var _prop_materials: Dictionary = {}
var _mesh_buckets: Dictionary = {}
var _plant_buckets: Dictionary = {}
var _plant_geometry := PlantGeometry.new()
var _pickup_icons: Array[Sprite3D] = []
var _clock := 0.0
var _grandia: CapitalScenery
var grandia_proxy: CapitalScenery
var _river_surface: ShaderMaterial
var _coast_surface: ShaderMaterial
var _spring_surface: ShaderMaterial
var _village_brook: ShaderMaterial
var _cascade_surface: ShaderMaterial
var _mist_surfaces: Array[ShaderMaterial] = []
var _mill_sails: Node3D
var _bank_meshes: Dictionary[int, ArrayMesh] = {}


func build(parent: Node3D) -> void:
	terrain = parent
	rng.seed = 93154
	_make_ground()
	_make_river()
	for x in Layout.BRIDGES:
		_make_bridge(x)
	for ladder: Dictionary in Layout.LADDER_SITES:
		_make_ladder(ladder)
	_landmarks()
	_outer_landmarks()
	_meadow_cove()
	_build_serica()
	_abbey_and_east_road()
	_build_grandia()
	_make_loot()
	_plant_districts()
	_plant_outer_districts()
	_plant_understory()
	_fill_open_grass()
	_flush_props()
	_flush_plants()


func _process(delta: float) -> void:
	_clock += delta
	if is_instance_valid(_mill_sails):
		_mill_sails.rotation.z = fposmod(_mill_sails.rotation.z + delta * 0.42, TAU)
	for icon in _pickup_icons:
		var holder := icon.get_parent() as Node3D
		if holder.visible:
			icon.position.y = LOOT_ICON_HEIGHT + sin(_clock * 2.9 + holder.position.x * 0.35) * 0.065


func set_collected(ids: Array[String]) -> void:
	for id in loot_visuals:
		var holder: Node3D = loot_visuals[id]
		var taken: bool = id in ids
		if Layout.LOOT[id].get("chest", false):
			var lid := holder.get_node("Lid") as Node3D
			lid.rotation.x = -1.2 if taken else 0.0
		else:
			holder.visible = not taken


func _make_ground() -> void:
	var material := ShaderMaterial.new()
	material.shader = SOIL
	for name in ["meadow", "trail", "forest", "cliff", "gravel"]:
		material.set_shader_parameter(name + "_albedo", MATERIAL_TEXTURES[name][0])
		material.set_shader_parameter(name + "_detail", MATERIAL_TEXTURES[name][1])
	material.set_shader_parameter("village_stone", preload("res://assets/town/stone.webp"))
	material.set_shader_parameter("city_paving", preload("res://assets/town/city_paving.webp"))
	material.set_shader_parameter("capital_grain", MATERIAL_TEXTURES["gravel"][0])
	var extent := Rect2i(Layout.BOUNDS.grow(26))
	for z in range(extent.position.y, extent.end.y, 16):
		for x in range(extent.position.x, extent.end.x, 16):
			var origin := Vector2(x, z)
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var lowest := INF
			var highest := -INF
			for row in 17:
				for col in 17:
					var p := origin + Vector2(col, row)
					var height: float = terrain.terrain_vertex(Vector2i(p))
					lowest = minf(lowest, height)
					highest = maxf(highest, height)
					var normal := Vector3(
						terrain.natural_height(p - Vector2.RIGHT * 0.21) - terrain.natural_height(p + Vector2.RIGHT * 0.21),
						0.42,
						terrain.natural_height(p - Vector2.DOWN * 0.21) - terrain.natural_height(p + Vector2.DOWN * 0.21)
					).normalized()
					tool.set_normal(normal)
					tool.set_color(_ground_weights(p))
					var shore := Layout.coast_weight(p) * smoothstep(-7.2, -2.0, p.x - Layout.coast_edge(p.y))
					var quarry := smoothstep(75.0, 92.0, p.x) * (1.0 - smoothstep(13.0, 29.0, absf(p.y + 36.0)))
					tool.set_uv(Vector2(shore, quarry))
					var tile_mix := 0.0
					if Layout.VILLAGE_BOUNDS.grow(2.4).has_point(p):
						tile_mix = Layout.Town.paving(Layout.Town.from_field(p))
					tool.set_uv2(Vector2(tile_mix, Layout.City.pavement(p)))
					tool.add_vertex(Vector3(p.x, height, p.y))
			for row in 16:
				for col in 16:
					var corner := row * 17 + col
					for index in [corner, corner + 1, corner + 18, corner, corner + 18, corner + 17]:
						tool.add_index(index)
			var tile := MeshInstance3D.new()
			tile.mesh = tool.commit()
			tile.material_override = material
			# Only tall ground sections need to cast shadows across the valley.
			if highest - lowest < 4.1:
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tile)


func _ground_weights(p: Vector2) -> Color:
	var spread := sin(p.x * 0.39 + p.y * 0.24) + sin(p.y * 0.31 - p.x * 0.17)
	var woodland := (1.0 - smoothstep(-35.0, -20.0, p.x)) * smoothstep(-83.0, -55.0, p.y)
	woodland = maxf(woodland, (1.0 - smoothstep(-77, -62, p.x)) * (1.0 - smoothstep(17, 31, p.y)) * 0.90)
	var river_gap := absf(p.y - Layout.river_axis(p.x))
	var wet := (1.0 - smoothstep(Layout.river_width(p.x) - 0.38, Layout.river_bank_top(p.x) + 1.1, river_gap))
	wet *= 1.0 - smoothstep(Layout.FALL_X, Layout.FALL_X + 4.0, p.x)
	var pond := (p - Vector2(11.5, -8.0)) / Vector2(6.2, 7.8)
	wet = maxf(wet, 1.0 - smoothstep(1.03, 1.39, pond.length()))
	if p.y < -122:
		wet = maxf(wet, 1.0 - smoothstep(1.02, 1.39, Layout.lake_radius(p)))
	var path := 1.0 - smoothstep(0.95, 2.18, Layout.path_distance(p) + spread * 0.13)
	var shelf := 0.0
	for definition: Array in Layout.SHELVES:
		shelf = maxf(shelf, _cliff_color(p, definition[0]))
	if p.x > Layout.FALL_X - 2.0:
		var side := p.x - Layout.headwall_front(p.y)
		shelf = maxf(shelf, smoothstep(-1.0, 0.8, side) * (1.0 - smoothstep(2.9, 5.7, side)) * Layout.headwall_weight(p))
	var quarry_floor := smoothstep(73, 94, p.x) * (1.0 - smoothstep(14, 29, absf(p.y + 36.0)))
	wet = maxf(wet, quarry_floor * 0.64)
	if Layout.VILLAGE_BOUNDS.has_point(p):
		var local := Layout.Town.from_field(p)
		var brook_bank := 1.0 - smoothstep(0.37, 2.08, Layout.Town.brook_bank(local))
		brook_bank *= smoothstep(-11.0, -7.7, local.y) * (1.0 - smoothstep(12.1, 15.0, local.y))
		wet = maxf(wet, brook_bank)
		path = 0.0
	return Color(path, wet, shelf, woodland)


func _cliff_color(p: Vector2, footprint: Rect2) -> float:
	return 1.0 - smoothstep(0.0, 3.15, absf(Layout.rim_distance(p, footprint) + 0.48))


func _make_river() -> void:
	var water := ShaderMaterial.new()
	water.shader = WATER
	var impact := Vector2(_fall_face(Layout.river_axis(Layout.FALL_X), Layout.RIVER_LEVEL), Layout.river_axis(Layout.FALL_X)) * Layout.PLANAR_SCALE
	water.set_shader_parameter("falls_center", impact)
	_river_surface = water
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(int(Layout.BOUNDS.position.x) - 10, ceili(Layout.FALL_X + Layout.HEADWALL_RISE)):
		for v: Vector2 in [Vector2(x, -1), Vector2(x + 1, -1), Vector2(x + 1, 1), Vector2(x, -1), Vector2(x + 1, 1), Vector2(x, 1)]:
			tool.set_uv(Vector2(v.x * 0.13, v.y * 0.5 + 0.5))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(v.x, Layout.RIVER_LEVEL, Layout.river_axis(v.x) + (Layout.river_bank_top(v.x) + 0.22) * v.y))
	var stream := MeshInstance3D.new()
	stream.name = "RiverWater"
	stream.mesh = tool.commit()
	stream.material_override = water
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)

	_make_falls()
	for x in range(int(Layout.BOUNDS.position.x) + 4, ceili(Layout.FALL_X), 3):
		if Layout.bridge_distance(x) < 4.0:
			continue
		for bank in [-1.0, 1.0]:
			var near_x := x + rng.randf()
			var at := Vector2(near_x, Layout.river_axis(near_x) + bank * (Layout.river_bank_top(near_x) + rng.randf_range(0.0, 0.88)))
			if Layout.path_distance(at) < 1.7 or terrain._protected_site(at):
				continue
			var size := Vector3(rng.randf_range(1.2, 2.9), rng.randf_range(0.81, 1.63), rng.randf_range(1.27, 2.38))
			_bank_rock(at, size, rng.randf_range(-PI, PI), x % 4, true)


func _fall_face(z: float, height: float) -> float:
	var front := Layout.headwall_front(z)
	var lower := front - 2.65
	var upper := front + Layout.HEADWALL_RISE + 0.58
	# Sample the rendered ground, so the curtain follows the rock rather than crossing an exposed side.
	for step in 12:
		var mid := (lower + upper) * 0.5
		if terrain.ground_surface(Vector2(mid, z)) < height:
			lower = mid
		else:
			upper = mid
	return lower - 0.17


func _make_falls() -> void:
	var center := Layout.river_axis(Layout.FALL_X)
	var foot := Vector3(_fall_face(center, Layout.RIVER_LEVEL), Layout.RIVER_LEVEL, center)
	var crest_y := Layout.FALL_TOP - 0.07
	var cascade := SurfaceTool.new()
	cascade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 25:
		for col in 9:
			var descent := row / 24.0
			var across := col / 8.0
			var width := lerpf(1.26, 2.59, descent) + sin(descent * 11.2) * 0.15
			var z := center + (across * 2.0 - 1.0) * width
			var height := lerpf(crest_y, Layout.RIVER_LEVEL + 0.012, descent)
			var face := _fall_face(z, height)
			cascade.set_uv(Vector2(across, descent))
			cascade.set_normal(Vector3.LEFT)
			cascade.add_vertex(Vector3(face, height, z))
	for row in 24:
		for col in 8:
			var top := row * 9 + col
			for index in [top, top + 10, top + 9, top, top + 1, top + 10]:
				cascade.add_index(index)
	var water := ShaderMaterial.new()
	water.shader = WATERFALL
	_cascade_surface = water
	water.render_priority = 1
	var curtain := _shape(Vector3.ZERO, cascade.commit(), SLATE, self)
	curtain.name = "WaterfallCurtain"
	curtain.material_override = water
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_make_spring(crest_y)
	for side in [-1.0, 1.0]:
		for index in 6:
			var z: float = center + side * (3.3 + index * 1.29)
			var x := Layout.headwall_front(z) + (index % 3) * 0.78 - 0.58
			var at := Vector2(x, z)
			_bank_rock(at, Vector3(2.45 + float(index % 3) * 0.46, 1.8 + float(index % 4) * 0.63, 1.72 + float(index % 3) * 0.44), side * 0.26 + index * 0.39, index % 4, true)
		for index in 3:
			var at := Layout.spring_center() + Vector2(-2.4 + index * 1.36, side * 2.34)
			_bank_rock(at, Vector3(1.91, 1.15 + index * 0.16, 1.08), index * 0.42, index, false)
	for index in 18:
		var at := foot + Vector3(-rng.randf_range(0, 3.4), rng.randf_range(-0.01, 0.16), rng.randf_range(-3.1, 3.1))
		var width := rng.randf_range(0.49, 1.55)
		var height := rng.randf_range(0.19, 0.69)
		if index % 3 != 0:
			continue
		var vapor := ShaderMaterial.new()
		vapor.shader = MIST
		vapor.render_priority = 2
		vapor.set_shader_parameter("seed", float(index) * 0.71)
		_mist_surfaces.append(vapor)
		var cloud := QuadMesh.new()
		cloud.size = Vector2(width * 1.83 + 0.62, height * 2.8 + 0.92)
		var mist := MeshInstance3D.new()
		mist.position = at + Vector3.UP * (0.54 + height * 0.55)
		mist.mesh = cloud
		mist.material_override = vapor
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mist)


func _make_spring(height: float) -> void:
	var pool := SurfaceTool.new()
	pool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := Layout.spring_center()
	for index in 48:
		for step in [Vector2.ZERO, Vector2.from_angle(TAU * index / 48.0), Vector2.from_angle(TAU * (index + 1) / 48.0)]:
			var p: Vector2 = at + step * Layout.SPRING_RADII
			pool.set_normal(Vector3.UP)
			pool.add_vertex(Vector3(p.x, height, p.y))
	_spring_surface = ShaderMaterial.new()
	_spring_surface.shader = WATER
	_spring_surface.set_shader_parameter("pond", true)
	var water := MeshInstance3D.new()
	water.name = "WaterfallSpring"
	water.mesh = pool.commit()
	water.material_override = _spring_surface
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func set_water_light(day: float, warm: float, sun_direction: Vector3) -> void:
	if is_instance_valid(_grandia):
		_grandia.set_daylight(day)
	if is_instance_valid(grandia_proxy):
		grandia_proxy.set_daylight(day)
	if not _river_surface:
		return
	for surface: ShaderMaterial in [_river_surface, _spring_surface, _coast_surface, _village_brook]:
		if surface:
			surface.set_shader_parameter("daylight", day)
			surface.set_shader_parameter("sky_warmth", warm)
			surface.set_shader_parameter("sky_sun", sun_direction)
	_cascade_surface.set_shader_parameter("daylight", day)
	for mist in _mist_surfaces:
		mist.set_shader_parameter("daylight", day)


func _make_bridge(x: float) -> void:
	var stone := x < 0.0
	var finish := "gravel" if stone else "timber"
	var center := Layout.river_axis(x)
	var shade := SLATE.lightened(0.14) if stone else TIMBER
	# Walk height and deck vertices share the exact same sampled profile.
	var light := 0.0
	for row in Layout.BRIDGE_COURSES:
		var front := Layout.bridge_course_z(x, row)
		var back := Layout.bridge_course_z(x, row + 1)
		var top_front: float = terrain.bridge_floor(x, front)
		var top_back: float = terrain.bridge_floor(x, back)
		if row < Layout.BRIDGE_COURSES - 1:
			light = rng.randf_range(-0.10, 0.10)
		if stone:
			_bridge_course(x - 0.77, front, back, top_front, top_back, 0.77, 0.28, shade.lightened(light), finish)
			_bridge_course(x + 0.77, front, back, top_front, top_back, 0.77, 0.28, shade.darkened(light * 0.7), finish)
		else:
			_bridge_course(x, front, back, top_front, top_back, Layout.BRIDGE_HALF_DECK, 0.18, shade.lightened(light), finish)

	var rail_height := 0.69 if stone else 0.62
	for side in [-1.0, 1.0]:
		var rail_x: float = x + Layout.BRIDGE_RAIL_X * side
		for row in range(0, Layout.BRIDGE_COURSES, 6):
			var from := Layout.bridge_course_z(x, row)
			var to := Layout.bridge_course_z(x, mini(row + 6, Layout.BRIDGE_COURSES))
			var y0: float = terrain.bridge_floor(x, from)
			var y1: float = terrain.bridge_floor(x, to)
			if stone:
				_bridge_course(rail_x, from, to, y0 + 0.48, y1 + 0.48, 0.17, 0.45, shade.darkened(0.10), finish)
				_bridge_course(rail_x, from, to, y0 + rail_height, y1 + rail_height, 0.21, 0.18, shade.lightened(0.13), finish)
			else:
				for band in [0.29, rail_height]:
					_beam(Vector3(rail_x, y0 + band, from), Vector3(rail_x, y1 + band, to), 0.085, shade.darkened(0.14), finish)
				_beam(Vector3(x + side * 1.22, y0 - 0.27, from), Vector3(x + side * 1.22, y1 - 0.27, to), 0.19, shade.darkened(0.29), finish)
			terrain.add_solid_box(Vector3(rail_x, y0, (from + to) * 0.5), Vector3(0.34, rail_height, to - from))
		for row in range(0, Layout.BRIDGE_COURSES + 1, 6):
			var z := Layout.bridge_course_z(x, row)
			var y: float = terrain.bridge_floor(x, z)
			_box(Vector3(rail_x, y + 0.33, z), Vector3(0.28, 0.79, 0.28), shade.darkened(0.15), self, finish)
			_box(Vector3(rail_x, y + 0.73, z), Vector3(0.34, 0.12, 0.34), shade.lightened(0.14), self, finish)
			terrain.add_solid_box(Vector3(rail_x, y, z), Vector3(0.32, rail_height, 0.32))
			if not stone:
				_box(Vector3(rail_x, y + 0.31, z), Vector3(0.291, 0.08, 0.291), Color("#4e4c43"), self, "gravel")

	for offset in [-5.8, 5.8]:
		var z: float = center + offset
		var height: float = terrain.bridge_floor(x, z)
		_box(Vector3(x, height - 0.67, z), Vector3(3.45, 1.02, 0.92), SLATE.darkened(0.13), self, "gravel")
	if stone:
		_stone_bridge_arch(x, center, shade)
	else:
		_timber_bridge_piers(x, center, shade)


func _bridge_course(x: float, front: float, back: float, y0: float, y1: float, half: float, thickness: float, shade: Color, finish: String) -> void:
	var corners := [
		Vector3(x - half, y0, front), Vector3(x + half, y0, front), Vector3(x + half, y1, back), Vector3(x - half, y1, back),
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(Vector3(0.0, back - front, y0 - y1).normalized())
		tool.add_vertex(corners[index])
	for edge in 4:
		var a: Vector3 = corners[edge]
		var b: Vector3 = corners[(edge + 1) % 4]
		var normal := Vector3.UP.cross(b - a).normalized()
		for v: Vector3 in [a, a - Vector3.UP * thickness, b - Vector3.UP * thickness, a, b - Vector3.UP * thickness, b]:
			tool.set_normal(normal)
			tool.add_vertex(v)
	for index in [2, 1, 0, 3, 2, 0]:
		tool.set_normal(Vector3.DOWN)
		tool.add_vertex(corners[index] - Vector3.UP * thickness)
	_shape(Vector3.ZERO, tool.commit(), shade, self, finish)


func _stone_bridge_arch(x: float, center: float, dye: Color) -> void:
	for offset in [-4.7, 4.7]:
		var z: float = center + offset
		var top: float = terrain.bridge_floor(x, z) - 0.20
		_box(Vector3(x, top - 0.98, z), Vector3(3.12, 1.96, 1.55), dye.darkened(0.14), self, "gravel")
	for index in 20:
		var angle := PI * (index + 0.5) / 20.0
		var z := center + cos(angle) * 4.12
		var upper: float = terrain.bridge_floor(x, z) - 0.23
		var arch := Layout.RIVER_LEVEL - 0.20 + sin(angle) * 1.45
		var thickness := maxf(0.15, upper - arch)
		_box(Vector3(x, (upper + arch) * 0.5, z), Vector3(3.12, thickness, 0.68), dye.darkened(0.03 + (index % 3) * 0.035), self, "gravel")


func _timber_bridge_piers(x: float, center: float, dye: Color) -> void:
	for offset in [-3.5, 0.0, 3.5]:
		var z: float = center + offset
		var deck: float = terrain.bridge_floor(x, z)
		var bed := Layout.RIVER_LEVEL - 1.29
		for side in [-1.0, 1.0]:
			var post_x: float = x + side * 1.06
			_box(Vector3(post_x, (bed + deck) * 0.5, z), Vector3(0.34, deck - bed, 0.34), dye.darkened(0.29), self, "timber")
		_box(Vector3(x, deck - 0.29, z), Vector3(2.77, 0.24, 0.27), dye.darkened(0.24), self, "timber")
		_beam(Vector3(x - 1.04, bed + 0.45, z), Vector3(x + 1.04, deck - 0.33, z), 0.16, dye.darkened(0.32), "timber")
		_beam(Vector3(x + 1.04, bed + 0.45, z), Vector3(x - 1.04, deck - 0.33, z), 0.16, dye.darkened(0.32), "timber")


func _make_ladder(site: Dictionary) -> void:
	var foot: Vector3 = terrain.locate(site["foot"])
	var top: Vector3 = terrain.locate(site["top"])
	var direction := (Vector3(top.x, foot.y, top.z) - foot).normalized()
	var bottom := foot + direction * 0.35
	var lip := Layout.ladder_lip(foot, top)
	var across := direction.cross(Vector3.UP)
	var rung_edge := across * (0.57 / Layout.PLANAR_SCALE)
	var handrail := across * (1.02 / Layout.PLANAR_SCALE)
	var yaw := atan2(direction.x, direction.z)
	for side in [-1, 1]:
		var low: Vector3 = bottom + rung_edge * side
		var high: Vector3 = lip + rung_edge * side
		_beam(low, high, 0.10, TIMBER.darkened(0.15))
		var start: Vector3 = lip + handrail * side
		var end: Vector3 = top + handrail * side
		_box(start + Vector3.UP * 0.40, Vector3(0.13, 0.85, 0.13), TIMBER)
		_box(end + Vector3.UP * 0.38, Vector3(0.13, 0.80, 0.13), TIMBER)
		_beam(start + Vector3.UP * 0.65, end + Vector3.UP * 0.65, 0.085, TIMBER)
		_beam(start - Vector3.UP * 0.15, end - Vector3.UP * 0.15, 0.14, TIMBER.darkened(0.15))
		terrain.add_solid_box(start.lerp(end, 0.5), Vector3(0.14, 0.65, start.distance_to(end)), yaw)
	var steps := ceili((lip.y - bottom.y) * Layout.WORLD_SCALE.y / 0.35)
	for step in range(1, steps + 1):
		var rung := bottom.lerp(lip, float(step) / steps) - direction * 0.03
		_beam(rung - rung_edge, rung + rung_edge, 0.065, GOLD.darkened(0.05))
	var plank_count := ceili(lip.distance_to(top) * Layout.PLANAR_SCALE / 0.32) + 1
	for plank in plank_count:
		var p := lip.lerp(top, float(plank) / (plank_count - 1)) - Vector3.UP * (0.085 / Layout.WORLD_SCALE.y)
		var dimensions := Vector3(2.22, 0.17, 0.33) / Layout.WORLD_SCALE
		var deck := _box(p, dimensions, TIMBER.lightened(0.07 + 0.023 * (plank % 3)), self, "timber")
		deck.rotation.y = yaw
	_ellipsoid(foot + Vector3.UP * 0.04, Vector3(1.05, 0.11, 0.71), STONE)
	_ellipsoid(top + Vector3.UP * 0.025, Vector3(0.95, 0.10, 0.65), STONE)


func _build_serica() -> void:
	var village := TownScenery.new()
	village.name = "SericaVillage"
	add_child(village)
	village.position = Vector3(Layout.Town.FIELD_ORIGIN.x, Layout.Town.FIELD_FLOOR, Layout.Town.FIELD_ORIGIN.y)
	village.rotation.y = PI
	village.build_village(terrain.floor_height)
	_village_brook = village.brook_surface
	for footprint: Rect2 in village.footprints:
		terrain.add_footprint(Rect2(Layout.Town.to_field(footprint.end), footprint.size))
	for volume: AABB in village.camera_boxes:
		terrain.add_camera_box(village.transform * volume)
	_plant_serica()


func _plant_serica() -> void:
	var town := Layout.Town
	var orchard := [
		[Vector2(-10.8, 12.5), 2.42, 1], [Vector2(-12.7, 10.4), 1.40, 2],
		[Vector2(-12.6, -5.2), 2.12, 0], [Vector2(-12.7, -11.2), 2.51, 1],
		[Vector2(4.58, -7.0), 2.55, 2], [Vector2(1.18, -12.9), 1.68, 0],
		[Vector2(10.76, 14.2), 2.16, 2], [Vector2(14.58, 9.3), 1.57, 1],
		[Vector2(14.52, -3.46), 1.51, 2], [Vector2(12.94, -11.7), 2.28, 0],
	]
	var palette := [Color("#acc478"), Color("#7ea66e"), Color("#839863")]
	for entry: Array in orchard:
		var at: Vector2 = town.to_field(entry[0])
		var tree: Vector3 = terrain.locate(at)
		var variant: int = entry[2]
		var size: float = entry[1]
		queue_tree(false, tree, Vector3(size * (1.06 + variant * 0.08), size, size), at.x * 0.54, palette[variant], variant)
		terrain.add_footprint(Rect2(at - Vector2.ONE * (0.15 * size), Vector2.ONE * (0.30 * size)))
		terrain.add_camera_box(AABB(tree - Vector3(0.23, 0.08, 0.23) * size, Vector3(0.46, 1.98, 0.46) * size))
		for index in 4:
			var base := at + Vector2.from_angle(index * TAU / 4 + at.x) * (0.52 + index * 0.18)
			if terrain.can_walk(base, 0.15):
				_queue_plant("shrub", 0, Transform3D(Basis(Vector3.UP, index * 1.9).scaled(Vector3.ONE * 0.74), terrain.locate(base)), palette[variant])
	var gardens := [Vector2(-5.1, 13.4), Vector2(3.3, 14.8), Vector2(4.6, 11.2),
		Vector2(-5.1, 5.0), Vector2(5.7, -4.2), Vector2(-5.5, -4.2),
		Vector2(6.1, -12.6), Vector2(10.4, -7.8), Vector2(-10.7, -10.6)]
	for center: Vector2 in gardens:
		for i in 6:
			var local := center + Vector2.from_angle(i * 2.40) * (0.49 + i * 0.12)
			var at: Vector2 = town.to_field(local)
			if town.paving(local) > 0.1 or not terrain.can_walk(at, 0.22):
				continue
			var kind := "shrub" if i % 2 == 0 else "flower"
			var pose := Transform3D(Basis(Vector3.UP, i * 1.78 + center.x).scaled(Vector3.ONE * (0.75 + (i % 3) * 0.12)), terrain.locate(at))
			_queue_plant(kind, 0, pose, Color("#c5d5a0"))
	for i in 26:
		var z := -8.9 + i * 0.85
		if absf(z - town.BROOK_CROSSING) > 1.34:
			for bank in [-1, 1]:
				var at: Vector2 = town.to_field(Vector2(town.brook_x(z) + bank * (1.07 + sin(i * 1.8) * 0.25), z))
				_queue_plant("reed", 0, Transform3D(Basis(Vector3.UP, i * 1.89).scaled(Vector3.ONE * (0.75 + (i % 4) * 0.09)), terrain.locate(at)), Color("#b5c68a"))


func _abbey_and_east_road() -> void:
	var abbey := Node3D.new()
	abbey.name = "ForestAbbey"
	add_child(abbey)
	var door := Vector2(-47.7, -49.0)
	for side in [-1.0, 1.0]:
		for course in 5:
			var at := door + Vector2(side * 2.23, -course * 0.92)
			var p: Vector3 = terrain.locate(at)
			var remains := 1.55 if course == 0 else 0.70 + absf(cos(course * 1.35)) * 0.57
			_box(p + Vector3.UP * (remains * 0.44), Vector3(0.88, remains, 0.99), SLATE.lerp(STONE, course * 0.13), abbey, "cliff")
			terrain.add_footprint(Rect2(at - Vector2(0.44, 0.49), Vector2(0.88, 0.98)))
		var pillar_at := door + Vector2(side * 1.27, 0)
		var pillar: Vector3 = terrain.locate(pillar_at)
		_box(pillar + Vector3.UP * 1.05, Vector3(0.53, 2.1, 0.64), STONE, abbey, "gravel")
		terrain.add_footprint(Rect2(pillar_at - Vector2(0.26, 0.32), Vector2(0.52, 0.64)))
	var entry: Vector3 = terrain.locate(door)
	_box(entry + Vector3.UP * 2.07, Vector3(3.12, 0.33, 0.73), Color("#9b8d75"), abbey, "gravel")
	_location_label(entry, Layout.ABBEY, 2.78)
	for index in 5:
		var flagstone_at := door + Vector2(0, 1.1 - index * 0.82)
		_box(terrain.locate(flagstone_at) - Vector3.UP * 0.07, Vector3(1.65, 0.19, 0.73), Color("#9d9b82"), abbey, "gravel")

	_make_coast()


func _build_grandia() -> void:
	_grandia = CapitalScenery.new()
	_grandia.name = "Grandia"
	add_child(_grandia)
	_grandia.build(terrain)
	var breeds := RandomNumberGenerator.new()
	breeds.seed = 85163
	var copses := [Vector2(75,-117),Vector2(93,-133),Vector2(98,-121),
		Vector2(107,-83),Vector2(124,-86),Vector2(131,-85),
		Vector2(135,-79),Vector2(144,-61)]
	for center: Vector2 in copses:
		for i in 11:
			var at := center+Vector2.from_angle(breeds.randf()*TAU)*sqrt(breeds.randf())*5.6
			if Layout.City.inside(at) or at.distance_to(Layout.City.RIDGE)<6.0 or not terrain.can_decorate(at,2.0):
				continue
			var p: Vector3 = terrain.locate(at)
			var height := breeds.randf_range(1.45,3.32)
			var tint := Color("#729950").lerp(Color("#a0a66a"),breeds.randf())
			queue_tree(false,p,Vector3(height*1.10,height,height),breeds.randf()*TAU,tint,i)
			var collision := height*0.17
			terrain.add_footprint(Rect2(at-Vector2.ONE*collision,Vector2.ONE*collision*2.0))
			terrain.add_camera_box(AABB(p-Vector3(collision,0.10,collision),Vector3(collision*2,height*1.6,collision*2)))
	for at: Vector2 in [Vector2(116.1,-120),Vector2(147.9,-124.85),Vector2(136,-126),Vector2(121.25,-95.9),Vector2(144.7,-133),Vector2(124.1,-146.5),Vector2(136,-146.9)]:
		if not terrain.can_walk(at,0.32):
			continue
		var p: Vector3 = terrain.locate(at)
		queue_tree(false,p,Vector3(1.69,1.85,1.69),at.y,Color("#7ca164"),int(at.x))
		terrain.add_footprint(Rect2(at-Vector2.ONE*0.34,Vector2.ONE*0.68))
		for i in 7:
			var point := at+Vector2.from_angle(i*2.40)*(0.95+i*0.13)
			if terrain.can_walk(point,0.22) and Layout.City.pavement(point)<0.1:
				_queue_plant("flower",0,Transform3D(Basis(Vector3.UP,i),terrain.locate(point)),Color("#ebc78c"))
	for i in 1190:
		var at := Vector2(breeds.randf_range(80,153),breeds.randf_range(-144,-68))
		if Layout.City.inside(at) or not terrain.can_decorate(at,1.28):
			continue
		var kind := "flower" if i%11==0 else ("shrub" if i%9==0 else "grass")
		var plant := Transform3D(Basis(Vector3.UP,breeds.randf()*TAU).scaled(Vector3.ONE*breeds.randf_range(0.62,1.22)),terrain.locate(at))
		_queue_plant(kind,0,plant,Color("#b0c690"))


func _make_coast() -> void:
	var coast := PlaneMesh.new()
	coast.size = Vector2(86, 200)
	var tide := _shape(Vector3(196, Layout.COAST_WATER_LEVEL, 15), coast, Color.WHITE, self)
	_coast_surface = ShaderMaterial.new()
	_coast_surface.shader = WATER
	_coast_surface.set_shader_parameter("coast", true)
	_coast_surface.set_shader_parameter("falls_center", Vector2(-500, -500))
	tide.material_override = _coast_surface
	tide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var lookout: Vector3 = terrain.locate(Layout.COAST_LOOKOUT)
	_location_label(lookout, "潮風の湾岸", 2.2)
	for index in 7:
		var at := Layout.COAST_LOOKOUT + Vector2(2.6, (index - 3) * 0.82)
		var p: Vector3 = terrain.locate(at)
		_box(p + Vector3.UP * 0.31, Vector3(0.48, 0.67, 0.81), SLATE, self, "gravel")
		terrain.add_footprint(Rect2(at - Vector2(0.24, 0.40), Vector2(0.48, 0.80)))
	for at: Vector2 in [Vector2(130, -83), Vector2(139, -72), Vector2(149, -78), Vector2(146, -51), Vector2(145, -40)]:
		_bank_rock(at, Vector3(1.64, 0.96, 1.31), at.y, 2, true)
	var rock_shore := [-72.4, -73.5, -77.1, -79.0, -84.1, -85.4, -88.2]
	for index in rock_shore.size():
		var z: float = rock_shore[index]
		var at := Vector2(Layout.coast_edge(z) + 0.78 + sin(index * 1.57) * 0.68, z)
		_bank_rock(at, Vector3(2.1 + index % 3 * 0.64, 2.0 + sin(index * 2.12) * 0.95, 2.6), index * 0.71, index % 4, false)


func _location_label(at: Vector3, caption: String, height: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font = preload("res://assets/ui/fonts/MPLUS1p-Bold.ttf")
	label.font_size = 39
	label.outline_size = 9
	label.modulate = Color("#fff2ce")
	label.outline_modulate = Color("#493b2f")
	label.pixel_size = 0.0078
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at + Vector3.UP * height
	add_child(label)


func _landmarks() -> void:
	_broken_arch(Vector2(-49, -34))
	_broken_arch(Vector2(-16, -53))
	_forest_details()
	for point: Vector2 in [Vector2(-55.8, -57.3), Vector2(45.1, -59.4), Vector2(12.2, -98.2)]:
		_bank_rock(point, Vector3(1.27, 0.56, 0.81), 0.67, 0, false)
		_bank_rock(point + Vector2(0.58, -0.44), Vector3(0.64, 0.45, 0.55), -0.6, 2, false)
		_bank_rock(point + Vector2(-0.81, 0.36), Vector3(0.55, 0.31, 0.52), -1.6, 3, false)
	_wind_marker(Vector2(49.7, -43.8))
	for step in 5:
		var at := Vector2(38.0 + step * 3.15, -50.4)
		var p: Vector3 = terrain.locate(at)
		_box(p + Vector3.UP * 0.45, Vector3(0.65, 0.9, 0.65), STONE.darkened(0.19))
		_box(p + Vector3.UP * 0.88, Vector3(0.82, 0.14, 0.82), STONE)
		terrain.add_solid_box(p, Vector3(0.69, 0.90, 0.69))
		if step < 4:
			var end: Vector3 = terrain.locate(at + Vector2(3.15, 0))
			_beam(p + Vector3.UP * 0.64, end + Vector3.UP * 0.64, 0.11, TIMBER)
			terrain.add_solid_box(p.lerp(end, 0.5), Vector3(3.15, 0.64, 0.14))
	_watchtower(Vector2(-45, -98))
	for index in 8:
		var at := Vector2(-6, -99) + Vector2.from_angle(index * TAU / 8.0) * 4.5
		_cairn(at, 2.4 if index % 2 == 0 else 1.45)
	_bank_rock(Vector2(-5, -99), Vector3(1.9, 0.29, 1.8), 1.5, 1, false)
	for at in [Vector2(-50, -43), Vector2(-30, -40), Vector2(22, -59), Vector2(38, -84), Vector2(37, -100)]:
		_cairn(at, rng.randf_range(1.2, 2.3))


func _outer_landmarks() -> void:
	# The old road loops around the ruined courtyard and continues to the western bridge.
	_broken_arch(Vector2(-81, -24))
	_broken_arch(Vector2(-96, -44))
	for index in 9:
		var at := Vector2(-101.0 + index * 1.6, -18.2)
		var p: Vector3 = terrain.locate(at)
		var size := Vector3(1.58, 0.75 + absf(sin(index * 1.14)) * 1.42, 1.05)
		_box(p + Vector3.UP * size.y * 0.44, size, Color("#647861"), self, "cliff")
		terrain.add_footprint(Rect2(at - Vector2(0.78, 0.52), Vector2(1.56, 1.04)))
		_ellipsoid(p + Vector3(0.14, size.y * 0.91, 0.0), Vector3(1.27, 0.18, 0.85), Color("#627948"), self, "forest")
	for at: Vector2 in [Vector2(-96, -27), Vector2(-89, -27), Vector2(-92, -31)]:
		_cairn(at, 1.2)

	# A stone overlook faces the lake from the dry shore. Both banks join the loop.
	for index in range(-3, 4):
		var p2 := Vector2(-14.0 + index * 1.05, -152.4 + absf(index) * 0.15)
		for course in range(-1, 2):
			var stone_at := p2 + Vector2(float(course % 2) * 0.14, course * 0.69)
			var p: Vector3 = terrain.locate(stone_at)
			var east: Vector3 = terrain.locate(stone_at + Vector2.RIGHT * 0.35) - terrain.locate(stone_at - Vector2.RIGHT * 0.35)
			var south: Vector3 = terrain.locate(stone_at + Vector2.DOWN * 0.35) - terrain.locate(stone_at - Vector2.DOWN * 0.35)
			var up := south.cross(east).normalized()
			var slab := _box(p - up * 0.13, Vector3(0.95, 0.38, 0.62), SLATE.lightened(0.035 * (index % 3)), self, "gravel")
			slab.basis = Basis(east.normalized(), up, east.normalized().cross(up))
		for row in 2:
			var at := p2 + Vector2(0, 1.8)
			var wall: Vector3 = terrain.locate(at) + Vector3.UP * (0.16 + row * 0.31)
			_box(wall, Vector3(1.07, 0.3, 0.61), Color("#9aa89c"), self, "gravel")
			if row == 0:
				terrain.add_solid_box(wall, Vector3(1.07, 0.68, 0.61))
	for at: Vector2 in [Vector2(-34, -138), Vector2(8, -145), Vector2(6, -130)]:
		_bank_rock(at, Vector3(1.96, 0.88, 1.35), at.y * 0.19, 2, true)
		_bank_rock(at + Vector2(-0.69, 0.52), Vector3(0.89, 0.51, 1.05), at.x * 0.27, 1, false)

	_quarry_hoist(Vector2(91.5, -25.2))
	for index in 5:
		var at := Vector2(88.6 + index * 1.8, -45.2)
		var p: Vector3 = terrain.locate(at)
		var size := Vector3(1.55, 0.84 + float(index % 3) * 0.5, 1.18)
		var block := _box(p + Vector3.UP * size.y * 0.42, size, Color("#c4a16e"), self, "cliff")
		block.rotation.y = (index - 2) * 0.14
		terrain.add_solid_box(block.position, size, block.rotation.y)
	for index in 7:
		var at := Vector2(84.3 + sin(index * 0.42) * 1.3, -39.7 + index * 1.55)
		var p: Vector3 = terrain.locate(at)
		_ellipsoid(p + Vector3.UP * 0.30, Vector3(1.5, 1.09, 1.30), Color("#ac8d5c"), self, "cliff")

	_meadow_mill(Vector2(31, 41))
	for at: Vector2 in [Vector2(-21, 36), Vector2(-12, 42), Vector2(19, 40), Vector2(36, 38)]:
		var p: Vector3 = terrain.locate(at)
		_ellipsoid(p + Vector3.UP * 0.22, Vector3(1.38, 0.76, 1.04), Color("#827d62"), self, "cliff")
		terrain.add_footprint(Rect2(at - Vector2(0.57, 0.45), Vector2(1.14, 0.90)))


func _quarry_hoist(at: Vector2) -> void:
	var p: Vector3 = terrain.locate(at)
	for side in [-1.0, 1.0]:
		var leg := p + Vector3(0, 0, side * 1.18)
		_box(leg + Vector3.UP * 1.72, Vector3(0.39, 3.44, 0.39), TIMBER, self, "timber")
		_beam(leg + Vector3(0.75, 0.17, 0), leg + Vector3.UP * 2.85, 0.19, TIMBER)
		terrain.add_solid_box(leg, Vector3(0.53, 3.44, 0.53))
	_box(p + Vector3(0, 3.44, 0), Vector3(0.52, 0.38, 2.88), TIMBER, self, "timber")
	_beam(p + Vector3(0, 3.49, 0), p + Vector3(-3.2, 3.49, 0), 0.31, TIMBER)
	_beam(p + Vector3(-3.05, 3.4, 0), p + Vector3(-3.05, 1.05, 0), 0.053, GOLD)
	_box(p + Vector3(-3.05, 0.86, 0), Vector3(0.91, 0.55, 0.74), TIMBER, self, "timber")


func _meadow_mill(at: Vector2) -> void:
	var p: Vector3 = terrain.locate(at)
	var tower := CylinderMesh.new()
	tower.height = 4.65
	tower.bottom_radius = 1.62
	tower.top_radius = 1.25
	tower.radial_segments = 18
	_shape(p + Vector3.UP * 2.22, tower, Color("#e5d8ad"), self, "gravel")
	var roof := CylinderMesh.new()
	roof.height = 1.48
	roof.bottom_radius = 1.55
	roof.top_radius = 0.12
	roof.radial_segments = 16
	_shape(p + Vector3.UP * 5.24, roof, Color("#8b4f37"), self, "timber")
	_box(p + Vector3(0, 0.86, -1.47), Vector3(0.68, 1.72, 0.25), TIMBER.darkened(0.27), self, "timber")
	terrain.add_footprint(Rect2(at - Vector2.ONE * 1.37, Vector2.ONE * 2.74))
	terrain.add_camera_box(AABB(p + Vector3(-1.55, 0, -1.55), Vector3(3.1, 5.9, 3.1)))
	_mill_sails = Node3D.new()
	add_child(_mill_sails)
	_mill_sails.position = p + Vector3(0, 4.17, -1.5)
	_ellipsoid(Vector3.ZERO, Vector3(0.53, 0.53, 0.45), TIMBER, _mill_sails, "timber")
	for index in 4:
		var arm := Node3D.new()
		arm.rotation.z = index * PI * 0.5
		_mill_sails.add_child(arm)
		_box(Vector3(0, 1.31, 0), Vector3(0.13, 2.65, 0.13), TIMBER, arm, "timber")
		_box(Vector3(0.34, 1.59, 0.05), Vector3(0.62, 1.56, 0.042), Color("#eee2b9"), arm)


func _forest_details() -> void:
	for at in [Vector2(-53, -27), Vector2(-33, -23), Vector2(-46, -44), Vector2(-50, -55), Vector2(-50, -16)]:
		var p: Vector3 = terrain.locate(at)
		var direction := Vector3(0.73, 0, 0.69).rotated(Vector3.UP, rng.randf_range(-0.55, 0.55))
		_beam(p + Vector3.UP * 0.34 - direction * 1.7, p + Vector3.UP * 0.50 + direction * 1.74, 0.63, TIMBER.darkened(0.25))
		_beam(p + Vector3.UP * 0.44, p + Vector3(0.71, 0.89, 0.28), 0.27, TIMBER.darkened(0.13))
		for index in 6:
			var base: Vector3 = terrain.locate(at + Vector2(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.0, 1.0)))
			_ellipsoid(base + Vector3.UP * 0.11, Vector3(0.31, 0.32, 0.31), Color("#b287b2").lightened(rng.randf_range(0.0, 0.19)))
		terrain.add_footprint(Rect2(at - Vector2(1.0, 0.6), Vector2(2.0, 1.2)))
	for point: Vector2 in [Vector2(-29, -15), Vector2(-49, -25), Vector2(-57, -42), Vector2(-44, -53)]:
		for index in 12:
			var at := point + Vector2(rng.randf_range(-3.8, 3.8), rng.randf_range(-3.8, 3.8))
			if not terrain.can_decorate(at, 2.3):
				continue
			var factor := rng.randf_range(2.0, 3.8)
			var tree: Vector3 = terrain.locate(at)
			_prop(PINE, tree, Vector3.ONE * factor, rng.randf() * TAU, Color("#3d6953"), 0)
			terrain.add_footprint(Rect2(at - Vector2.ONE * 0.55, Vector2.ONE * 1.1))
			terrain.add_camera_box(AABB(tree - Vector3(0.65, 0.15, 0.65), Vector3(1.30, factor * 1.5, 1.30)))


func _cairn(at: Vector2, height: float) -> void:
	var yaw := at.x * 0.28 + at.y * 0.21
	_bank_rock(at, Vector3(1.18, height * 0.78, 1.03), yaw, 1, true)
	_bank_rock(at + Vector2.from_angle(yaw) * 0.58, Vector3(0.70, 0.49, 0.76), yaw + 1.03, 3, false)


func _meadow_cove() -> void:
	var center := Layout.MEADOW_COVE
	for side in [-1, 1]:
		for index in 4:
			var at := center + Vector2(side * (2.22 + sin(index * 2.2) * 0.12), -2.38 + index * 1.33)
			var size := Vector3(1.90, 2.01 + float((index + 2) % 3) * 0.23, 2.08)
			_bank_rock(at, size, side * (0.09 + index * 0.14), index, true)
	for index in 3:
		var at := center + Vector2((index - 1) * 1.46, -2.59 + index * 0.04)
		_bank_rock(at, Vector3(2.28, 2.32 + index * 0.13, 1.69), 0.14 * (index - 1), index, true)

	var step: Vector3 = terrain.locate(Layout.MEADOW_STEP)
	var width := 3.64
	var depth := 0.49
	var top := 0.30
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := PackedVector2Array([
		Vector2(-0.50, -0.34), Vector2(-0.42, -0.50), Vector2(0.43, -0.50), Vector2(0.50, -0.29),
		Vector2(0.50, 0.34), Vector2(0.38, 0.50), Vector2(-0.40, 0.50), Vector2(-0.50, 0.28),
	])
	for ring: Vector2 in [Vector2(-0.42, 1.03), Vector2(top - 0.07, 1.0), Vector2(top, 0.93)]:
		for edge in outline:
			tool.add_vertex(Vector3(edge.x * width * ring.y, ring.x, edge.y * depth * ring.y))
	var corners := outline.size()
	for ring in 2:
		for i in corners:
			var a := ring * corners + i
			var b := ring * corners + (i + 1) % corners
			for vertex in [a, b, b + corners, a, b + corners, a + corners]:
				tool.add_index(vertex)
	for i in range(1, corners - 1):
		for vertex in [2 * corners, 2 * corners + i, 2 * corners + i + 1]:
			tool.add_index(vertex)
	tool.generate_normals()
	var ledge := _shape(step, tool.commit(), Color("#a0a783"), self, "gravel")
	ledge.name = "MeadowJumpLedge"
	terrain.add_solid_box(step + Vector3.UP * (top / 2.0 - 0.21), Vector3(width, top + 0.42, depth), 0.0, true)


func _bank_rock(at: Vector2, dimensions: Vector3, yaw: float, variant: int, solid: bool) -> void:
	if not _bank_meshes.has(variant):
		_bank_meshes[variant] = _strata_mesh(variant)
	var ground: Vector3 = terrain.locate(at)
	var tint := Color("#858b78").lerp(SLATE, float(variant) * 0.17)
	var boulder := _shape(ground - Vector3.UP * (dimensions.y * 0.12), _bank_meshes[variant], tint, self, "cliff")
	boulder.rotation.y = yaw
	boulder.scale = dimensions
	if solid:
		terrain.add_solid_box(ground, dimensions * Vector3(0.76, 0.92, 0.76), yaw)
		terrain.add_camera_box((boulder.transform * boulder.get_aabb()).grow(0.04))


func _strata_mesh(variant: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 30583 + variant * 31
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 12
	var heights := [-0.34, -0.10, 0.07, 0.28, 0.42, 0.63, 0.77]
	var radii := [0.35, 0.50, 0.46, 0.53, 0.45, 0.37, 0.24]
	var face_widths := PackedFloat32Array()
	for index in SIDES:
		face_widths.append(random.randf_range(0.85, 1.12))
	for row in heights.size():
		for index in SIDES:
			var angle := index * TAU / SIDES + 0.095 * sin(index * 2.17 + variant)
			var rim: float = radii[row] * face_widths[index] * random.randf_range(0.91, 1.08)
			var x := cos(angle) * rim + (heights[row] as float) * 0.10
			var z := sin(angle) * rim - (heights[row] as float) * 0.16
			var bedding := sin(index * 0.83 + variant) * 0.055
			tool.add_vertex(Vector3(x, heights[row] + bedding + random.randf_range(-0.04, 0.038), z))
	var cap := heights.size() * SIDES
	tool.add_vertex(Vector3(0.02, 0.82, -0.11))
	for row in range(heights.size() - 1):
		for index in SIDES:
			var a := row * SIDES + index
			var b := row * SIDES + (index + 1) % SIDES
			for vertex in [a, b, b + SIDES, a, b + SIDES, a + SIDES]:
				tool.add_index(vertex)
	for index in SIDES:
		var a := cap - SIDES + index
		var b := cap - SIDES + (index + 1) % SIDES
		tool.add_index(cap)
		tool.add_index(a)
		tool.add_index(b)
	tool.generate_normals()
	return tool.commit()


func _broken_arch(at: Vector2) -> void:
	for sign_x in [-1, 1]:
		var foot := at + Vector2(2.25 * sign_x, 0)
		var p: Vector3 = terrain.locate(foot)
		terrain.add_footprint(Rect2(foot - Vector2.ONE * 0.45, Vector2.ONE * 0.9))
		for step in 4:
			_box(p + Vector3.UP * (0.37 + step * 0.72), Vector3(1.24 - step * 0.10, 0.68, 1.05), STONE.darkened(step * 0.028), self, "gravel")
		for step in (3 if sign_x < 0 else 2):
			var wedge := _box(p + Vector3(-sign_x * (0.11 + step * 0.64), 2.92 + step * 0.41, 0), Vector3(0.91, 0.68, 1.10), SLATE.lightened(0.11), self, "gravel")
			wedge.rotation.z = sign_x * (-0.22 - step * 0.21)
	for x in range(-3, 4):
		var p: Vector3 = terrain.locate(at + Vector2(x * 0.72, 0))
		_box(p + Vector3.UP * 0.018, Vector3(0.69, 0.12, 2.1), STONE.darkened(0.19), self, "gravel")


func _wind_marker(at: Vector2) -> void:
	var p: Vector3 = terrain.locate(at)
	_box(p + Vector3.UP * 1.75, Vector3(0.34, 3.5, 0.35), TIMBER.darkened(0.23))
	terrain.add_footprint(Rect2(at - Vector2.ONE * 0.35, Vector2.ONE * 0.7))
	var cross := Node3D.new()
	cross.position = p + Vector3(0, 3.48, 0.24)
	add_child(cross)
	for index in 4:
		var blade := Node3D.new()
		blade.rotation.z = index * PI * 0.5
		cross.add_child(blade)
		_box(Vector3(0, 0.91, 0), Vector3(0.16, 1.83, 0.11), TIMBER, blade)
		_box(Vector3(0.24, 1.34, 0.04), Vector3(0.52, 1.08, 0.09), Color("#e2c183") if index % 2 == 0 else Color("#9b6947"), blade)
	var spin := cross.create_tween().set_loops()
	spin.tween_property(cross, "rotation:z", TAU, 11.0)
	spin.tween_callback(func(): cross.rotation.z = 0.0)


func _watchtower(at: Vector2) -> void:
	var p: Vector3 = terrain.locate(at)
	for tier in 7:
		for section in 12:
			if (section in [2, 3, 4] and tier < 3) or (section in [7, 8, 9] and tier > 4):
				continue
			var angle := (section + float(tier % 2) * 0.36) * TAU / 12.0
			var brick := _box(p + Vector3(cos(angle) * 2.04, 0.38 + tier * 0.76, sin(angle) * 2.04), Vector3(0.76, 0.73, 1.12), SLATE.lightened(rng.randf_range(0.03, 0.18)), self, "gravel")
			brick.rotation.y = -angle
			if tier == 0:
				terrain.add_solid_box(brick.position, Vector3(0.76, 0.73, 1.12), brick.rotation.y)
	for section in [0, 1, 4, 5, 10, 11]:
		var angle := float(section) * TAU / 12.0
		var brick := _box(p + Vector3(cos(angle) * 2.04, 5.62, sin(angle) * 2.04), Vector3(0.85, 0.71, 0.94), SLATE.lightened(0.17), self, "gravel")
		brick.rotation.y = -angle
	for side in [-1.0, 1.0]:
		for stage in 4:
			var where := at + Vector2(side * (2.4 + stage * 0.64), -0.74 - stage * 0.1)
			var origin: Vector3 = terrain.locate(where) + Vector3.UP * (1.20 - stage * 0.24)
			var size := Vector3(0.64, 2.38 - stage * 0.48, 0.76)
			_box(origin, size, SLATE.lightened(0.08), self, "gravel")
			terrain.add_solid_box(origin, size)
	terrain.add_camera_box(AABB(p + Vector3(-2.48, 0, -2.48), Vector3(4.96, 5.7, 4.96)))


func _make_loot() -> void:
	for id in Layout.LOOT:
		var entry: Dictionary = Layout.LOOT[id]
		var holder := Node3D.new()
		holder.position = terrain.locate(entry["at"])
		holder.scale = Vector3.ONE / Layout.WORLD_SCALE
		add_child(holder)
		loot_visuals[id] = holder
		if entry.get("chest", false):
			_make_chest(holder)
			continue
		var tint: Color = ItemCatalog.ITEMS[entry["item"]]["tint"]
		var glow := _ellipsoid(Vector3.UP * 0.07, Vector3(0.38, 0.09, 0.38), tint.darkened(0.20), holder)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var icon := Sprite3D.new()
		icon.name = "ItemIcon"
		icon.texture = ItemCatalog.icon(entry["item"])
		icon.pixel_size = 0.0065
		icon.position.y = LOOT_ICON_HEIGHT
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(icon)
		_pickup_icons.append(icon)


func _make_chest(holder: Node3D) -> void:
	RoyalProps.place(holder, "ChestBody", Vector3.ZERO)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, 0.40, -0.32)
	holder.add_child(lid)
	RoyalProps.place(lid, "ChestLid", Vector3.ZERO)

func _plant_districts() -> void:
	for district: Rect2 in [Rect2(-66, -63, 45, 75), Rect2(25, -62, 46, 70), Rect2(-66, -114, 137, 54), Rect2(-25, -65, 51, 40)]:
		var grove := district.position.x < -60 and district.size.x < 50
		var east := district.position.x > 0
		for index in (148 if grove else 95):
			var at := district.position + Vector2(rng.randf(), rng.randf()) * district.size
			if not terrain.can_decorate(at, 2.6):
				continue
			var ref := PINE if grove else (ROCK if east else OAK)
			if index % 4 == 0:
				ref = ROCK
			elif index % 4 == 1:
				ref = OAK if grove else PINE
			var scale_factor := rng.randf_range(1.6, 3.8) if ref != ROCK else rng.randf_range(1.45, 3.3)
			var color := Color("#496b52") if grove else (Color("#81834e") if east else Color("#667f61"))
			var p: Vector3 = terrain.locate(at)
			_prop(ref, p, Vector3.ONE * scale_factor, rng.randf_range(0, TAU), color, index % 3)
			var radius := scale_factor * (0.37 if ref == ROCK else 0.20)
			terrain.add_footprint(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2))
			if ref != ROCK:
				terrain.add_camera_box(AABB(p - Vector3.ONE * radius, Vector3(radius * 2, scale_factor, radius * 2)))
		_grass(district, grove, east)


func _plant_outer_districts() -> void:
	var outer := RandomNumberGenerator.new()
	outer.seed = 42928
	for district: Array in [
		[Rect2(-106, -111, 38, 109), "pine", Color("#527457"), 125],
		[Rect2(-73, -161, 116, 44), "pine", Color("#758e80"), 82],
		[Rect2(73, -61, 32, 68), "rock", Color("#ad956c"), 63],
		[Rect2(-47, 28, 123, 23), "oak", Color("#8f9e68"), 65],
	]:
		var area: Rect2 = district[0]
		var tint: Color = district[2]
		for index in int(district[3]):
			var at := area.position + Vector2(outer.randf(), outer.randf()) * area.size
			if not terrain.can_decorate(at, 2.35):
				continue
			var rock: bool = district[1] == "rock" or index % 5 == 0
			var p: Vector3 = terrain.locate(at)
			var scale_factor := outer.randf_range(1.32, 2.88)
			var yaw := outer.randf_range(0, TAU)
			_prop(ROCK if rock else (PINE if district[1] == "pine" else OAK),
				p, Vector3.ONE * scale_factor, yaw, tint, index % 3)
			var radius := scale_factor * (0.36 if rock else 0.21)
			terrain.add_footprint(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2))
			terrain.add_camera_box(AABB(p - Vector3(radius, 0.09, radius), Vector3(radius * 2, scale_factor * 1.07, radius * 2)))
		_grass(area, district[1] == "pine", district[1] == "rock", 1120)

	for cluster: Vector2 in [Vector2(-30, 41), Vector2(-11, 39), Vector2(4, 41), Vector2(19, 36), Vector2(29, 35), Vector2(40, 37), Vector2(48, 35)]:
		for index in 74:
			var at := cluster + Vector2.from_angle(outer.randf() * TAU) * sqrt(outer.randf()) * 4.2
			if not terrain.can_decorate(at, 1.28):
				continue
			var pose := Transform3D(Basis(Vector3.UP, outer.randf() * TAU).scaled(Vector3.ONE * outer.randf_range(0.58, 1.46)), terrain.locate(at))
			_queue_plant("flower", 0, pose, Color.WHITE)
	for index in 125:
		var at := Layout.LAKE_CENTER + Vector2.from_angle(outer.randf() * TAU) * Layout.LAKE_RADII * outer.randf_range(1.05, 1.19)
		if terrain.can_decorate(at, 1.40):
			var pose := Transform3D(Basis(Vector3.UP, outer.randf() * TAU), terrain.locate(at))
			_queue_plant("reed", 0, pose, Color("#a5b69e"))


func _grass(district: Rect2, grove: bool, east: bool, samples := 2100) -> void:
	var patches: Array[Transform3D] = []
	for index in samples:
		var at := district.position + Vector2(rng.randf(), rng.randf()) * district.size
		if terrain.can_decorate(at, 2.0):
			patches.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.44, 1.15)), terrain.locate(at)))
	var shade := Color("#89a08b") if grove else (Color("#c2b381") if east else Color("#a7b98b"))
	for index in patches.size():
		var tint := Color.WHITE.lerp(shade, rng.randf_range(0.12, 0.64))
		_queue_plant("grass", 0, patches[index], tint)


func _plant_understory() -> void:
	var planter := RandomNumberGenerator.new()
	planter.seed = 63041
	# The route margins contain patches of short grasses, reeds and shrubs.
	for line: Array in Layout.ROUTES:
		for index in range(line.size() - 1):
			var begin: Vector2 = line[index]
			var end: Vector2 = line[index + 1]
			var direction := begin.direction_to(end)
			var count := ceili(begin.distance_to(end) / 5.6)
			for sample in count:
				var middle := begin.lerp(end, (sample + 0.5) / count)
				for side in [-1.0, 1.0]:
					var distance: float = side * planter.randf_range(2.18, 3.85)
					var point := middle + direction.orthogonal() * distance
					_plant_bed(point, planter)
	for index in 115:
		_plant_bed(Vector2(planter.randf_range(-23, 23), planter.randf_range(-31, 20)), planter)
	for entry: Dictionary in _plant_buckets.values():
		if not entry["trees"]:
			continue
		for index in range(0, entry["poses"].size(), 3):
			var origin: Vector3 = entry["poses"][index].origin
			var at := Vector2(origin.x, origin.z) + Vector2.from_angle(planter.randf() * TAU) * 1.25
			_plant_bed(at, planter)


func _fill_open_grass() -> void:
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 8134
	for district: Array in [
		[Rect2(-22, -29, 46, 47), 2700],
		[Rect2(8, 24, 45, 24), 1200],
		[Rect2(37, -69, 23, 15), 980],
	]:
		var area: Rect2 = district[0]
		for index in int(district[1]):
			var at := area.position + Vector2(scatter.randf(), scatter.randf()) * area.size
			var patch := sin(at.x * 1.43 + at.y * 0.67) * cos(at.y * 1.07 - at.x * 0.32)
			if scatter.randf() > 0.65 + patch * 0.28 or not terrain.can_decorate(at, 1.38):
				continue
			var scale_factor := scatter.randf_range(0.58, 1.26) + patch * 0.14
			var pose := Transform3D(Basis(Vector3.UP, scatter.randf() * TAU).scaled(Vector3.ONE * scale_factor), terrain.locate(at))
			var tint := Color.WHITE.lerp(Color("#9cc368"), scatter.randf_range(0.05, 0.46))
			_queue_plant("flower" if index % 23 == 0 else "grass", 0, pose, tint)


func _plant_bed(at: Vector2, planter: RandomNumberGenerator) -> void:
	if not terrain.can_decorate(at, 1.72):
		return
	var dry := at.x > 25 and at.y < -9
	var damp := absf(at.y - Layout.river_axis(at.x)) < Layout.river_width(at.x) + 4.0
	damp = damp or ((at - Vector2(11.5, -8.0)) / Vector2(6.2, 7.8)).length() < 1.49
	var shade := Color("#9eb48d") if damp else (Color("#c3af7f") if dry else Color("#a0b58d"))
	for index in planter.randi_range(7, 14):
		var point := at + Vector2.from_angle(planter.randf() * TAU) * (0.1 + planter.randf() * 1.44)
		if not terrain.can_walk(point, 0.24) or Layout.path_distance(point) < 1.56:
			continue
		var sprig := "reed" if damp and index % 5 == 0 else "grass"
		var size := planter.randf_range(0.57, 1.17)
		_queue_plant(sprig, 0, Transform3D(Basis(Vector3.UP, planter.randf() * TAU).scaled(Vector3.ONE * size), terrain.locate(point)), Color.WHITE.lerp(shade, planter.randf()))
	if planter.randf() < (0.69 if damp else 0.43):
		for index in planter.randi_range(1, 3):
			var point := at + Vector2.from_angle(planter.randf() * TAU) * planter.randf_range(0.14, 0.68)
			if terrain.can_walk(point, 0.27) and Layout.path_distance(point) > 1.92:
				var size := planter.randf_range(0.68, 1.28)
				_queue_plant("shrub", 0, Transform3D(Basis(Vector3.UP, planter.randf() * TAU).scaled(Vector3.ONE * size), terrain.locate(point)), Color.WHITE.lerp(shade, planter.randf() * 0.57))


func queue_tree(conifer: bool, at: Vector3, factor: Vector3, yaw: float, tint: Color, choice: int) -> void:
	var kind := "pine" if conifer else "oak"
	var scale := factor * (0.86 if conifer else 0.92)
	var color := Color.WHITE.lerp(tint, 0.25)
	_queue_plant(kind, choice % (2 if conifer else 3), Transform3D(Basis(Vector3.UP, yaw).scaled(scale), at), color)


func _queue_plant(kind: String, variant: int, pose: Transform3D, tint: Color) -> void:
	var trees := kind in ["oak", "pine"]
	var chunk := 24.0 if trees else 10.0
	var x := floori(pose.origin.x / chunk)
	var z := floori(pose.origin.z / chunk)
	if kind == "flower":
		variant = posmod(x * 19 + z * 47, 3)
		tint = Color.WHITE.lerp(tint, 0.16)
	var key := [kind, variant, x, z]
	if not _plant_buckets.has(key):
		_plant_buckets[key] = {"kind": kind, "variant": variant, "trees": trees, "poses": [], "colors": []}
	_plant_buckets[key]["poses"].append(pose)
	_plant_buckets[key]["colors"].append(tint)


func _flush_plants() -> void:
	for entry: Dictionary in _plant_buckets.values():
		if entry["kind"] == "flower":
			_add_plant_batch(entry, true, 0.0, 24.0, 0.0)
			_add_plant_batch(entry, false, 24.0, 68.0, 0.0)
		else:
			var reach := 0.0 if entry["trees"] else (94.0 if entry["kind"] == "shrub" else 68.0)
			_add_plant_batch(entry, true, 0.0, reach, 0.0 if entry["trees"] else 7.0)
	_plant_buckets.clear()


func _add_plant_batch(entry: Dictionary, detailed: bool, near: float, far: float, margin: float) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	var kind: String = entry["kind"]
	var tall: bool = entry["trees"]
	var variety: int = entry["variant"]
	instances.mesh = _plant_geometry.tree(kind, variety) if tall else _plant_geometry.ground(kind, variety, detailed)
	var transforms: Array = entry["poses"]
	var colors: Array = entry["colors"]
	var center := Vector3.ZERO
	for pose: Transform3D in transforms:
		center += pose.origin
	center /= transforms.size()
	instances.instance_count = transforms.size()
	for index in transforms.size():
		var pose: Transform3D = transforms[index]
		pose.origin -= center
		instances.set_instance_transform(index, pose)
		instances.set_instance_color(index, colors[index])
	var batch := MultiMeshInstance3D.new()
	batch.name = "Plants_%s" % kind
	batch.multimesh = instances
	batch.position = center
	batch.extra_cull_margin = 0.4
	batch.visibility_range_begin = near
	batch.visibility_range_end = far
	batch.visibility_range_end_margin = margin
	if not tall:
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch, true)


func _prop(reference: PackedScene, at: Vector3, factor: Vector3, yaw: float, foliage: Color, shade: int) -> void:
	if reference != ROCK:
		queue_tree(reference == PINE, at, factor, yaw, foliage, floori((yaw + 1.0) * 13.0) + shade)
		return
	# Batch rocks by mesh, tint and neighborhood for frustum culling.
	var model: Node3D = reference.instantiate()
	var pose := Transform3D(Basis(Vector3.UP, yaw).scaled(factor), at)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var offset := part.transform
		var ancestor := part.get_parent() as Node3D
		while ancestor and ancestor != model:
			offset = ancestor.transform * offset
			ancestor = ancestor.get_parent() as Node3D
		var key := [part.mesh.resource_path, foliage, floori(at.x / 27), floori(at.z / 27)]
		if not _mesh_buckets.has(key):
			_mesh_buckets[key] = {"mesh": part.mesh, "foliage": foliage, "shade": shade, "transforms": []}
		_mesh_buckets[key]["transforms"].append(pose * model.transform * offset)
	model.free()


func _flush_props() -> void:
	for bucket: Dictionary in _mesh_buckets.values():
		var mesh: Mesh = bucket["mesh"].duplicate()
		for index in mesh.get_surface_count():
			var original := mesh.surface_get_material(index) as StandardMaterial3D
			if not original:
				continue
			var tint := Color("#8e9585").lightened(float(bucket["shade"]) * 0.075)
			mesh.surface_set_material(index, surface_material("cliff", tint))
		var batch := MultiMeshInstance3D.new()
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		var transforms: Array = bucket["transforms"]
		instances.instance_count = transforms.size()
		for index in transforms.size():
			instances.set_instance_transform(index, transforms[index])
		batch.multimesh = instances
		add_child(batch)
	_mesh_buckets.clear()


func _material(tint: Color, glow := false) -> StandardMaterial3D:
	var key := [tint.to_rgba32(), glow]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.86
		if glow:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = material
	return _materials[key]


func surface_material(finish: String, tint: Color) -> ShaderMaterial:
	var key := [finish, tint.to_rgba32()]
	if not _prop_materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = PROP_SHADER
		material.set_shader_parameter("albedo_map", MATERIAL_TEXTURES[finish][0])
		material.set_shader_parameter("detail_map", MATERIAL_TEXTURES[finish][1])
		material.set_shader_parameter("repeats", 0.53 if finish == "timber" else 0.69)
		material.set_shader_parameter("tint", Color.WHITE.lerp(tint, 0.24))
		material.set_shader_parameter("layered_rock", finish == "cliff")
		_prop_materials[key] = material
	return _prop_materials[key]


func _box(at: Vector3, dimensions: Vector3, tint: Color, parent: Node3D = self, finish := "") -> MeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = dimensions
	return _shape(at, cube, tint, parent, finish)


func _ellipsoid(at: Vector3, dimensions: Vector3, tint: Color, parent: Node3D = self, finish := "") -> MeshInstance3D:
	var round_mesh := SphereMesh.new()
	round_mesh.radial_segments = 8
	round_mesh.rings = 4
	round_mesh.radius = 0.5
	round_mesh.height = 1.0
	var object := _shape(at, round_mesh, tint, parent, finish)
	object.scale = dimensions
	return object


func _beam(from: Vector3, to: Vector3, width: float, color: Color, finish := "timber") -> void:
	var plank := _box(from.lerp(to, 0.5), Vector3(width, width, from.distance_to(to)), color, self, finish)
	var along := to - from
	var up := Vector3.RIGHT if absf(along.normalized().dot(Vector3.UP)) > 0.97 else Vector3.UP
	plank.basis = Basis.looking_at(along, up)


func _shape(at: Vector3, mesh: Mesh, tint: Color, parent: Node3D, finish := "") -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.position = at
	shape.material_override = _material(tint) if finish.is_empty() else surface_material(finish, tint)
	parent.add_child(shape)
	return shape
