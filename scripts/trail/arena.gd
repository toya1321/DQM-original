extends Node3D

const DAMAGE_BURST := preload("res://assets/ui/damage_burst.png")

signal cue_requested(id: String)
signal spell_started(title: String)
signal scout_hit(chance: float, hit: int, total: int)

const Landscape := preload("res://scripts/trail/landscape.gd")
const Layout := preload("res://scripts/trail/field_layout.gd")
const SpellFX := preload("res://scripts/trail/spell_fx.gd")
const Actor := preload("res://scripts/trail/actor.gd")
const BattleEffects := preload("res://scripts/battle_effects.gd")
const StatusFX := preload("res://scripts/trail/status_fx.gd")
const MonsterTraining := preload("res://scripts/monster_training.gd")
const SCOUT_AURA := preload("res://scripts/trail/scout_aura.gdshader")
const SCOUT_FLASH := preload("res://scripts/trail/scout_flash.gdshader")

const HOME_FOV := 42.0
const MIN_ORBIT_PITCH := deg_to_rad(12.0)
const MAX_ORBIT_PITCH := deg_to_rad(82.0)
const HOME_CAMERA := Vector3(7.0, 11.2, 13.5)
const HOME_LOOK := Vector3(0.15, -0.45, 0.45)
const STANCE_CLEARANCE := 0.48 / Layout.PLANAR_SCALE
const LINE_CLEARANCE := 0.34 / Layout.PLANAR_SCALE

var stage: Landscape
var spell_fx: SpellFX
var camera: Camera3D
var home_camera := HOME_CAMERA
var home_look := HOME_LOOK
var _formation_eye := HOME_CAMERA
var fighters: Dictionary = {}
var foe_actors: Dictionary = {}
var _conditions: Dictionary = {}
var _status_fx: Dictionary = {}
var enemy: Actor
var traveler: Actor
var target_camera := HOME_CAMERA
var target_fov := HOME_FOV
var target_look := HOME_LOOK
var current_look := HOME_LOOK
var rush: Tween
var _scout_key_light: OmniLight3D
var _intro_party: Array[Actor] = []


func prepare(field: Landscape, at: Vector2, view_yaw: float, party: Array[String], party_hp: Dictionary, guardian: bool, records: Dictionary) -> void:
	stage = field
	var foe_ids := records.keys()
	var formation := _plan_formation(at, view_yaw, party.size(), foe_ids.size())
	position = stage.field_position(formation["center"])
	rotation.y = formation["yaw"]
	var spots: Array[Vector2] = formation["spots"]
	var zoom: float = formation["zoom"]
	home_camera = HOME_CAMERA * lerpf(0.55, 0.83, zoom)
	home_look = Vector3(0.0, 0.55, 0.25)
	_formation_eye = home_camera
	target_camera = _formation_eye
	target_look = home_look
	current_look = home_look

	camera = Camera3D.new()
	camera.near = stage.camera.near
	camera.far = stage.camera.far
	camera.fov = HOME_FOV
	add_child(camera)
	camera.make_current()
	camera.position = _safe_eye(home_camera, home_look)
	camera.look_at(to_global(home_look))

	for index in foe_ids.size():
		var id: String = foe_ids[index]
		var record: Dictionary = records[id]["data"]
		var actor := Actor.new()
		add_child(actor)
		actor.configure(record["species"], 1.90 if guardian and index == 0 else 1.46)
		var spot := spots[index]
		actor.position = _grounded(Vector3(spot.x, 0, spot.y))
		foe_actors[id] = actor
	enemy = foe_actors[BattleEffects.ENEMY]
	for index in party.size():
		var spot := spots[index + foe_ids.size()]
		var actor := _add_fighter(party[index], _grounded(Vector3(spot.x, 0, spot.y)))
		actor.visible = int(party_hp[party[index]]) > 0
	traveler = Actor.new()
	add_child(traveler)
	traveler.configure("traveler", 1.63)
	traveler.play("battle_ready")
	var player_slot := spots[-1]
	traveler.position = _grounded(Vector3(player_slot.x, 0, player_slot.y))
	traveler.face(enemy.position - traveler.position)
	_face_formation()
	spell_fx = SpellFX.new()
	add_child(spell_fx)


func _add_fighter(id: String, at: Vector3) -> Actor:
	var actor := Actor.new()
	add_child(actor)
	actor.configure(id.get_slice("#", 0), 1.13)
	actor.position = at
	fighters[id] = actor
	return actor


func present_swap(outgoing: String, incoming: String, labels: PackedStringArray, pose: String, visuals: PackedStringArray) -> void:
	var previous: Actor = fighters[outgoing]
	var at := previous.position
	_set_condition(outgoing, PackedStringArray(), "")
	fighters.erase(outgoing)
	previous.hide()
	previous.queue_free()
	var actor := _add_fighter(incoming, at)
	actor.face(enemy.position - at)
	_set_condition(incoming, labels, pose, visuals)
	_sparks(actor, Color("#c0edef"), 18, true)
	cue_requested.emit("select")
	await get_tree().create_timer(0.34).timeout


func frame_encounter_enemy() -> void:
	_intro_party.clear()
	for actor: Actor in fighters.values():
		if actor.visible:
			_intro_party.append(actor)
			actor.hide()
	traveler.hide()
	var center := Vector3.ZERO
	for actor: Actor in foe_actors.values():
		center += actor.position
	center /= foe_actors.size()
	var face := center + Vector3.UP * (enemy.height * 0.57)
	var direction := enemy.basis.z.slide(Vector3.UP).normalized()
	_cut_camera(face + direction * (maxf(3.05, enemy.height * 2.56) + 1.5 * (foe_actors.size() - 1)) + Vector3.UP * 0.23, face, 37.0)


func present_entrance() -> void:
	var angle := enemy.basis.z.slide(Vector3.UP).normalized()
	target_camera -= angle * 0.37
	target_fov = 32.5
	await get_tree().create_timer(0.55).timeout

	for actor in _intro_party:
		actor.show()
	traveler.show()
	_intro_party.clear()
	await _return_camera()


func _plan_formation(at: Vector2, view_yaw: float, count: int, foe_count: int) -> Dictionary:
	var offsets: Array[Vector2] = [Vector2.ZERO]
	for radius in [0.61, 1.24, 2.04, 3.02]:
		for i in 8:
			offsets.append(Vector2.from_angle(i * TAU / 8.0) * radius)
	var turns := [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, 3.0 * PI / 4.0, -3.0 * PI / 4.0, PI]
	# Try rotations in place before moving the formation away from the encounter.
	for offset in offsets:
		var center := at + offset
		if not stage.can_walk(center, LINE_CLEARANCE) or not stage.sees(at, center):
			continue
		for spacing: float in [1.0, 0.79, 0.61, 0.48]:
			var spots := _lineup(count, foe_count, spacing)
			for turn: float in turns:
				var yaw := view_yaw + turn
				if _formation_clear(center, yaw, spots, foe_count):
					return {"center": center, "yaw": yaw, "spots": spots, "zoom": spacing}
	# Very narrow walkable ground can still support a file along the path.
	var file: Array[Vector2] = []
	for index in foe_count:
		file.append(Vector2(0, -1.23 - 1.39 * index))
	for index in count:
		file.append(Vector2(0, 0.32 + index * 1.39))
	file.append(Vector2(0.0, 0.36 + count * 1.39))
	for offset in offsets:
		var center := at + offset
		if not stage.can_walk(center, LINE_CLEARANCE) or not stage.sees(at, center):
			continue
		for turn: float in turns:
			var yaw := view_yaw + turn
			if _formation_clear(center, yaw, file, foe_count):
				return {"center": center, "yaw": yaw, "spots": file, "zoom": 0.53}
	# If contact occurs exactly at a corner, keep every actor on support nearby.
	var closest := _lineup(count, foe_count, 0.58)
	var grounded: Array[Vector2] = []
	for spot in closest:
		var requested := at + spot.rotated(-view_yaw) / Layout.PLANAR_SCALE
		var safe := stage.nearby_walkable(requested, at, LINE_CLEARANCE)
		if not stage.sees(at, safe, LINE_CLEARANCE):
			safe = at
		grounded.append((safe - at).rotated(view_yaw) * Layout.PLANAR_SCALE)
	return {"center": at, "yaw": view_yaw, "spots": grounded, "zoom": 0.58}


func _lineup(count: int, foe_count: int, spacing: float) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for index in foe_count:
		var side := (index - (foe_count - 1) / 2.0) * 2.54
		spots.append(Vector2(0.04 + side, -3.21 - absf(side) * 0.12) * spacing)
	for index in count:
		var side := (index - (count - 1) / 2.0) * 2.63
		spots.append(Vector2(side, 2.23 + absf(side) * 0.16) * spacing)
	spots.append(Vector2(-1.35, 4.32) * spacing)
	return spots


func _formation_clear(center: Vector2, yaw: float, spots: Array[Vector2], foe_count: int) -> bool:
	for index in spots.size():
		var point := center + spots[index].rotated(-yaw) / Layout.PLANAR_SCALE
		if not stage.can_walk(point, STANCE_CLEARANCE):
			return false
		if index >= foe_count and index < spots.size() - 1:
			for foe in foe_count:
				var target := center + spots[foe].rotated(-yaw) / Layout.PLANAR_SCALE
				if not stage.sees(point, target, LINE_CLEARANCE):
					return false
	return true


func _grounded(local: Vector3) -> Vector3:
	return to_local(stage.field_position(Layout.map_point(to_global(local))))


func _safe_eye(local_eye: Vector3, local_look: Vector3) -> Vector3:
	var eye := to_global(local_eye)
	var look := to_global(local_look)
	eye.y = maxf(eye.y, stage.field_position(Layout.map_point(eye)).y + 0.56)
	var clearance := stage.clear_camera_distance(look, eye)
	if clearance < 2.1:
		# Keep a high angle at cliff sides and between the rails.
		eye = eye.lerp(look + Vector3.UP * 6.0, 0.62)
		clearance = stage.clear_camera_distance(look, eye)
	eye = look.move_toward(eye, maxf(1.85, clearance))
	eye.y = maxf(eye.y, stage.field_position(Layout.map_point(eye)).y + 0.47)
	return to_local(eye)


func _move_actor(actor: Actor, from: Vector3, to: Vector3, progress: float) -> void:
	actor.position = _grounded(from.lerp(to, progress))


func _face_formation() -> void:
	if enemy.action == "fall":
		for rival: Actor in foe_actors.values():
			if rival.action != "fall":
				enemy = rival
				break
	var center := Vector3.ZERO
	var living := 0
	for actor: Actor in fighters.values():
		if actor.visible and actor.action != "fall":
			actor.face(enemy.position - actor.position)
			center += actor.position
			living += 1
	traveler.face(enemy.position - traveler.position, 0.55)
	if living > 0:
		for actor: Actor in foe_actors.values():
			if actor.action != "fall":
				actor.face(center / living - actor.position)


func focus_foe(id: String) -> void:
	enemy = foe_actors[id]


func orbit_camera(movement: Vector2, invert_vertical: bool) -> void:
	var offset := _formation_eye - home_look
	var yaw := atan2(offset.x, offset.z) - movement.x * 0.0066
	var pitch := atan2(offset.y, Vector2(offset.x, offset.z).length())
	var vertical_motion := -movement.y if invert_vertical else movement.y
	pitch = clampf(pitch - vertical_motion * 0.0044, MIN_ORBIT_PITCH, MAX_ORBIT_PITCH)
	var direction := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	_formation_eye = home_look + direction * offset.length()
	target_camera = _formation_eye


func _process(delta: float) -> void:
	if not camera or not is_visible_in_tree():
		return
	var at_formation := target_camera == _formation_eye and target_look == home_look
	var easing := 12.0 if at_formation else 4.8
	var weight := 1.0 - exp(-delta * easing)
	current_look = current_look.lerp(target_look, weight)
	var eye := _safe_eye(target_camera, current_look)
	# Orbit around the group instead of cutting across it on a wide swipe.
	var desired := camera.position.lerp(eye, weight)
	if at_formation:
		desired = current_look + (camera.position - current_look).slerp(eye - current_look, weight)
	camera.position = _safe_eye(desired, current_look)
	camera.fov = lerpf(camera.fov, target_fov, weight)
	camera.look_at(to_global(current_look))


func present_turn(events: Array[Dictionary]) -> void:
	if events.any(func(event: Dictionary): return fighters.has(event.get("actor", ""))):
		traveler.play("battle_signal")
	for event in events:
		if event.has("area"):
			await _present_area(event)
			_face_formation()
			continue
		if event.has("status_target"):
			_set_condition(event["status_target"], event["status"], event["pose"], event["visuals"])
			continue
		if event.has("notice_target"):
			await _present_notice(event)
			continue
		var counter: bool = event.get("counter", false)
		var spell: String = event.get("spell", "")
		var from: Actor = _combatant(event.get("actor", BattleEffects.ENEMY if counter else event.get("from", "")))
		var target_id: String = event.get("to", event.get("from", "")) if counter or event.has("to") else BattleEffects.ENEMY
		var to: Actor = _combatant(event.get("target", target_id))
		if not from or not to:
			continue
		if event.has("effect_name"):
			await _present_effect(from, to, event)
			_face_formation()
			continue
		match spell:
			"hoimi", "behoimi":
				await _heal(from, to, event["amount"], MonsterTraining.TECHNIQUES[spell]["name"])
			"mera", "dein", "water", "hyado", "hyadaruko", "snowball", "cool_breath":
				await _cast_projectile(from, to, event["damage"], spell)
				_resolve_reaction(to, event.get("down", false))
			"regen":
				_sparks(to, Color("#a7ffc3"), 12, true)
				_float_value(to, "+%d" % int(event["amount"]), Color("#b8ffd7"), Color("#265341"))
				await get_tree().create_timer(0.27).timeout
			_:
				await _strike(from, to, event)
				_resolve_reaction(to, event.get("down", false))
		_face_formation()
	await _return_camera()


func _present_area(event: Dictionary) -> void:
	var actor := _combatant(event["actor"])
	var technique: String = event["technique"]
	var light := technique == "dazzle"
	var tint := Color("#e6d7a6") if light else Color("#8cddff")
	await _begin_spell(actor, MonsterTraining.TECHNIQUES[technique]["name"], tint)
	var targets := 0
	var center := Vector3.ZERO
	for impact: Dictionary in event["area"]:
		if impact.has("target"):
			center += _combatant(impact["target"]).position
			targets += 1
	_focus_action(center / maxi(1, targets))
	await get_tree().create_timer(0.25).timeout
	for impact: Dictionary in event["area"]:
		if impact.has("status_target"):
			_set_condition(impact["status_target"], impact["status"], impact["pose"], impact["visuals"])
			continue
		var target := _combatant(impact["target"])
		if light:
			if impact["landed"]:
				_ritual(target, tint, 0.38)
				_sparks(target, tint, 18, true)
			else:
				_float_value(target, "ミス", Color("#f5eddd"), Color("#443b43"))
		else:
			_impact(target, impact["damage"], true, tint)
			_burst_light(target.position + Vector3.UP * target.height * 0.6, tint, 0.38)
	await get_tree().create_timer(0.38).timeout
	for impact: Dictionary in event["area"]:
		if not light and impact.has("target"):
			_resolve_reaction(_combatant(impact["target"]), impact.get("down", false))
	actor.play("idle")


func _combatant(id: String) -> Actor:
	return foe_actors.get(id, fighters.get(id))


func _set_condition(id: String, labels: PackedStringArray, pose: String, visuals := PackedStringArray()) -> void:
	var actor := _combatant(id)
	if not is_instance_valid(actor):
		return
	actor.set_battle_pose(pose)
	_sync_status_fx(id, actor, visuals)
	var marker: Label3D = _conditions.get(id)
	if labels.is_empty():
		if is_instance_valid(marker):
			marker.queue_free()
		_conditions.erase(id)
		return
	if not is_instance_valid(marker):
		marker = Label3D.new()
		marker.name = "BattleCondition"
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.font_size = 58
		marker.outline_size = 13
		marker.outline_modulate = Color("#3b2948")
		marker.pixel_size = 0.0048
		actor.add_child(marker)
		_conditions[id] = marker
	marker.position.y = actor.height + 0.38 if visuals.is_empty() else actor.height * 0.77 + 0.10
	marker.position.z = minf(actor.body_radius * 0.44, 0.26)
	marker.modulate = Color("#fff2be") if visuals.is_empty() else StatusFX.tint(visuals[0]).lightened(0.42)
	marker.text = " ・ ".join(labels.slice(0, 2))


func _sync_status_fx(id: String, actor: Actor, visuals: PackedStringArray) -> void:
	var active: Dictionary = _status_fx.get(id, {})
	for effect in active.keys():
		if effect not in visuals:
			active[effect].hide()
			active[effect].queue_free()
			active.erase(effect)
	for effect in visuals:
		if active.has(effect):
			continue
		var display := StatusFX.new()
		display.name = "Condition_" + effect
		actor.add_child(display)
		display.configure(effect, actor.height, actor.body_radius)
		active[effect] = display
	if active.is_empty():
		_status_fx.erase(id)
	else:
		_status_fx[id] = active


func clear_conditions() -> void:
	for id in _conditions.keys():
		_set_condition(id, PackedStringArray(), "")


func _present_notice(event: Dictionary) -> void:
	var actor := _combatant(event["notice_target"])
	if not is_instance_valid(actor):
		return
	if event.get("revive", false):
		actor.scale = Vector3.ONE
		actor.show()
		actor.play("idle")
	if event.get("revive", false) or event.get("healing", false):
		cue_requested.emit("heal")
		_sparks(actor, Color("#a7ffc3"), 20, true)
	var active: Dictionary = _status_fx.get(event["notice_target"], {})
	var status: StatusFX = active.get(event.get("ailment", ""))
	if event.has("damage"):
		_float_value(actor, str(event["damage"]), Color("#694077"), Color("#fff3c9"), true)
	elif status:
		status.emphasize()
	else:
		_float_value(actor, event["text"], Color("#eac9ff"), Color("#493453"))
	if event.get("down", false):
		_resolve_reaction(actor, true)
	await get_tree().create_timer(0.30).timeout


func _present_effect(from: Actor, target: Actor, event: Dictionary) -> void:
	var color := Color("#a7e3ba") if event.get("positive", false) else StatusFX.tint(event.get("ailment", ""))
	if event.get("item", false):
		_face_camera(target)
	else:
		await _begin_spell(from, event["effect_name"], color)
	_face_camera(target)
	if event["landed"]:
		_ritual(target, color, 0.38)
		_sparks(target, color, 18, true)
		cue_requested.emit("heal" if event.get("positive", false) else "burst")
	else:
		_float_value(target, "ミス", Color("#f5eddd"), Color("#443b43"))
	await get_tree().create_timer(0.35).timeout
	from.play("idle")


func present_scout(participants: Array[String], chances: Array[float]) -> void:
	traveler.play("battle_signal")
	var center := Vector3.ZERO
	var auras: Array[Node3D] = []
	for member in participants:
		var actor: Actor = fighters[member]
		center += actor.position
		actor.face(enemy.position - actor.position)
		actor.play("chant")
		auras.append(_scout_aura(actor))
	center /= participants.size()
	var focus := center + Vector3.UP * 0.92
	var distance := 4.55 if participants.size() == 1 else 8.50
	_cut_camera(focus + Vector3(0.25, 1.58, -distance), focus, 39.0)
	var darken := create_tween()
	darken.tween_method(stage.set_scout_lighting, 0.0, 1.0, 0.34)
	cue_requested.emit("scout_charge")
	await get_tree().create_timer(0.93).timeout

	for index in participants.size():
		var actor: Actor = fighters[participants[index]]
		var aura := auras[index]
		var release := create_tween()
		release.tween_property(aura, "scale", Vector3.ONE * 0.10, 0.14)
		release.tween_callback(aura.queue_free)
		await _scout_rush(actor, chances[index], index + 1, participants.size())

	_face_formation()


func present_scout_judgment() -> void:
	traveler.play("battle_ready")
	var front := Vector3(0.17, 0, 1).normalized()
	var look := enemy.position + Vector3.UP * enemy.height * 0.72
	enemy.face(front)
	_cut_camera(look + front * (enemy.height * 3.70) + Vector3.UP * 0.25, look, 39.0)
	target_camera = look + front * (enemy.height * 2.65) + Vector3.UP * 0.12
	target_fov = 35.0
	_scout_key_light = _spell_light(self, Color("#bdd8ff"), 0.75, enemy.height * 3.0)
	_scout_key_light.position = look + front * enemy.height + Vector3.UP * enemy.height
	var lift := create_tween()
	lift.tween_method(stage.set_scout_lighting, 1.0, 0.66, 0.40)
	cue_requested.emit("scout_wait")
	await get_tree().create_timer(1.10).timeout


func present_scout_reaction(accepted: bool) -> void:
	if accepted:
		enemy.play("scout_accept")
		_scout_hearts()
		var warm := create_tween()
		warm.tween_method(stage.set_scout_lighting, 0.66, 0.0, 0.55)
		await get_tree().create_timer(1.12).timeout
		enemy.play("idle")
		return

	enemy.play("scout_refuse")
	cue_requested.emit("scout_refuse")
	var straight := enemy.rotation.y
	var shake := create_tween()
	shake.tween_method(func(progress: float):
		enemy.rotation.y = straight + sin(progress * TAU * 1.5) * sin(progress * PI) * 0.68
	, 0.0, 1.0, 0.58)
	await shake.finished
	await get_tree().create_timer(0.46).timeout
	enemy.play("idle")
	_scout_key_light.queue_free()
	_face_formation()
	var restore := create_tween()
	restore.tween_method(stage.set_scout_lighting, 0.66, 0.0, 0.29)
	await _return_camera()


func _scout_hearts() -> void:
	var look := enemy.position + Vector3.UP * (enemy.height * 0.96)
	var side := enemy.basis.x
	for index in 3:
		var heart := Label3D.new()
		heart.text = "♥"
		heart.modulate = Color("#ffb8cd")
		heart.outline_modulate = Color("#813961")
		heart.outline_size = 8
		heart.font_size = 64
		heart.pixel_size = 0.007
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(heart)
		var offset := side * (index - 1) * enemy.height * 0.53
		heart.position = look + offset + enemy.basis.z * 0.30
		heart.scale = Vector3.ONE * 0.24
		var float_up := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		float_up.tween_property(heart, "position", heart.position + Vector3.UP * 0.72 + offset * 0.19, 0.76).set_delay(index * 0.08)
		float_up.tween_property(heart, "scale", Vector3.ONE * (1.18 if index == 1 else 0.83), 0.23).set_delay(index * 0.08)
		float_up.tween_property(heart, "modulate:a", 0.0, 0.25).set_delay(0.48 + index * 0.08)
		float_up.tween_property(heart, "outline_modulate:a", 0.0, 0.25).set_delay(0.48 + index * 0.08)
		float_up.chain().tween_callback(heart.queue_free)


func _scout_rush(actor: Actor, chance: float, hit: int, total: int) -> void:
	var home := actor.position
	var charge := (enemy.position - home).slide(Vector3.UP)
	var direction := charge.normalized()
	var side := direction.cross(Vector3.UP).normalized()
	var gap := actor.melee_standoff(enemy.body_radius, maxf(1.46, (actor.height + enemy.height) * 0.56))
	var step := _grounded(home + direction * maxf(0.0, charge.length() - gap))
	var midpoint := (home + enemy.position) * 0.5 + Vector3.UP * 0.69
	_cut_camera(midpoint + side * 8.60 + Vector3.UP * 3.25, midpoint, 44.0)
	actor.face(direction)
	enemy.face(-direction)
	actor.play("run", 1.25)
	cue_requested.emit("swing")
	var approach := create_tween()
	approach.tween_method(func(progress: float): _move_actor(actor, home, step, progress), 0.0, 1.0, 0.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await approach.finished

	actor.play("scout_attack")
	await get_tree().create_timer(actor.attack_contact_time).timeout
	enemy.play("hit")
	var look := enemy.position + Vector3.UP * (enemy.height * 0.69)
	_cut_camera(look - direction * 3.92 + side * 2.40 + Vector3.UP * 0.68, look, 36.0)
	var sparkle := look - direction * (enemy.height * 0.59) + side * 0.15
	_scout_flash(sparkle)
	_burst_light(look, Color("#55beff"), 0.34)
	_sparks(enemy, Color("#82deff"), 33, false)
	cue_requested.emit("scout_hit")
	scout_hit.emit(chance, hit, total)
	await get_tree().create_timer(0.78).timeout

	enemy.play("idle")
	actor.face(-direction)
	actor.play("run", 1.25)
	var retreat := create_tween()
	retreat.tween_method(func(progress: float): _move_actor(actor, step, home, progress), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	await retreat.finished
	actor.play("idle")


func _scout_aura(actor: Actor) -> Node3D:
	var aura := Node3D.new()
	aura.name = "ScoutAura"
	add_child(aura, true)
	aura.position = actor.position + Vector3.UP * 0.065
	var size := actor.height
	_spell_ring(aura, Color("#428ee4"), size * 0.97)
	_spell_ring(aura, Color("#94edff"), size * 0.79)
	var material := ShaderMaterial.new()
	material.shader = SCOUT_AURA
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 2.25, size * 2.48)
	for index in 3:
		var ray := MeshInstance3D.new()
		ray.mesh = quad
		ray.material_override = material
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aura.add_child(ray)
		ray.position.y = quad.size.y * 0.5
		ray.rotation.y = PI * float(index) / 3.0
	_spell_light(aura, Color("#429bff"), 1.35, 3.0).position.y = size * 1.24
	aura.scale = Vector3.ONE * 0.34
	var ignite := create_tween()
	ignite.tween_property(aura, "scale", Vector3.ONE, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return aura


func _scout_flash(where: Vector3) -> void:
	var flare := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.70
	var material := ShaderMaterial.new()
	material.shader = SCOUT_FLASH
	flare.mesh = quad
	flare.material_override = material
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flare)
	flare.position = where
	flare.look_at(camera.global_position)
	flare.scale = Vector3.ONE * 0.49
	var pulse := create_tween().set_parallel()
	pulse.tween_property(flare, "scale", Vector3.ONE * 1.22, 0.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulse.tween_method(func(value: float): material.set_shader_parameter("progress", value), 0.0, 1.0, 0.31)
	pulse.chain().tween_callback(flare.queue_free)


func present_item(member: String, amount: int) -> void:
	var target: Actor = enemy if member.is_empty() else _combatant(member)
	_face_camera(target)
	cue_requested.emit("heal" if amount > 0 else "select")
	_sparks(target, Color("#adffc8") if amount > 0 else Color("#ffca82"), 22, true)
	if amount > 0:
		target.play("cast_heal")
		_float_value(target, "+%d" % amount, Color("#b8ffd7"), Color("#265341"))
	await get_tree().create_timer(0.57).timeout
	target.play("idle")
	await _return_camera()


func _return_camera() -> void:
	traveler.play("battle_ready")
	target_camera = _formation_eye
	target_look = home_look
	target_fov = HOME_FOV
	await get_tree().create_timer(0.34).timeout


func _strike(from: Actor, to: Actor, event: Dictionary) -> void:
	if from == to:
		_face_camera(to)
		if event.get("miss", false):
			_float_value(to, "ミス", Color("#f5eddd"), Color("#443b43"))
		else:
			_impact(to, int(event["damage"]), false)
		await get_tree().create_timer(0.36).timeout
		return
	var charge := to.position - from.position
	charge.y = 0
	var rest := from.position
	var is_skill: bool = event.get("skill", false)
	from.face(charge)
	to.face(-charge)
	var spacing := from.melee_standoff(to.body_radius, 2.45 if is_skill else 1.28)
	var distance := maxf(0.0, charge.length() - spacing)
	var step := rest + charge.normalized() * distance
	step = _grounded(step)
	if distance > 0.2:
		from.play("run", 1.1)
	var midpoint := (step + to.position) * 0.5
	_focus_action(midpoint)
	rush = create_tween()
	rush.tween_method(func(progress: float): _move_actor(from, rest, step, progress), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	rush.tween_callback(from.play.bind("attack"))
	rush.tween_callback(cue_requested.emit.bind("swing"))
	rush.tween_interval(from.attack_contact_time)
	if event.get("miss", false):
		rush.tween_callback(_float_value.bind(to, "ミス", Color("#f5eddd"), Color("#443b43")))
	else:
		var tint := Color("#8cddff") if event.get("element") == "氷結" else Color.TRANSPARENT
		rush.tween_callback(_impact.bind(to, int(event["damage"]), is_skill, tint))
	rush.tween_interval(from.attack_motion_time - from.attack_contact_time)
	if distance > 0.2:
		rush.tween_callback(from.face.bind(rest - step))
		rush.tween_callback(from.play.bind("run"))
	rush.tween_method(func(progress: float): _move_actor(from, step, rest, progress), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	await rush.finished
	from.play("idle")


func _resolve_reaction(target: Actor, defeated: bool) -> void:
	if defeated:
		target.play("fall")
		var settle := create_tween()
		settle.tween_property(target, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	elif target.action == "hit":
		target.play("idle")


func _cast_projectile(from: Actor, target: Actor, damage: int, spell: String) -> void:
	if spell == "mera":
		await _cast_mera(from, target, damage)
		return
	var tint: Color = {"dein": Color("#ffd752"), "water": Color("#50bdf8")}.get(spell, Color("#8cddff"))
	var direction := from.position.direction_to(target.position)
	from.face(direction)
	target.face(-direction)
	if spell == "water":
		_focus_action(from.position)
		await get_tree().create_timer(0.20).timeout
	else:
		await _begin_spell(from, MonsterTraining.TECHNIQUES[spell]["name"], tint.lightened(0.24))
	from.play("cast_fire" if spell in ["water", "dein"] else "chant")
	var launch := from.position + direction * 0.57 + Vector3.UP * from.height * 0.82
	var hit_at := target.position + Vector3.UP * target.height * 0.60
	var ball := Node3D.new()
	add_child(ball)
	ball.position = launch
	var outer := _orb(ball, 0.33, tint)
	var core := _orb(ball, 0.20, tint.lightened(0.70))
	core.position.y = 0.12
	ball.scale = Vector3.ONE * 0.16
	_spell_light(ball, tint, 2.4, 3.1)
	outer.rotation.z = 0.36
	cue_requested.emit("swing" if spell == "water" else "fire")
	var ignite := create_tween()
	ignite.tween_property(ball, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await ignite.finished

	var center := (launch + hit_at) * 0.5
	var side := direction.cross(Vector3.UP).normalized()
	_cut_camera(center + side * 8.9 + Vector3.UP * 3.9, center, 45.0)
	_projectile_trail(ball, tint)
	var flight := create_tween()
	flight.tween_method(func(progress: float):
		ball.position = launch.lerp(hit_at, progress) + Vector3.UP * sin(PI * progress) * 0.48
		outer.rotation.z = progress * TAU
		ball.scale = Vector3.ONE * (1.0 + progress * 0.44)
	, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await flight.finished
	ball.queue_free()
	_face_camera(target)
	_impact(target, damage, true, tint)
	_burst_light(hit_at, tint, 0.42)
	var bloom := _orb(self, 0.32, tint.lightened(0.66))
	bloom.position = hit_at
	var flare := create_tween()
	flare.tween_property(bloom, "scale", Vector3.ONE * 2.35, 0.095)
	flare.tween_property(bloom, "scale", Vector3.ONE * 0.06, 0.13)
	flare.tween_callback(bloom.queue_free)
	await get_tree().create_timer(0.49).timeout
	from.play("idle")


func _cast_mera(from: Actor, target: Actor, damage: int) -> void:
	var direction := (target.position - from.position).slide(Vector3.UP).normalized()
	from.face(direction)
	target.face(-direction)
	await _begin_spell(from, "メラ", Color("#ffc263"), "fire")
	from.play("cast_fire")
	var launch := from.position + direction * 0.60 + Vector3.UP * from.height * 0.79
	var hit := target.position + Vector3.UP * target.height * 0.60
	var ball := spell_fx.fireball(launch)
	ball.scale = Vector3.ONE * 0.28
	var ignite := create_tween()
	ignite.tween_property(ball, "scale", Vector3.ONE, 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await ignite.finished
	cue_requested.emit("fire")
	var center := (launch + hit) * 0.5
	var side := direction.cross(Vector3.UP).normalized()
	_cut_camera(center + side * 6.12 + Vector3.UP * 2.18, center + Vector3.UP * 0.19, 43.0)
	var wake := spell_fx.fire_wake(ball, direction)
	var flight := create_tween()
	flight.tween_method(func(progress: float):
		ball.position = launch.lerp(hit, progress) + Vector3.UP * sin(PI * progress) * 0.58
		ball.scale = Vector3.ONE * (1.0 + progress * 0.42)
		target_look = center.lerp(hit + Vector3.UP * 0.15, progress * 0.65)
	, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await flight.finished
	wake.emitting = false
	wake.reparent(spell_fx, true)
	var clear_trail := create_tween()
	clear_trail.tween_interval(0.42)
	clear_trail.tween_callback(wake.queue_free)
	ball.queue_free()
	_face_camera(target)
	_impact(target, damage, true, Color("#ff7d3f"))
	spell_fx.fire_impact(hit, target.position)
	_burst_light(hit, Color("#ff8d50"), 0.46)
	await get_tree().create_timer(0.69).timeout
	from.play("idle")


func _heal(from: Actor, target: Actor, amount: int, title: String) -> void:
	from.face(target.position - from.position)
	await _begin_spell(from, title, Color("#83ffe1"), "heal")
	from.play("cast_heal")
	_face_camera(target)
	spell_fx.healing(target.position, target.height, title == "ベホイミ")
	_burst_light(target.position + Vector3.UP * target.height * 0.55, Color("#89ffe0"), 0.74)
	cue_requested.emit("heal")
	await get_tree().create_timer(0.34).timeout
	_float_value(target, "+%d" % amount, Color("#c9ffd9"), Color("#214b42"))
	await get_tree().create_timer(0.54).timeout
	from.play("idle")


func _begin_spell(actor: Actor, spell: String, tint: Color, element: String = "") -> void:
	_face_camera(actor)
	spell_started.emit(spell)
	actor.play("chant")
	if element.is_empty():
		_ritual(actor, tint, 0.60)
	else:
		spell_fx.gather(actor.position, actor.height, element == "fire")
	_burst_light(actor.position + Vector3.UP * 0.65, tint, 0.48)
	cue_requested.emit("spell_cast")
	await get_tree().create_timer(0.55).timeout


func _face_camera(actor: Actor) -> void:
	var forward := actor.basis.z.slide(Vector3.UP).normalized()
	var look := actor.position + Vector3.UP * actor.height * 0.62
	var eye := look + forward * maxf(3.3, actor.height * 3.05) + Vector3.UP * 0.51
	_cut_camera(eye, look, 38.0)


func _cut_camera(eye: Vector3, look: Vector3, fov: float) -> void:
	target_camera = eye
	target_look = look
	current_look = look
	target_fov = fov
	camera.position = _safe_eye(eye, look)
	camera.fov = fov
	camera.look_at(to_global(look))


func _ritual(actor: Actor, tint: Color, duration: float) -> Node3D:
	var sigil := Node3D.new()
	add_child(sigil)
	sigil.position = actor.position + Vector3.UP * 0.075
	var radius := actor.height * 0.70 + 0.25
	_spell_ring(sigil, tint, radius)
	_spell_ring(sigil, tint.darkened(0.27), radius * 0.77)
	var material := _glow(tint.lightened(0.28))
	var chip := BoxMesh.new()
	chip.size = Vector3(0.107, 0.027, 0.107)
	chip.material = material
	for index in 10:
		var theta := TAU * index / 10.0
		var glyph := MeshInstance3D.new()
		glyph.mesh = chip
		glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sigil.add_child(glyph)
		glyph.position = Vector3(sin(theta), 0.026, cos(theta)) * radius
		glyph.rotation.y = theta + PI * 0.25
	sigil.scale = Vector3.ONE * 0.60
	var spread := create_tween().set_parallel()
	spread.tween_property(sigil, "scale", Vector3.ONE * 1.13, duration * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	spread.tween_property(sigil, "rotation:y", PI * 0.55, duration)
	spread.chain().tween_callback(sigil.queue_free)
	return sigil


func _spell_ring(parent: Node3D, tint: Color, radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.029
	mesh.outer_radius = radius + 0.029
	mesh.rings = 7
	mesh.ring_segments = 40
	ring.mesh = mesh
	ring.material_override = _glow(tint)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	return ring


func _orb(parent: Node3D, radius: float, tint: Color) -> MeshInstance3D:
	var orb := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = 2.0 * radius
	shape.radial_segments = 14
	shape.rings = 8
	orb.mesh = shape
	orb.material_override = _glow(tint)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(orb)
	return orb


func _spell_light(parent: Node3D, tint: Color, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = radius
	parent.add_child(light)
	return light


func _burst_light(where: Vector3, tint: Color, duration: float) -> void:
	var point := _spell_light(self, tint, 2.35, 3.45)
	point.position = where
	var fade := create_tween()
	fade.tween_property(point, "light_energy", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_callback(point.queue_free)


func _projectile_trail(ball: Node3D, tint: Color) -> void:
	var embers := CPUParticles3D.new()
	embers.local_coords = false
	embers.amount = 38
	embers.lifetime = 0.24
	embers.gravity = Vector3.UP * 0.60
	embers.spread = 180
	embers.initial_velocity_min = 0.22
	embers.initial_velocity_max = 1.6
	embers.scale_amount_min = 0.30
	embers.scale_amount_max = 0.83
	var color := Gradient.new()
	color.colors = PackedColorArray([Color.WHITE, tint, Color(tint.darkened(0.38), 0)])
	color.offsets = PackedFloat32Array([0.0, 0.36, 1.0])
	embers.color_ramp = color
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.19
	var material := _glow(tint.lightened(0.24))
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	embers.mesh = mesh
	ball.add_child(embers)

func _focus_action(target: Vector3) -> void:
	var look := target + Vector3.UP * 0.82
	target_look = home_look.lerp(look, 0.4)
	target_fov = HOME_FOV
	target_camera = target_look + (home_camera - home_look) * 0.85


func _impact(target: Actor, damage: int, skill: bool, projectile_tint := Color.TRANSPARENT) -> void:
	target.play("hit")
	var projectile := projectile_tint.a > 0.0
	cue_requested.emit("burst" if projectile else ("heavy" if skill else "impact"))
	_float_value(target, str(damage), Color("#9a3223") if skill else Color("#57291f"), Color("#fff3c9"), true)
	var tint := projectile_tint if projectile else (Color("#ffc367") if skill else Color("#fff1a2"))
	_sparks(target, tint, 22 if projectile else (15 if skill else 9), false)


func _float_value(target: Actor, value: String, tint: Color, outline: Color, burst := false) -> void:
	var close_up := target_fov < HOME_FOV
	var floating := Label3D.new()
	floating.text = value
	floating.font_size = 66
	floating.outline_size = 5 if burst else 16
	floating.modulate = tint
	floating.outline_modulate = outline
	floating.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	floating.pixel_size = 0.0075 if close_up else 0.009
	floating.no_depth_test = true
	add_child(floating)
	floating.position = target.position + Vector3.UP * (target.height + (0.12 if close_up else 0.25))
	var fade := create_tween().set_parallel()
	var rise := 0.43 if close_up else 0.78
	fade.tween_property(floating, "position:y", floating.position.y + rise, 0.54)
	if burst:
		var border := Sprite3D.new()
		border.name = "DamageBurst"
		border.texture = DAMAGE_BURST
		border.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		border.pixel_size = floating.pixel_size * 0.69
		border.no_depth_test = true
		border.scale.x = maxf(1.0, value.length() * 0.36)
		floating.render_priority = 2
		floating.outline_render_priority = 1
		floating.add_child(border)
		fade.tween_property(border, "modulate:a", 0.0, 0.27).set_delay(0.31)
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
