extends Node

const BATTLE_TRACK := preload("res://assets/audio/battle.ogg")
const FIELD_TRACK := preload("res://assets/audio/field.ogg")
const MUSIC_LEVEL := -10.0
const FIELD_LEVEL := -12.0
const FIELD_LOOP_START := 49.15
const CUES := {
	"talk": [preload("res://assets/audio/talk_blip.wav"), -13.0],
	"town_steps": [preload("res://assets/audio/town_steps.wav"), -3.0],
	"swing": [preload("res://assets/audio/swing.wav"), -8.0],
	"impact": [preload("res://assets/audio/strike.wav"), -5.0],
	"heavy": [preload("res://assets/audio/heavy.wav"), -4.5],
	"spell_cast": [preload("res://assets/audio/spell_cast.wav"), -8.0],
	"fire": [preload("res://assets/audio/flame.wav"), -6.0],
	"burst": [preload("res://assets/audio/burst.wav"), -4.5],
	"heal": [preload("res://assets/audio/heal.wav"), -7.0],
	"select": [preload("res://assets/audio/select.wav"), -12.0],
	"alert": [preload("res://assets/audio/alert.wav"), -8.0],
	"encounter": [preload("res://assets/audio/encounter.wav"), -6.0],
	"join": [preload("res://assets/audio/join.wav"), -6.0],
	"scout_charge": [preload("res://assets/audio/scout_charge.wav"), -6.5],
	"scout_hit": [preload("res://assets/audio/scout_hit.wav"), -4.5],
	"scout_tick": [preload("res://assets/audio/scout_tick.wav"), -10.0],
	"scout_wait": [preload("res://assets/audio/scout_wait.wav"), -6.5],
	"scout_refuse": [preload("res://assets/audio/scout_refuse.wav"), -7.0],
}
const DUCK_LEVEL := {
	"impact": -3.0, "heavy": -4.5, "spell_cast": -4.0, "fire": -2.5, "burst": -4.5, "heal": -2.5,
	"scout_charge": -3.5, "scout_hit": -4.5, "scout_wait": -5.0, "scout_refuse": -3.0,
}

var music: AudioStreamPlayer
var field_music: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music_fade: Tween
var _field_fade: Tween
var _field_wanted := false
var _duck_recover: Tween
var _music_wanted := false
var _music_level_db := -26.0:
	set(level):
		_music_level_db = level
		music.volume_db = _music_level_db + _duck_db
var _duck_db := 0.0:
	set(level):
		_duck_db = level
		music.volume_db = _music_level_db + _duck_db


func _ready() -> void:
	for index in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_voices.append(player)
	music = AudioStreamPlayer.new()
	var loop := BATTLE_TRACK.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	music.stream = loop
	add_child(music)
	field_music = AudioStreamPlayer.new()
	var field_loop := FIELD_TRACK.duplicate() as AudioStreamOggVorbis
	field_loop.loop = true
	field_loop.loop_offset = FIELD_LOOP_START
	field_music.stream = field_loop
	field_music.volume_db = -44.0
	add_child(field_music)


func cue(id: String, pitch := 1.0) -> void:
	if not CUES.has(id):
		return
	var clip: Array = CUES[id]
	var voice := _voices[_next_voice]
	for offset in _voices.size():
		var candidate := _voices[(_next_voice + offset) % _voices.size()]
		if not candidate.playing:
			voice = candidate
			break
	voice.stop()
	voice.stream = clip[0]
	voice.volume_db = clip[1]
	voice.pitch_scale = pitch
	voice.play()
	_next_voice = (_voices.find(voice) + 1) % _voices.size()
	if _music_wanted and DUCK_LEVEL.has(id):
		_duck_music(DUCK_LEVEL[id])


func _duck_music(depth: float) -> void:
	if _duck_recover:
		_duck_recover.kill()
	_duck_recover = create_tween()
	_duck_recover.tween_property(self, "_duck_db", minf(_duck_db, depth), 0.028)
	_duck_recover.tween_interval(0.105)
	_duck_recover.tween_property(self, "_duck_db", 0.0, 0.36).set_trans(Tween.TRANS_SINE)


func start_battle() -> void:
	if _music_wanted:
		return
	_music_wanted = true
	_set_field_music(false)
	if _music_fade:
		_music_fade.kill()
	if _duck_recover:
		_duck_recover.kill()
	_duck_db = 0.0
	_music_level_db = -26.0
	music.play()
	_music_fade = create_tween()
	_music_fade.tween_property(self, "_music_level_db", MUSIC_LEVEL, 0.23)


func end_battle() -> void:
	_set_field_music(true)
	if not _music_wanted:
		return
	_music_wanted = false
	if _music_fade:
		_music_fade.kill()
	if _duck_recover:
		_duck_recover.kill()
	_music_fade = create_tween()
	_music_fade.tween_property(self, "_music_level_db", -44.0, 0.27)
	_music_fade.tween_callback(music.stop)


func _set_field_music(wanted: bool) -> void:
	if wanted == _field_wanted:
		return
	_field_wanted = wanted
	if _field_fade:
		_field_fade.kill()
	_field_fade = create_tween()
	if wanted:
		if field_music.stream_paused:
			field_music.stream_paused = false
		elif not field_music.playing:
			field_music.play()
		_field_fade.tween_property(field_music, "volume_db", FIELD_LEVEL, 0.40)
	else:
		_field_fade.tween_property(field_music, "volume_db", -44.0, 0.23)
		_field_fade.tween_callback(func(): field_music.stream_paused = true)
