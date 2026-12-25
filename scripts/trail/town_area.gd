extends "res://scripts/trail/landscape.gd"

const Town := preload("res://scripts/trail/town_layout.gd")
const TownScenery := preload("res://scripts/trail/town_scenery.gd")


func build_area(id: String) -> void:
	_set_lighting(false)
	_sky_environment.background_mode = Environment.BG_COLOR
	_sky_environment.background_color = Color("#302531")
	_sky_environment.fog_enabled = false
	_sky_environment.ambient_light_color = Color("#f3d6bc")
	_sky_environment.ambient_light_energy = 0.64
	_sun.rotation_degrees = Vector3(-54, -27, 0)
	_sun.light_energy = 0.54
	var scenery := TownScenery.new()
	add_child(scenery)
	scenery.build_room(id)
	obstacles.assign(scenery.footprints)
	_camera_bounds.assign(scenery.camera_boxes)
	scale = Layout.WORLD_SCALE
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = 61.0
	camera.near = 0.10
	camera.far = 170.0
	camera.environment = _sky_environment
	add_child(camera)


func can_walk(at: Vector2, margin := 0.25, _feet := -INF) -> bool:
	if not Town.ROOM_BOUNDS.grow(-margin).has_point(at):
		return false
	for footprint: Rect2 in obstacles:
		if footprint.grow(margin).has_point(at):
			return false
	return true


func natural_height(_at: Vector2) -> float:
	return 0.0
