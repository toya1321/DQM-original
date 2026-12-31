extends RefCounted

const LOCOMOTION := preload("res://assets/animations/hero_locomotion.tres")
const WALK_CLIP := &"walk"
const RUN_CLIP := &"run"
const WALK_CYCLES_PER_SECOND := 1.60
const RUN_CYCLES_PER_SECOND := 2.12
const RUN_PHASE_OFFSET := -0.08
const FINGERS := ["indexfinger", "middlefinger", "ringfinger", "littlefinger"]

const BONES := [
	"Waist", "Head", "Lumbar1", "Lumbar2",
	"LBicep", "RBicep", "LForearm", "RForearm", "LHand", "RHand",
	"LThigh", "RThigh", "LShin", "RShin", "LFootBone1", "RFootBone1",
]
const MARTINA_BONES := {
	"Waist": "Hips", "Lumbar1": "Spine01", "Lumbar2": "Spine02",
	"LBicep": "L_Arm", "RBicep": "R_Arm",
	"LForearm": "L_ForeArm", "RForearm": "R_ForeArm",
	"LHand": "L_Hand", "RHand": "R_Hand",
	"LThigh": "L_UpLeg", "RThigh": "R_UpLeg",
	"LShin": "L_Leg", "RShin": "R_Leg",
	"LFootBone1": "L_Foot", "RFootBone1": "R_Foot",
}

var _rig: Skeleton3D
var _bone_ids: Dictionary[String, int] = {}
var _local_rest: Dictionary[String, Quaternion] = {}
var _global_rest: Dictionary[String, Quaternion] = {}
var _hips: Vector3
var _pose_scale := 1.0
var _feet := PackedInt32Array()
var _neutral_foot_height := 0.0
var _gait_phase := 0.0
var _gait_tracks: Dictionary[int, int] = {}
var _finger_axes: Dictionary[int, Vector3] = {}
var _finger_rest: Dictionary[int, Quaternion] = {}
var _finger_curl := 0.0
var _hips_track: int
var _time := 0.0
var _action := "idle"
var _native_player: AnimationPlayer
var _native_tracks: Dictionary[String, PackedInt32Array] = {}
var _native_joints := PackedInt32Array()
var _native_extra_joints := PackedInt32Array()


func _init(rig: Skeleton3D, native_player: AnimationPlayer = null) -> void:
	_rig = rig
	_native_player = native_player
	for name in BONES:
		var rig_name: String = MARTINA_BONES.get(name, name) if _native_player else name
		var index := rig.find_bone(rig_name)
		_bone_ids[name] = index
		_local_rest[name] = rig.get_bone_rest(index).basis.get_rotation_quaternion()
		_global_rest[name] = rig.get_bone_global_rest(index).basis.get_rotation_quaternion()
	if _native_player:
		_bind_native_clips()
	else:
		var reference := LOCOMOTION.get_animation(WALK_CLIP)
		for track in reference.get_track_count():
			var path := reference.track_get_path(track)
			if reference.track_get_type(track) == Animation.TYPE_POSITION_3D:
				_hips_track = track
			else:
				var name := String(path.get_subname(0))
				if name not in ["Head", "LBicep", "RBicep", "LForearm", "RForearm", "LHand", "RHand"]:
					_gait_tracks[track] = _bone_ids[name]
	_hips = rig.get_bone_rest(_bone_ids["Waist"]).origin
	_pose_scale = _hips.length() / 6.86
	_feet.append(_bone_ids["LFootBone1"])
	_feet.append(_bone_ids["RFootBone1"])
	for name in ["j_toe_L", "j_toe_R"]:
		var joint := rig.find_bone(name)
		if joint >= 0:
			_feet.append(joint)
	for side in ["L", "R"]:
		var axis := Vector3.BACK if side == "R" else Vector3.FORWARD
		for finger in FINGERS:
			for segment in ["a", "b"]:
				var joint := rig.find_bone("j_%s_%s_%s" % [finger, segment, side])
				if joint >= 0:
					var rest := rig.get_bone_global_rest(joint).basis.get_rotation_quaternion()
					_finger_axes[joint] = rest.inverse() * axis
					_finger_rest[joint] = rig.get_bone_rest(joint).basis.get_rotation_quaternion()
	advance("idle", 1.0, 0.0)
	_neutral_foot_height = _lowest_foot()


func advance(action: String, speed: float, delta: float, jump_phase := 0.0, jump_stride := 0.0) -> void:
	if action != _action:
		_action = action
		_time = 0.0
	_time += delta
	var blend := 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 24.0)
	if _native_tracks.has(action):
		_apply_native_motion(action, speed, delta, blend)
		return
	if action == "walk" or action == "run":
		_apply_locomotion(action == "run", speed, delta, blend)
		return
	if _native_player:
		for bone in _native_joints:
			var rest := _rig.get_bone_rest(bone)
			if bone != _bone_ids["Waist"]:
				_rig.set_bone_pose_position(bone, _rig.get_bone_pose_position(bone).lerp(rest.origin, blend))
			_rig.set_bone_pose_scale(bone, _rig.get_bone_pose_scale(bone).lerp(rest.basis.get_scale(), blend))
		for bone in _native_extra_joints:
			_blend_rotation(bone, _rig.get_bone_rest(bone).basis.get_rotation_quaternion(), blend)
	_pose_fingers(0.0, blend)
	var arm_drop := 1.43
	var lean := 0.0
	var bob := sin(_time * 3.5) * 0.075
	var shoulder_pitch := Vector2(-0.035, -0.02)
	var elbow_flex := Vector2(0.09, 0.10)
	var thigh := Vector2(-0.04, 0.025)
	var knee := Vector2(0.07, 0.04)
	var plant_feet := false
	match action:
		"climb", "climb_down":
			var phase := sin(_time * 10.2 * (1.0 if action == "climb" else -1.0))
			arm_drop = 0.77
			lean = 0.17
			bob = 0.15 + absf(phase) * 0.13
			shoulder_pitch = Vector2(-1.6, -1.6) + Vector2(-phase, phase) * 0.46
			elbow_flex = Vector2(0.49, 0.49) + Vector2(phase, -phase) * 0.21
			thigh = Vector2(-0.39, -0.39) + Vector2(phase, -phase) * 0.32
			knee = Vector2(0.47, 0.47) + Vector2(-phase, phase) * 0.29
		"battle_ready", "battle_signal":
			_apply_battle_stance(blend, action == "battle_signal")
			return
		"jump_prepare":
			plant_feet = true
			var bend := smoothstep(0.0, 0.88, jump_phase)
			bob = 0.0
			thigh = Vector2(-0.76, -0.60) * bend
			knee = Vector2(1.38, 1.18) * bend
			lean = 0.36 * bend
			shoulder_pitch = Vector2(0.69, 0.59) * bend
			elbow_flex += Vector2(0.19, 0.22) * bend
		"jump_air":
			var windup := 1.0 - smoothstep(0.0, 0.16, jump_phase)
			var drive := smoothstep(0.0, 0.13, jump_phase) * (1.0 - smoothstep(0.32, 0.77, jump_phase))
			var tuck := smoothstep(0.12, 0.44, jump_phase) * (1.0 - smoothstep(0.58, 0.96, jump_phase))
			var brace := smoothstep(0.64, 1.0, jump_phase)
			bob = 0.0
			thigh = Vector2(-0.13, -0.05) + Vector2(-0.63, -0.55) * windup + Vector2(-1.03, -0.50 + 0.28 * jump_stride) * tuck
			knee = Vector2(0.18, 0.17) + Vector2(1.20, 1.01) * windup + Vector2(1.00, 1.24) * tuck
			lean = 0.36 * windup - 0.11 * drive + 0.16 * tuck + 0.18 * brace
			arm_drop = 1.43 - 0.33 * drive - 0.26 * brace
			shoulder_pitch = Vector2(0.69, 0.59) * windup - Vector2(1.53, 1.22) * drive - Vector2(0.31, 0.40) * brace
			elbow_flex += Vector2(0.51, 0.64) * drive + Vector2(0.21, 0.16) * brace
		"jump_land":
			plant_feet = true
			var bend := smoothstep(0.0, 0.24, jump_phase) * (1.0 - smoothstep(0.25, 1.0, jump_phase))
			var brace := 1.0 - smoothstep(0.0, 0.78, jump_phase)
			bob = 0.0
			thigh = Vector2(-0.13, -0.05) * brace + Vector2(-0.72, -0.61) * bend
			knee = Vector2(0.18, 0.17) * brace + Vector2(1.24, 1.12) * bend
			lean = 0.18 * brace + 0.30 * bend
			arm_drop -= 0.26 * brace
			shoulder_pitch = -Vector2(0.31, 0.40) * brace + Vector2(0.30, 0.26) * bend
			elbow_flex += Vector2(0.37, 0.32) * bend
	var waist := _bone_ids["Waist"]
	var hips := _rig.get_bone_pose_position(waist).lerp(_hips + Vector3.UP * bob * _pose_scale, blend)
	_rig.set_bone_pose_position(waist, hips)
	_rotate("Waist", Vector3(lean, 0, 0), blend)
	_rotate("Head", Vector3(-lean * 0.65, 0, 0), blend)
	for name in ["Lumbar1", "Lumbar2", "LHand", "RHand"]:
		_rotate(name, Vector3.ZERO, blend)
	_rotate("LBicep", Vector3(shoulder_pitch.x, 0.0, -arm_drop), blend)
	_rotate("RBicep", Vector3(shoulder_pitch.y, 0.0, arm_drop), blend)
	_rotate("LForearm", Vector3(0.0, -elbow_flex.x, 0.0), blend)
	_rotate("RForearm", Vector3(0.0, elbow_flex.y, 0.0), blend)
	_rotate("LThigh", Vector3(thigh.x, 0.0, 0.0), blend)
	_rotate("RThigh", Vector3(thigh.y, 0.0, 0.0), blend)
	_rotate("LShin", Vector3(knee.x, 0.0, 0.0), blend)
	_rotate("RShin", Vector3(knee.y, 0.0, 0.0), blend)
	_rotate("LFootBone1", Vector3(-(thigh.x + knee.x) * 0.67, 0.0, 0.0), blend)
	_rotate("RFootBone1", Vector3(-(thigh.y + knee.y) * 0.67, 0.0, 0.0), blend)
	if plant_feet:
		_rig.set_bone_pose_position(waist, hips + Vector3.UP * (_neutral_foot_height - _lowest_foot()))


func _lowest_foot() -> float:
	_rig.force_update_all_bone_transforms()
	var floor := INF
	for joint in _feet:
		floor = minf(floor, _rig.get_bone_global_pose(joint).origin.y)
	return floor


func _bind_native_clips() -> void:
	var scripted_joints := _bone_ids.values()
	for name: String in ["idle", "walk", "run"]:
		var clip := _native_player.get_animation(name)
		var joints := PackedInt32Array()
		for track in clip.get_track_count():
			var bone_name := String(clip.track_get_path(track).get_subname(0))
			var joint := _rig.find_bone(bone_name)
			joints.append(joint)
			if joint >= 0 and joint not in _native_joints:
				_native_joints.append(joint)
				if joint not in scripted_joints:
					_native_extra_joints.append(joint)
		_native_tracks[name] = joints


func _apply_native_motion(action: String, speed: float, delta: float, blend: float) -> void:
	var clip := _native_player.get_animation(action)
	var time := fposmod(_time, clip.length)
	if action != "idle":
		var cadence := RUN_CYCLES_PER_SECOND if action == "run" else WALK_CYCLES_PER_SECOND
		_gait_phase = fposmod(_gait_phase + delta * speed * cadence, 1.0)
		time = _gait_phase * clip.length
	var joints: PackedInt32Array = _native_tracks[action]
	for track in joints.size():
		var bone := joints[track]
		if bone < 0:
			continue
		match clip.track_get_type(track):
			Animation.TYPE_ROTATION_3D:
				_blend_rotation(bone, clip.rotation_track_interpolate(track, time), blend)
			Animation.TYPE_POSITION_3D:
				var target := clip.position_track_interpolate(track, time)
				_rig.set_bone_pose_position(bone, _rig.get_bone_pose_position(bone).lerp(target, blend))
			Animation.TYPE_SCALE_3D:
				var target := clip.scale_track_interpolate(track, time)
				_rig.set_bone_pose_scale(bone, _rig.get_bone_pose_scale(bone).lerp(target, blend))


func _apply_locomotion(running: bool, speed: float, delta: float, blend: float) -> void:
	var clip := LOCOMOTION.get_animation(RUN_CLIP if running else WALK_CLIP)
	var cadence := RUN_CYCLES_PER_SECOND if running else WALK_CYCLES_PER_SECOND
	_gait_phase = fposmod(_gait_phase + delta * speed * cadence, 1.0)
	# Align the passing foot when switching between the walk and jog.
	var phase := fposmod(_gait_phase + (RUN_PHASE_OFFSET if running else 0.0), 1.0)
	var time := phase * clip.length
	for track in _gait_tracks:
		var bone := _gait_tracks[track]
		var reference := _rig.get_bone_rest(bone).basis.get_rotation_quaternion()
		var rotation := clip.rotation_track_interpolate(track, time)
		var sway := 0.79 if running else 0.73
		if bone in [_bone_ids["Waist"], _bone_ids["Lumbar1"], _bone_ids["Lumbar2"]]:
			sway = 0.54 if running else 0.44
		_blend_rotation(bone, reference.slerp(rotation, sway), blend)

	var waist := _bone_ids["Waist"]
	var position := clip.position_track_interpolate(_hips_track, time)
	position = _hips.lerp(position, 0.73)
	_rig.set_bone_pose_position(waist, _rig.get_bone_pose_position(waist).lerp(position, blend))

	# The walk and run clips reach their forward step at different phases.
	var arm_cycle := (phase + (0.31 if running else 0.22)) * TAU
	if running:
		_apply_run_arm("L", -1.0, arm_cycle, blend)
		_apply_run_arm("R", 1.0, arm_cycle + PI, blend)
	else:
		_apply_walk_arm("L", -1.0, arm_cycle, blend)
		_apply_walk_arm("R", 1.0, arm_cycle + PI, blend)
	_pose_fingers(0.67 if running else 0.20, blend)

	_rig.force_update_all_bone_transforms()
	var look := Quaternion.from_euler(Vector3(-0.025 if running else -0.04, sin(phase * TAU) * 0.035, 0.0))
	_set_global_rotation(_bone_ids["Head"], look * _global_rest["Head"], 1.0)


func _apply_walk_arm(side: String, sign: float, cycle: float, blend: float) -> void:
	var swing := sin(cycle)
	var upper_pitch := 0.015 + 0.23 * swing
	var elbow_bend := 0.22 - 0.08 * swing
	var arm_at_side := Quaternion(Vector3.BACK, 1.52 * sign)
	var upper := Quaternion(Vector3.RIGHT, upper_pitch) * arm_at_side
	var forearm := Quaternion(Vector3.RIGHT, upper_pitch - elbow_bend) * arm_at_side
	var wrist_follow := sin(cycle - 0.6) * 0.11
	var wrist_inward := Quaternion(Vector3.BACK, 0.09 * sign)
	var wrist := Quaternion(Vector3.RIGHT, wrist_follow) * wrist_inward * forearm

	_orient_gait_joint(side + "Bicep", upper, blend)
	_orient_gait_joint(side + "Forearm", forearm, blend)
	_orient_gait_joint(side + "Hand", wrist, blend)


func _apply_run_arm(side: String, sign: float, cycle: float, blend: float) -> void:
	# Elbows stay bent and close to the body; the arms pump forward and back.
	var swing := sin(cycle)
	var upper_pitch := 0.12 + 0.72 * swing
	var elbow_bend := 1.40 - 0.20 * swing
	var arm_at_side := Quaternion(Vector3.BACK, 1.40 * sign)
	var upper := Quaternion(Vector3.RIGHT, upper_pitch) * arm_at_side
	var forearm := Quaternion(Vector3.RIGHT, upper_pitch - elbow_bend) * arm_at_side

	_orient_gait_joint(side + "Bicep", upper, blend)
	_orient_gait_joint(side + "Forearm", forearm, blend)
	_orient_gait_joint(side + "Hand", forearm, blend)


func _orient_gait_joint(name: String, rotation: Quaternion, blend: float) -> void:
	_set_global_rotation(_bone_ids[name], rotation * _global_rest[name], blend)


func _pose_fingers(target_curl: float, blend: float) -> void:
	if target_curl == 0.0 and _finger_curl == 0.0:
		return
	_finger_curl = lerpf(_finger_curl, target_curl, blend)
	if _finger_curl < 0.001:
		_finger_curl = 0.0
	for joint in _finger_axes:
		var curl := Quaternion(_finger_axes[joint], _finger_curl)
		_rig.set_bone_pose_rotation(joint, _finger_rest[joint] * curl)


func _apply_battle_stance(blend: float, signaling: bool) -> void:
	var breathing := sin(_time * TAU * 0.41)
	var gesture := 0.0
	if signaling:
		gesture = smoothstep(0.0, 0.18, _time) * (1.0 - smoothstep(0.35, 0.75, _time))
	var waist := _bone_ids["Waist"]
	var centered := _hips + Vector3(-0.086, 0.0, 0.018) * _hips.length()
	var hips := _rig.get_bone_pose_position(waist).lerp(centered, blend)
	_rig.set_bone_pose_position(waist, hips)
	_rotate("Waist", Vector3(0.012, -0.12, 0.085), blend)
	_rotate("Lumbar1", Vector3(-0.055, 0.065, -0.078), blend)
	_rotate("Lumbar2", Vector3(0.022 + breathing * 0.018, 0.055 + gesture * 0.11, -0.028), blend)
	_rotate("LThigh", Vector3(-0.14, 0.0, 0.135), blend)
	_rotate("RThigh", Vector3(0.043, 0.0, -0.1), blend)
	_rotate("LShin", Vector3(0.21, 0.0, 0.0), blend)
	_rotate("RShin", Vector3(0.08, 0.0, 0.0), blend)
	_rotate("LFootBone1", Vector3(-0.1, 0.08, -0.12), blend)
	_rotate("RFootBone1", Vector3(-0.13, -0.05, 0.025), blend)
	_rotate("LBicep", Vector3(-0.12 - gesture * 1.26, 0.0, -1.40 + gesture * 0.29), blend)
	_rotate("LForearm", Vector3(-0.10 - gesture * 0.26, -0.07, 0.0), blend)
	_rotate("LHand", Vector3.ZERO, blend)
	_rig.set_bone_pose_position(waist, hips + Vector3.UP * (_neutral_foot_height - _lowest_foot()))
	_rig.force_update_all_bone_transforms()
	var size := _hips.length()
	var hip := _rig.get_bone_global_pose(waist).origin
	_aim_joint("RBicep", "RForearm", hip + Vector3(-0.42, 0.17, -0.035) * size, blend)
	_aim_joint("RForearm", "RHand", hip + Vector3(-0.135, 0.045, 0.07) * size, blend)
	_rotate("RHand", Vector3(0.08, -0.09, 0.0), blend)
	var look := Quaternion.from_euler(Vector3(-0.035, 0.06 + breathing * 0.024, 0.065))
	_set_global_rotation(_bone_ids["Head"], look * _global_rest["Head"], blend)


func _aim_joint(name: String, endpoint: String, target: Vector3, blend: float) -> void:
	_rig.force_update_all_bone_transforms()
	var index := _bone_ids[name]
	var pose := _rig.get_bone_global_pose(index)
	var current := _rig.get_bone_global_pose(_bone_ids[endpoint]).origin - pose.origin
	var desired := target - pose.origin
	var correction := Quaternion(current.normalized(), desired.normalized())
	_set_global_rotation(index, correction * pose.basis.get_rotation_quaternion(), blend)


func _set_global_rotation(index: int, rotation: Quaternion, blend: float) -> void:
	var parent := _rig.get_bone_parent(index)
	var basis := _rig.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	_blend_rotation(index, basis.inverse() * rotation, blend)


func _rotate(name: String, angles: Vector3, blend: float) -> void:
	# Convert the desired rotation from the model's axes into the bone's rest axes.
	var world_axes := _global_rest[name]
	var change := world_axes.inverse() * Quaternion.from_euler(angles) * world_axes
	_blend_rotation(_bone_ids[name], _local_rest[name] * change, blend)


func _blend_rotation(index: int, rotation: Quaternion, blend: float) -> void:
	var pose := _rig.get_bone_pose_rotation(index).slerp(rotation.normalized(), blend).normalized()
	_rig.set_bone_pose_rotation(index, pose)
