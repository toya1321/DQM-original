extends Node3D

const HeroMotion := preload("res://scripts/trail/hero_motion.gd")
const TRAVELER_HEIGHT := 1.65
const MARTINA_MODEL := "res://assets/hero_local/martina.glb"

const MODELS := {
	"slime": preload("res://assets/slime_local/m000_00_animated.glb"),
	"prisunyan": preload("res://assets/prisunyan_local/m040_00.glb"),
	"traveler": preload("res://assets/hero_local/seraphi.glb"),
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
const SMALL_MONSTER_SIZE_MULTIPLIER := 0.55
const SLIME_ATTACK_SPEED := 2.4
const SLIME_CLIPS := {
	"idle": "m000_00", "walk": "m000_01", "run": "m000_01",
	"attack": "m000_08", "scout_attack": "m000_08",
	"chant": "m000_10", "cast_fire": "m000_09", "cast_heal": "m000_06",
	"showcase": "m000_09",
	"jump": "m000_00_jump", "scout_accept": "m000_00_jump", "scout_refuse": "m000_12",
	"hit": "m000_07", "fall": "m000_12",
}
const SLIME_PLAYBACK_SPEED := {"run": 1.36, "attack": SLIME_ATTACK_SPEED, "scout_attack": SLIME_ATTACK_SPEED, "cast_heal": 1.48}
const PRISUNYAN_CLIPS := {
	"idle": "m040_00", "walk": "m040_02", "run": "m040_01",
	"attack": "m040_08", "scout_attack": "m040_08",
	"chant": "m040_10", "scout_accept": "m040_00_jump", "scout_refuse": "m040_12",
	"showcase": "m040_09",
	"hit": "m040_07", "fall": "m040_12",
}
const PRISUNYAN_PLAYBACK_SPEED := {"run": 1.32, "attack": 2.3, "scout_attack": 2.3, "scout_accept": 1.6}

var model: Node3D
var animator: AnimationPlayer
var action := ""
var height := 1.0
var body_radius := 0.5
var airborne := false
var attack_motion_time := 0.23
var attack_contact_time := 0.13
var _clips: Dictionary = {}
var _playback_speed: Dictionary = {}
var _hero_motion: HeroMotion
var _hero_speed := 1.0
var _jump_phase := 0.0
var _jump_stride := 0.0
var _slime := false
var _battle_pose := ""
var _pose_time := 0.0
var _model_rest_scale := Vector3.ONE
var _model_rest_rotation := Vector3.ZERO


func _ready() -> void:
	set_process(false)



func configure(id: String, size: float) -> void:
	var reference: PackedScene = MODELS.get(id, MODELS["sprout"])
	var martina: PackedScene
	if id == "traveler" and ResourceLoader.exists(MARTINA_MODEL):
		martina = load(MARTINA_MODEL) as PackedScene
		if martina:
			reference = martina
	model = reference.instantiate()
	add_child(model)
	airborne = id in AIRBORNE
	_slime = id == "slime"
	if id in ["slime", "prisunyan"]:
		size *= SMALL_MONSTER_SIZE_MULTIPLIER
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		_tone_model(mesh, id)
	var span := _bounds(model, Transform3D.IDENTITY)
	var scale_ratio := size / maxf(span.size.y, 0.01)
	if airborne:
		scale_ratio = size / maxf(span.size.x, span.size.z)
	model.scale = Vector3.ONE * scale_ratio
	_model_rest_scale = model.scale
	_model_rest_rotation = model.rotation
	model.position.y = -span.position.y * scale_ratio + (0.50 if airborne else 0.02)
	height = span.size.y * scale_ratio + (0.50 if airborne else 0.0)
	body_radius = maxf(span.size.x, span.size.z) * scale_ratio * 0.5
	if id == "traveler":
		var rig := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_hero_motion = HeroMotion.new(rig, _find_animation_player(model) if martina else null)
		play("idle")
		set_process(true)
		return
	animator = _find_animation_player(model)
	if not animator:
		return
	if _slime:
		_register(SLIME_CLIPS)
		_playback_speed = SLIME_PLAYBACK_SPEED
	elif id == "prisunyan":
		_register(PRISUNYAN_CLIPS)
		_playback_speed = PRISUNYAN_PLAYBACK_SPEED
	elif id in AIRBORNE:
		_register({"idle": "Wasp_Flying", "walk": "Wasp_Flying", "run": "Wasp_Flying", "attack": "Wasp_Attack", "fall": "Wasp_Death"})
	elif id in ["sprout", "pebble", "nacre"]:
		_register({"idle": "Frog_Idle", "walk": "Frog_Jump", "run": "Frog_Jump", "attack": "Frog_Attack", "fall": "Frog_Death"})
	else:
		_register({"idle": "Idle", "walk": "Walk", "run": "Gallop", "attack": "Attack", "hit": "Idle_HitReact_Left", "fall": "Death"})
	if _playback_speed.has("attack") and _clips.has("attack"):
		attack_motion_time = animator.get_animation(_clips["attack"]).length / float(_playback_speed["attack"])
		attack_contact_time = attack_motion_time * 0.55
	play("idle")


func melee_standoff(target_radius: float, default_distance: float) -> float:
	# Leave enough room for the compact forward lunge to close the gap on impact.
	return maxf(0.52, body_radius + target_radius + 0.09) if _slime else default_distance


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
			if clip == target or clip == target + "_loop" or clip.ends_with("|" + target) or clip.ends_with("_" + target):
				_clips[key] = clip
				if key in LOOP:
					animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				break


func _process(delta: float) -> void:
	if _hero_motion:
		_hero_motion.advance(action, _hero_speed, delta, _jump_phase, _jump_stride)
	elif not _battle_pose.is_empty():
		_pose_time += delta
		_update_battle_pose()


func set_battle_pose(pose: String) -> void:
	if _battle_pose == pose or _hero_motion:
		return
	_battle_pose = pose
	_pose_time = 0.0
	set_process(not pose.is_empty())
	_update_battle_pose()


func _update_battle_pose() -> void:
	model.scale = _model_rest_scale
	model.rotation = _model_rest_rotation
	if action != "idle" or not animator:
		return
	var weight := minf(_pose_time * 9.0, 1.0)
	match _battle_pose:
		"sleep":
			var breath := 0.74 + sin(_pose_time * 3.0) * 0.026
			model.scale *= Vector3(lerpf(1.0, 1.10, weight), lerpf(1.0, breath, weight), 1.0)
			animator.speed_scale = 0.38
		"paralyze":
			model.rotation.z += sin(_pose_time * 32.0) * 0.060 * weight
			animator.speed_scale = 0.08
		"confuse":
			model.rotation.z += sin(_pose_time * 8.0) * 0.16 * weight
			model.rotation.y += sin(_pose_time * 6.0) * 0.22 * weight
			animator.speed_scale = 1.15
		"rest":
			model.rotation.x += sin(_pose_time * 8.0) * 0.11 * weight
			animator.speed_scale = 0.48
		_:
			animator.speed_scale = 1.0


func play(next: String, speed := 1.0) -> void:
	if _hero_motion:
		action = next
		_hero_speed = speed
		return
	speed *= float(_playback_speed.get(next, 1.0))
	if next == action and animator and animator.is_playing():
		animator.speed_scale = speed
		return
	action = next
	if not animator:
		return
	var fallback := "attack" if next == "scout_attack" else "idle"
	var clip: String = _clips.get(next, _clips.get(fallback, ""))
	if clip.is_empty():
		return
	if animator.current_animation != clip or not animator.is_playing():
		animator.play(clip, 0.07 if _slime else 0.12)
	animator.speed_scale = speed


func play_jump(next: String, phase: float, stride: float) -> void:
	action = next
	_jump_phase = phase
	_jump_stride = stride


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
