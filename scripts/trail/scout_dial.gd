extends Control

const WindowStyle := preload("res://scripts/window_style.gd")

const DIAL_SIZE := Vector2(140, 140)
const SEGMENTS := 18
const START := PI * 0.65
const SWEEP := PI * 1.70
const ACTIVE := Color("#ffe3a2")
const TICK := Color("#d9ae7f")

var value := 0.0:
	set(next):
		value = clampf(next, 0.0, 100.0)
		_percent.text = "%.1f%%" % value
		queue_redraw()
var _percent: Label


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_percent = _label("0.0%", 27, ACTIVE, Vector2(0, 48))
	_label("成功率", 13, WindowStyle.MUTED, Vector2(0, 82))


func _draw() -> void:
	var center := size * 0.5
	draw_texture_rect(WindowStyle.DIAL, Rect2(center - Vector2(68, 68), Vector2(136, 136)), false)
	draw_circle(center, 47.5, Color("#412a20b0"), true, -1.0, true)
	draw_arc(center, 46.0, START, START + SWEEP, 76, Color("#af7e54"), 1.0, true)
	var step := SWEEP / SEGMENTS
	var filled := value * SEGMENTS / 100.0
	for index in SEGMENTS:
		var from := START + (index + 0.12) * step
		var to := START + (index + 0.88) * step
		draw_arc(center, 54.5, from, to, 8, Color("#8d6144"), 9.0, true)
		var amount := clampf(filled - index, 0.0, 1.0)
		if amount > 0.0:
			draw_arc(center, 54.5, from, lerpf(from, to, amount), 8, ACTIVE if index % 2 == 0 else Color("#edba6a"), 9.0, true)
	for mark in [START, START + SWEEP * 0.5, START + SWEEP]:
		var direction := Vector2.from_angle(mark)
		draw_line(center + direction * 38.0, center + direction * 44.0, TICK, 1.8, true)


func _label(caption: String, font_size: int, tint: Color, offset: Vector2) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", Color("#342117"))
	label.add_theme_constant_override("outline_size", 3)
	add_child(label)
	label.position = offset
	label.size.x = DIAL_SIZE.x
	return label
