extends Node3D

const ATLAS := preload("res://assets/fx/battle_status.svg")
const TILE := 96
const TINTS := {
	"sleep": Color("#e6c0ff"), "paralyze": Color("#ffe481"), "rest": Color("#8edcff"),
	"confuse": Color("#ffda85"), "poison": Color("#dca9f4"), "venom": Color("#cf82f0"),
	"blind": Color("#b9b8ec"), "spell_seal": Color("#dfbaeb"), "breath_seal": Color("#a2e9de"),
}
enum Mark { Z, BOLT, STRESS, HAZE, SWEAT, STAR, ORBIT, BUBBLE, DARK, LOCK, GUST, GLINT }

var condition := ""
var _sprites: Array[Sprite3D] = []
var _height := 0.0
var _reach := 0.0
var _size := 1.0
var _elapsed := 0.0
var _impact := 0.0


static func tint(condition_id: String) -> Color:
	return TINTS.get(condition_id, Color("#d3adf3"))


func configure(condition_id: String, actor_height: float, actor_radius: float) -> void:
	condition = condition_id
	_height = actor_height
	_size = clampf(actor_height, 0.78, 1.48)
	_reach = clampf(actor_radius, 0.32, 0.87)
	match condition:
		"sleep":
			_add_marks(Mark.Z, 3)
			_add_marks(Mark.GLINT, 1)
		"paralyze":
			_add_marks(Mark.BOLT, 3)
			_add_marks(Mark.GLINT, 3)
		"rest":
			_add_marks(Mark.HAZE, 3)
			_add_marks(Mark.STRESS, 1)
			_add_marks(Mark.SWEAT, 2)
		"confuse":
			_add_marks(Mark.ORBIT, 1)
			_add_marks(Mark.STAR, 3)
		"poison", "venom":
			_add_marks(Mark.HAZE, 2)
			_add_marks(Mark.BUBBLE, 4 if condition == "venom" else 3)
		"blind":
			_add_marks(Mark.DARK, 3)
		"spell_seal", "breath_seal":
			_add_marks(Mark.HAZE, 1)
			_add_marks(Mark.LOCK if condition == "spell_seal" else Mark.GUST, 1)
	_process(0.0)


func emphasize() -> void:
	_impact = 0.42


func _add_marks(mark: Mark, count: int) -> void:
	var texture := AtlasTexture.new()
	texture.atlas = ATLAS
	texture.region = Rect2((mark % 4) * TILE, floori(mark / 4.0) * TILE, TILE, TILE)
	texture.filter_clip = true
	for i in count:
		var sprite := Sprite3D.new()
		sprite.texture = texture
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		sprite.flip_h = i % 2 == 1 and mark == Mark.BOLT
		add_child(sprite)
		_sprites.append(sprite)


func _process(delta: float) -> void:
	_elapsed = fmod(_elapsed + delta, 180.0)
	_impact = maxf(0.0, _impact - delta)
	match condition:
		"sleep":
			_animate_sleep()
		"paralyze":
			_animate_paralysis()
		"rest":
			_animate_rest()
		"confuse":
			_animate_confusion()
		"poison", "venom":
			_animate_poison()
		"blind":
			_animate_blind()
		"spell_seal", "breath_seal":
			_animate_seal()


func _animate_sleep() -> void:
	var head := _height * 0.82 + 0.06
	for i in 3:
		var phase := fposmod(_elapsed / 2.15 + i / 3.0, 1.0)
		var drift := Vector3((-0.20 - phase * 0.25) * _size, head + (0.16 + phase * 0.68) * _size, 0.04)
		_place(i, drift, 0.21 + phase * 0.23, _fade(phase), tint(condition))
	var beat := fposmod(_elapsed * 0.56 + 0.43, 1.0)
	_place(3, Vector3(-0.17 * _size, head + 0.31 * _size, 0.11), 0.13, _fade(beat) * 0.58, Color("#f1d8ff"))


func _animate_paralysis() -> void:
	for i in 3:
		var angle := i * TAU / 3.0 + _elapsed * 1.37
		var phase := fposmod(_elapsed / 0.70 + i * 0.29, 1.0)
		var surge := fposmod(phase + 0.34, 1.0)
		var outer := Vector3(cos(angle) * (_reach + 0.13), _height * (0.42 + 0.30 * i), sin(angle) * (_reach + 0.13))
		_place(i, outer, 0.32 + phase * 0.09, maxf(0.22, _fade(phase)), Color.WHITE)
		_place(3 + i, outer + Vector3(0.04, 0.16 * _size, 0.03), 0.15, _fade(surge) * 0.92, tint(condition))


func _animate_rest() -> void:
	var head := _height * 0.96 + 0.21
	for i in 3:
		var phase := fposmod(_elapsed / 1.65 + i / 3.0, 1.0)
		var drift := Vector3((i - 1) * 0.19 * _size, head + sin(phase * TAU) * 0.08 * _size, 0.01 - i * 0.025)
		var shade := Color("#a6a5ff").lerp(Color("#93e4ff"), float(i) / 2.0)
		_place(i, drift, 0.56 + phase * 0.26, 0.45 + _fade(phase) * 0.42, shade)
	_place(3, Vector3(0.0, head + 0.16 * _size, 0.08), 0.71, 0.85, Color.WHITE)
	for i in 2:
		var phase := fposmod(_elapsed / 0.92 + i * 0.47, 1.0)
		var side := -1.0 if i == 0 else 1.0
		_place(4 + i, Vector3(side * 0.4 * _size, head + (0.24 - 0.32 * phase) * _size, 0.11),
			0.19 + phase * 0.04, maxf(0.23, _fade(phase)), Color.WHITE)


func _animate_confusion() -> void:
	var head := _height + 0.33 * _size
	_place(0, Vector3(0.0, head - 0.035, 0.015), 0.72, 0.62, Color.WHITE)
	for i in 3:
		var turn := _elapsed * 3.25 + i * TAU / 3.0
		var depth := sin(turn)
		_place(i + 1, Vector3(cos(turn) * 0.35 * _size, head + depth * 0.12 * _size, depth * 0.25 * _size),
			0.19 + depth * 0.043, 0.76 + depth * 0.20, Color.WHITE)


func _animate_poison() -> void:
	var shade := Color("#9f3db6") if condition == "venom" else Color("#bb75da")
	for i in 2:
		var angle := i * PI + _elapsed * 0.8
		_place(i, Vector3(cos(angle) * _reach, _height * 0.39, sin(angle) * _reach), 0.60, 0.50, shade)
	for i in range(2, _sprites.size()):
		var phase := fposmod(_elapsed / 1.38 + (i - 2) * 0.24, 1.0)
		var turn := i * 2.40 + phase * 0.72
		_place(i, Vector3(cos(turn) * (_reach + 0.07), _height * 0.30 + phase * _size, sin(turn) * (_reach + 0.07)),
			0.16 + phase * 0.15, _fade(phase) * 0.88, tint(condition))


func _animate_blind() -> void:
	for i in 3:
		var angle := _elapsed * 1.7 + i * TAU / 3.0
		var radius := maxf(_reach, 0.42)
		_place(i, Vector3(cos(angle) * radius, _height * 0.73 + sin(angle) * 0.07, sin(angle) * radius),
			0.49, 0.58 + sin(angle) * 0.16, Color.WHITE)


func _animate_seal() -> void:
	var head := _height + 0.16 * _size + sin(_elapsed * 4.0) * 0.047 * _size
	_place(0, Vector3(0.30 * _size, head, 0.01), 0.51, 0.54, tint(condition))
	_place(1, Vector3(0.31 * _size, head + 0.02, 0.11), 0.34, 0.92, Color.WHITE)


func _place(index: int, at: Vector3, width: float, opacity: float, color: Color) -> void:
	var sprite := _sprites[index]
	sprite.position = at
	sprite.pixel_size = width * _size * (1.0 + _impact * 0.48) / float(TILE)
	color.a = clampf(opacity * (1.0 + _impact * 0.6), 0.0, 1.0)
	sprite.modulate = color


func _fade(phase: float) -> float:
	return smoothstep(0.0, 0.16, phase) * (1.0 - smoothstep(0.69, 1.0, phase))
