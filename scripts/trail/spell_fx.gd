extends Node3D

const SPRITE := preload("res://scripts/trail/spell_sprite.gdshader")
const DISC := preload("res://scripts/trail/magic_disc.gdshader")
const FLAME := preload("res://scripts/trail/flame_core.gdshader")
const EMBER := Color("#ff7131")
const HONEY := Color("#ffcb67")
const MINT := Color("#6af5c4")
const TEAL := Color("#6fd9f0")
const PEARL := Color("#edffd5")


func gather(origin: Vector3, height: float, fire: bool) -> void:
	var node := _effect(origin, "SpellGather")
	var tint := HONEY if fire else MINT
	_animate_disc(node, tint, height * 0.72 + 0.24, 0.51, false)
	var energy := _glow(node, Vector3.UP * height * 0.56, height * 1.16, tint, 2, 0.35)
	var anim := create_tween()
	anim.tween_property(energy, "scale", Vector3.ONE * 1.55, 0.48)
	_particles(node, Vector3.UP * 0.22, 20, 0.48, 0.80, 130.0, Vector3.UP * 0.85, tint, 0)
	_expire(node, 0.59)


func fireball(origin: Vector3) -> Node3D:
	var node := _effect(origin, "MeraFireball")
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.34
	sphere.height = 0.68
	sphere.radial_segments = 20
	sphere.rings = 12
	core.mesh = sphere
	var material := ShaderMaterial.new()
	material.shader = FLAME
	core.material_override = material
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(core)
	_glow(node, Vector3.ZERO, 1.57, EMBER, 1, 0.84)
	_glow(node, Vector3.ZERO, 0.72, HONEY, 2, 0.77)
	var light := OmniLight3D.new()
	light.light_color = EMBER
	light.light_energy = 2.35
	light.omni_range = 3.8
	node.add_child(light)
	return node


func fire_wake(node: Node3D, direction: Vector3) -> CPUParticles3D:
	var trail := _particles(node, Vector3.ZERO, 55, 0.36, 2.5, 39.0, Vector3.UP * 0.72, HONEY, 1, false)
	trail.direction = -direction
	return trail


func fire_impact(where: Vector3, ground: Vector3) -> void:
	var node := _effect(ground, "MeraImpact")
	var local := where - ground
	var flare := _glow(node, local, 3.38, Color("#ff5325"), 1, 0.78)
	var white := _glow(node, local, 1.92, HONEY, 0, 0.90)
	for index in 8:
		var a := index * TAU / 8.0
		var outward := Vector3(cos(a), 0.42 + 0.29 * sin(index * 2.2), sin(a))
		var tongue := _glow(node, local + outward * 0.25, 1.28 + 0.15 * sin(index * 1.4), Color("#ff6229"), 1, 0.78)
		var bloom := create_tween().set_parallel()
		bloom.tween_property(tongue, "position", local + outward * 1.64, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		bloom.tween_property(tongue, "scale", Vector3(1.15, 1.65, 1.0), 0.34)
		_fade(tongue, 0.15, 0.41)
	var anim := create_tween().set_parallel()
	anim.tween_property(flare, "scale", Vector3.ONE * 1.54, 0.39).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	anim.tween_property(white, "scale", Vector3.ONE * 1.27, 0.19)
	_fade(white, 0.01, 0.19)
	_fade(flare, 0.09, 0.45)
	_animate_disc(node, EMBER, 1.83, 0.47, true)
	_particles(node, local, 28, 0.44, 3.3, 153.0, Vector3.DOWN * 2.7, EMBER, 1)
	_particles(node, local, 43, 0.65, 4.6, 166.0, Vector3.DOWN * 3.0, HONEY, 0)
	_expire(node, 0.84)


func healing(origin: Vector3, height: float, greater: bool) -> void:
	var node := _effect(origin, "HoimiRecovery")
	var width := height * (0.71 if greater else 0.64) + 0.14
	_animate_disc(node, MINT, width * 1.42, 0.82, false)
	var vapor := _glow(node, Vector3.UP * height * 0.57, width * 3.8, TEAL, 2, 0.60)
	_fade(vapor, 0.21, 0.51)
	_healing_stream(node, width, height, MINT, 0.0)
	_healing_stream(node, width * 0.86, height, TEAL, PI)
	_particles(node, Vector3.UP * 0.19, 28, 0.66, height * 1.33, 100.0, Vector3.UP * 0.74, MINT, 0)
	_particles(node, Vector3.UP * (height * 0.51), 16, 0.64, height * 0.96, 148.0, Vector3.UP * 0.30, PEARL, 0)
	_expire(node, 0.99)


func _healing_stream(node: Node3D, radius: float, height: float, tint: Color, angle: float) -> void:
	var trail := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	var strand := SurfaceTool.new()
	strand.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 34:
		for v: Vector2i in [
			Vector2i(row, -1), Vector2i(row + 1, -1), Vector2i(row + 1, 1),
			Vector2i(row, -1), Vector2i(row + 1, 1), Vector2i(row, 1),
		]:
			var f := float(v.x) / 34.0
			var a := angle + f * TAU * 1.30
			var r := radius * lerpf(1.0, 0.28, f)
			var spring := sin(PI * f)
			var t := tint.lerp(PEARL, f * 0.75)
			t.a = 0.79 * sqrt(maxf(0.0, spring))
			strand.set_color(t)
			strand.add_vertex(Vector3(cos(a) * r, f * height * 1.28 + float(v.y) * 0.082 * spring, sin(a) * r))
	trail.mesh = strand.commit()
	trail.material_override = material
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.scale = Vector3(0.87, 0.18, 0.87)
	node.add_child(trail)
	var rise := create_tween().set_parallel()
	rise.tween_property(trail, "scale", Vector3(1.0, 1.12, 1.0), 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(trail, "position:y", height * 0.79, 0.79)
	rise.tween_property(trail, "rotation:y", 2.64, 0.79)
	rise.tween_property(material, "albedo_color:a", 0.0, 0.45).set_delay(0.35)


func _effect(origin: Vector3, label: String) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = origin
	add_child(node, true)
	return node


func _animate_disc(node: Node3D, color: Color, radius: float, lifetime: float, shock: bool) -> void:
	var art := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	art.mesh = plane
	art.position.y = 0.09
	art.scale = Vector3.ONE * (0.26 if shock else 0.67)
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = DISC
	material.set_shader_parameter("tone", color)
	material.set_shader_parameter("shock", shock)
	art.material_override = material
	node.add_child(art)
	var spread := create_tween().set_parallel()
	spread.tween_property(art, "scale", Vector3.ONE, lifetime * 0.89).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	spread.tween_method(func(value: float): material.set_shader_parameter("phase", value), 0.0, 1.7, lifetime)
	spread.tween_method(func(value: float): material.set_shader_parameter("opacity", value), 1.0, 0.0, lifetime * 0.62).set_delay(lifetime * 0.38)


func _glow(parent: Node3D, point: Vector3, diameter: float, color: Color, shape: int, strength: float) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE * diameter
	disc.mesh = plane
	disc.position = point
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.material_override = _sprite_material(color, shape, strength)
	parent.add_child(disc)
	return disc


func _fade(node: MeshInstance3D, delay: float, duration: float) -> void:
	var material := node.material_override as ShaderMaterial
	var initial: float = material.get_shader_parameter("strength")
	var fade := create_tween()
	fade.tween_method(func(value: float): material.set_shader_parameter("strength", value), initial, 0.0, duration).set_delay(delay)


func _particles(parent: Node3D, point: Vector3, count: int, lifetime: float, speed: float, spread: float,
		pull: Vector3, tint: Color, shape: int, burst: bool = true) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.position = point
	particles.local_coords = false
	particles.amount = count
	particles.lifetime = lifetime
	particles.one_shot = burst
	particles.explosiveness = 0.78 if burst else 0.0
	particles.emitting = false
	particles.direction = Vector3.UP
	particles.spread = spread
	particles.gravity = pull
	particles.initial_velocity_min = speed * 0.37
	particles.initial_velocity_max = speed
	particles.scale_amount_min = 0.21 if shape == 0 else 0.40
	particles.scale_amount_max = 0.87 if shape == 0 else 1.35
	var fade := Gradient.new()
	fade.colors = PackedColorArray([PEARL, Color.WHITE, Color(0.76, 0.71, 0.68, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.27, 1.0])
	particles.color_ramp = fade
	var texture := QuadMesh.new()
	texture.size = Vector2.ONE * (0.51 if shape == 0 else 0.82)
	texture.material = _sprite_material(tint, shape, 0.89)
	particles.mesh = texture
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	particles.emitting = true
	return particles


func _sprite_material(color: Color, shape: int, strength: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SPRITE
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("shape", shape)
	material.set_shader_parameter("strength", strength)
	return material


func _expire(effect: Node3D, seconds: float) -> void:
	var timer := create_tween()
	timer.tween_interval(seconds)
	timer.tween_callback(effect.queue_free)
