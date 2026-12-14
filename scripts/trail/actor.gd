extends Node3D

const MODELS := {
	"traveler": preload("res://assets/3d/traveler.glb"),
	"sprout": preload("res://assets/3d/frog.glb"),
	"pebble": preload("res://assets/3d/frog.glb"),
	"ember": preload("res://assets/3d/fox.glb"),
	"lanternfin": preload("res://assets/3d/wasp.glb"),
	"reed": preload("res://assets/3d/wasp.glb"),
	"moth": preload("res://assets/3d/wasp.glb"),
	"nacre": preload("res://assets/3d/frog.glb"),
	"cinder": preload("res://assets/3d/wolf.glb"),
	"vault": preload("res://assets/3d/wolf.glb"),
	"veil": preload("res://assets/3d/wasp.glb"),
}
const AIRBORNE := ["lanternfin", "reed", "moth", "veil"]
const LOOP := ["idle", "walk", "run", "air"]

var model: Node3D
var animator: AnimationPlayer
var action := ""
var height := 1.0
var airborne := false
var _clips: Dictionary = {}


func configure(id: String, size: float) -> void:
	var reference: PackedScene = MODELS.get(id, MODELS["sprout"])
	model = reference.instantiate()
	add_child(model)
	airborne = id in AIRBORNE
	if id == "traveler":
		for mesh_name in ["Knife", "Knife_Offhand", "Throwable", "1H_Crossbow", "2H_Crossbow"]:
			var attachment := model.find_child(mesh_name, true, false) as Node3D
			if attachment:
				attachment.hide()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		_tone_model(mesh, id)
	var span := _bounds(model, Transform3D.IDENTITY)
	var scale_ratio := size / maxf(span.size.y, 0.01)
	if airborne:
		scale_ratio = size / maxf(span.size.x, span.size.z)
	model.scale = Vector3.ONE * scale_ratio
	model.position.y = -span.position.y * scale_ratio + (0.50 if airborne else 0.02)
	height = span.size.y * scale_ratio + (0.50 if airborne else 0.0)
	animator = _find_animation_player(model)
	if not animator:
		return
	if id == "traveler":
		_register({"idle": "Idle", "walk": "Walking_A", "run": "Running_A", "jump": "Jump_Start", "air": "Jump_Idle", "land": "Jump_Land", "attack": "Unarmed_Melee_Attack_Punch_A", "hit": "Hit_A"})
	elif id in AIRBORNE:
		_register({"idle": "Wasp_Flying", "walk": "Wasp_Flying", "run": "Wasp_Flying", "attack": "Wasp_Attack", "fall": "Wasp_Death"})
	elif id in ["sprout", "pebble", "nacre"]:
		_register({"idle": "Frog_Idle", "walk": "Frog_Jump", "run": "Frog_Jump", "attack": "Frog_Attack", "fall": "Frog_Death"})
	else:
		_register({"idle": "Idle", "walk": "Walk", "run": "Gallop", "attack": "Attack", "hit": "Idle_HitReact_Left", "fall": "Death"})
	play("idle")


func _find_animation_player(root: Node) -> AnimationPlayer:
	var matches := root.find_children("*", "AnimationPlayer", true, false)
	if not matches.is_empty():
		return matches[0] as AnimationPlayer
	return null


func _register(names: Dictionary) -> void:
	var clips := animator.get_animation_list()
	for key in names:
		var target: String = names[key]
		for clip in clips:
			if clip == target or clip.ends_with("|" + target) or clip.ends_with("_" + target):
				_clips[key] = clip
				if key in LOOP:
					animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				break


func play(next: String, speed := 1.0) -> void:
	if next == action and animator and animator.is_playing():
		animator.speed_scale = speed
		return
	action = next
	if not animator:
		return
	var clip: String = _clips.get(next, _clips.get("idle", ""))
	if clip.is_empty():
		return
	if animator.current_animation != clip or not animator.is_playing():
		animator.play(clip, 0.12)
	animator.speed_scale = speed


func face(direction: Vector3, weight := 1.0) -> void:
	if direction.length_squared() > 0.0001:
		var goal := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, goal, weight)


func _tone_model(mesh: MeshInstance3D, id: String) -> void:
	if id not in ["lanternfin", "reed", "moth", "pebble", "nacre", "vault", "veil"]:
		return
	var tint: Color = {
		"lanternfin": Color("#8be6c8"), "reed": Color("#f0cc76"), "moth": Color("#dfbdff"),
		"pebble": Color("#c79770"), "nacre": Color("#a1e8de"), "vault": Color("#a7d0b5"), "veil": Color("#b0c0ff"),
	}[id]
	for index in mesh.mesh.get_surface_count():
		var source := mesh.mesh.surface_get_material(index) as StandardMaterial3D
		if source:
			var material := source.duplicate() as StandardMaterial3D
			material.albedo_color = source.albedo_color.lerp(source.albedo_color * tint, 0.6)
			mesh.set_surface_override_material(index, material)


func _bounds(node: Node3D, parent_transform: Transform3D) -> AABB:
	var t := parent_transform * node.transform
	var result := AABB()
	if node is MeshInstance3D and node.visible and node.mesh:
		result = t * node.get_aabb()
	for child in node.get_children():
		if child is Node3D and child.visible:
			var area := _bounds(child, t)
			if area.has_volume():
				result = area if not result.has_volume() else result.merge(area)
	return result
