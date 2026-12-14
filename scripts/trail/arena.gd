extends Node3D

signal cue_requested(id: String)

const Landscape := preload("res://scripts/trail/landscape.gd")
const Actor := preload("res://scripts/trail/actor.gd")

const HOME_CAMERA := Vector3(0.95, 5.22, 7.96)
const HOME_LOOK := Vector3(0.0, 0.92, -1.72)
const ENEMY_POSITION := Vector2(0.40, -4.55)

var stage: Landscape
var fighters: Dictionary = {}
var enemy: Actor
var target_camera := HOME_CAMERA
var target_look := HOME_LOOK
var current_look := HOME_LOOK
var rush: Tween


func prepare(species: String, party: Array[String]) -> void:
	stage = Landscape.new()
	add_child(stage)
	stage.build(true)
	stage.camera.fov = 41
	stage.camera.position = target_camera + Vector3(0.42, 0.44, 0.85)
	stage.camera.look_at(target_look)
	enemy = Actor.new()
	add_child(enemy)
	enemy.configure(species, 2.64 if species == "cinder" else 1.96)
	enemy.position = stage.locate(ENEMY_POSITION)
	enemy.face(Vector3.BACK)
	for index in party.size():
		var actor := Actor.new()
		add_child(actor)
		actor.configure(party[index], 1.13)
		var spacing := (index - float(party.size() - 1) / 2.0) * 1.82
		actor.position = stage.locate(Vector2(spacing, 1.24 - absf(spacing) * 0.14))
		actor.face(enemy.position - actor.position)
		fighters[party[index]] = actor


func _process(delta: float) -> void:
	if not stage or not is_visible_in_tree():
		return
	var weight := 1.0 - exp(-delta * 4.8)
	stage.camera.position = stage.camera.position.lerp(target_camera, weight)
	current_look = current_look.lerp(target_look, weight)
	stage.camera.look_at(current_look)


func present_turn(events: Array[Dictionary]) -> void:
	for event in events:
		var counter: bool = event.get("counter", false)
		var spell: String = event.get("spell", "")
		var from: Actor = enemy if counter else fighters.get(event["from"])
		var to: Actor = fighters.get(event.get("to", event["from"])) if counter or spell == "hoimi" else enemy
		if not from or not to:
			continue
		match spell:
			"hoimi":
				await _heal(from, to, event["amount"])
			"mera":
				await _cast_fire(from, to, event["damage"])
				_resolve_reaction(to, event.get("down", false))
			_:
				await _strike(from, to, event)
				_resolve_reaction(to, event.get("down", false))
	target_camera = HOME_CAMERA
	target_look = HOME_LOOK


func _strike(from: Actor, to: Actor, event: Dictionary) -> void:
	var charge := to.position - from.position
	charge.y = 0
	var rest := from.position
	var is_skill: bool = event.get("skill", false)
	from.face(charge)
	var distance := maxf(0.0, charge.length() - (2.45 if is_skill else 1.28))
	var step := rest + charge.normalized() * distance
	step.y = stage.floor_height(Vector2(step.x, step.z))
	if distance > 0.2:
		from.play("run", 1.1)
	var midpoint := (step + to.position) * 0.5
	var side := -1.0 if rest.x <= 0.0 else 1.0
	target_camera = midpoint + Vector3(3.25 * side, 2.78, 4.55)
	target_look = midpoint + Vector3.UP * 0.94
	rush = create_tween()
	rush.tween_property(from, "position", step, 0.22).set_trans(Tween.TRANS_SINE)
	rush.tween_callback(from.play.bind("attack"))
	rush.tween_interval(0.13)
	rush.tween_callback(_impact.bind(to, int(event["damage"]), is_skill))
	rush.tween_interval(0.10)
	rush.tween_callback(from.play.bind("run"))
	rush.tween_property(from, "position", rest, 0.23).set_trans(Tween.TRANS_SINE)
	await rush.finished
	from.play("idle")


func _resolve_reaction(target: Actor, defeated: bool) -> void:
	if defeated:
		target.play("fall")
		var settle := create_tween()
		settle.tween_property(target, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	elif target.action == "hit":
		target.play("idle")


func _cast_fire(from: Actor, target: Actor, damage: int) -> void:
	from.face(target.position - from.position)
	from.play("attack")
	var launch := from.position + Vector3.UP * from.height * 0.75
	var hit_at := target.position + Vector3.UP * target.height * 0.62
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.24
	mesh.height = 0.48
	mesh.radial_segments = 10
	mesh.rings = 6
	ball.mesh = mesh
	ball.material_override = _glow(Color("#ff723d"))
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.position = launch
	ball.scale = Vector3.ONE * 0.12
	target_camera = target.position + Vector3(2.25, 2.40, 4.65)
	target_look = target.position + Vector3.UP * 0.97
	cue_requested.emit("fire")
	var animation := create_tween()
	animation.tween_property(ball, "scale", Vector3.ONE, 0.15)
	animation.tween_property(ball, "position", hit_at, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await animation.finished
	ball.queue_free()
	_impact(target, damage, true, true)
	await get_tree().create_timer(0.23).timeout
	from.play("idle")


func _heal(from: Actor, target: Actor, amount: int) -> void:
	from.face(target.position - from.position)
	from.play("attack")
	target_camera = target.position + Vector3(-2.10, 2.72, 3.95)
	target_look = target.position + Vector3.UP * 0.82
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.73
	mesh.outer_radius = 0.84
	mesh.rings = 10
	mesh.ring_segments = 24
	ring.mesh = mesh
	ring.material_override = _glow(Color("#76f1ae"))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.position = target.position + Vector3.UP * 0.05
	ring.scale = Vector3.ONE * 0.46
	cue_requested.emit("heal")
	_float_value(target, "+%d" % amount, Color("#b8ffd7"), Color("#265341"))
	_sparks(target, Color("#91f1c1"), 17, true)
	var animation := create_tween().set_parallel()
	animation.tween_property(ring, "scale", Vector3.ONE * 1.42, 0.43).set_trans(Tween.TRANS_SINE)
	animation.tween_property(ring, "position:y", target.position.y + target.height * 0.83, 0.43)
	await animation.finished
	ring.queue_free()
	from.play("idle")


func _impact(target: Actor, damage: int, skill: bool, fire := false) -> void:
	target.play("hit")
	cue_requested.emit("impact")
	_float_value(target, str(damage), Color("#ffda85") if skill else Color("#fff1d6"), Color("#673522"))
	var tint := Color("#ff7538") if fire else (Color("#ffc367") if skill else Color("#fff1a2"))
	_sparks(target, tint, 22 if fire else (15 if skill else 9), false)


func _float_value(target: Actor, value: String, tint: Color, outline: Color) -> void:
	var floating := Label3D.new()
	floating.text = value
	floating.font_size = 66
	floating.outline_size = 16
	floating.modulate = tint
	floating.outline_modulate = outline
	floating.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	floating.pixel_size = 0.009
	floating.no_depth_test = true
	add_child(floating)
	floating.position = target.position + Vector3.UP * (target.height + 0.25)
	var fade := create_tween().set_parallel()
	fade.tween_property(floating, "position:y", floating.position.y + 0.78, 0.54)
	fade.tween_property(floating, "modulate:a", 0.0, 0.27).set_delay(0.31)
	fade.chain().tween_callback(floating.queue_free)


func _glow(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	return material


func _sparks(target: Actor, tint: Color, count: int, rising: bool) -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = count
	sparks.lifetime = 0.32
	sparks.explosiveness = 1.0
	sparks.spread = 180
	sparks.gravity = Vector3(0, 2.6 if rising else -1.5, 0)
	sparks.initial_velocity_min = 1.4
	sparks.initial_velocity_max = 3.4
	sparks.scale_amount_min = 0.06
	sparks.scale_amount_max = 0.16
	var shard := BoxMesh.new()
	shard.size = Vector3.ONE
	shard.material = _glow(tint)
	sparks.mesh = shard
	add_child(sparks)
	sparks.position = target.position + Vector3.UP * target.height * 0.60
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
