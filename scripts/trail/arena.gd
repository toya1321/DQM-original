extends Node3D

const Landscape := preload("res://scripts/trail/landscape.gd")
const Actor := preload("res://scripts/trail/actor.gd")

var stage: Landscape
var fighters: Dictionary = {}
var enemy: Actor
var target_camera := Vector3(3.75, 2.78, 4.78)
var target_look := Vector3(-0.15, 1.02, -1.55)
var current_look := Vector3(-0.15, 1.02, -1.55)
var rush: Tween


func prepare(species: String, party: Array[String]) -> void:
	stage = Landscape.new()
	add_child(stage)
	stage.build(true)
	stage.camera.fov = 37
	stage.camera.position = target_camera + Vector3(0.85, 0.10, 0.38)
	stage.camera.look_at(target_look)
	enemy = Actor.new()
	add_child(enemy)
	enemy.configure(species, 2.38 if species == "cinder" else 1.68)
	enemy.position = stage.locate(Vector2(1.75, -3.75))
	enemy.face(Vector3(-0.25, 0, 1))
	for index in party.size():
		var actor := Actor.new()
		add_child(actor)
		actor.configure(party[index], 1.34)
		actor.position = stage.locate(Vector2(-2.75 + index * 1.22, -0.25 + index * 0.33))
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
		var from: Actor = enemy if bool(event.get("counter", false)) else fighters.get(event["from"])
		var to: Actor = fighters.get(event["from"]) if bool(event.get("counter", false)) else enemy
		if not from or not to:
			continue
		await _strike(from, to, event)
	target_camera = Vector3(3.75, 2.78, 4.78)
	target_look = Vector3(-0.15, 1.02, -1.55)


func _strike(from: Actor, to: Actor, event: Dictionary) -> void:
	var charge := to.position - from.position
	charge.y = 0
	var rest := from.position
	var is_skill: bool = event.get("skill", false)
	from.face(charge)
	from.play("attack")
	target_camera = Vector3(3.50, 2.60, 4.2)
	target_look = (rest + to.position) * 0.5 + Vector3.UP * 0.93
	rush = create_tween()
	rush.tween_property(from, "position", rest + charge.normalized() * (0.85 if is_skill else 0.48), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rush.tween_callback(_impact.bind(to, int(event["damage"]), is_skill))
	rush.tween_property(from, "position", rest, 0.23).set_trans(Tween.TRANS_SINE)
	await rush.finished
	from.play("idle")
	if bool(event.get("down", false)):
		to.play("fall")
		var settle := create_tween()
		settle.tween_property(to, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	elif to.action == "hit":
		to.play("idle")


func _impact(target: Actor, damage: int, skill: bool) -> void:
	target.play("hit")
	var floating := Label3D.new()
	floating.text = str(damage)
	floating.font_size = 66
	floating.outline_size = 16
	floating.modulate = Color("#ffda85") if skill else Color("#fff1d6")
	floating.outline_modulate = Color("#673522")
	floating.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	floating.pixel_size = 0.009
	floating.no_depth_test = true
	add_child(floating)
	floating.position = target.position + Vector3.UP * (target.height + 0.25)
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = 15 if skill else 9
	sparks.lifetime = 0.32
	sparks.explosiveness = 1.0
	sparks.spread = 180
	sparks.gravity = Vector3(0, -1.5, 0)
	sparks.initial_velocity_min = 1.4
	sparks.initial_velocity_max = 3.4
	sparks.scale_amount_min = 0.06
	sparks.scale_amount_max = 0.16
	var shard := BoxMesh.new()
	shard.size = Vector3.ONE
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#ffc367") if skill else Color("#fff1a2")
	shard.material = glow
	sparks.mesh = shard
	add_child(sparks)
	sparks.position = target.position + Vector3.UP * target.height * 0.60
	sparks.emitting = true
	var fade := create_tween().set_parallel()
	fade.tween_property(floating, "position:y", floating.position.y + 0.78, 0.54)
	fade.tween_property(floating, "modulate:a", 0.0, 0.27).set_delay(0.31)
	fade.chain().tween_callback(floating.queue_free)
	sparks.finished.connect(sparks.queue_free)
