extends Control

var palette := "ridge"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)


func _draw() -> void:
	var shore := palette == "shore"
	var sky := Color("#659a9c") if shore else Color("#859b82")
	var horizon := Color("#c8c49a") if shore else Color("#b9c59a")
	var near := Color("#a28d68") if shore else Color("#6b814e")
	var line_color := Color("#c5b58a") if shore else Color("#9cab6c")
	for i in 16:
		draw_rect(Rect2(0, size.y * i / 25.0, size.x, ceilf(size.y / 25.0)), sky.lerp(horizon, float(i) / 15))
	draw_circle(Vector2(size.x * 0.78, size.y * 0.22), size.y * 0.095, Color("#eed39b"))
	for i in 3:
		var points := PackedVector2Array([Vector2(0, size.y * 0.82)])
		for step in 13:
			var x := size.x * step / 12.0
			var y := size.y * (0.48 + float(i) * 0.058 + sin(step * 1.9 + i * 2) * (0.075 if shore else 0.14))
			points.append(Vector2(x, y))
		points.append(Vector2(size.x, size.y * 0.82))
		draw_colored_polygon(points, near.lerp(sky, 0.68 - i * 0.23))
	draw_rect(Rect2(0, size.y * 0.65, size.x, size.y * 0.35), near)
	for i in 22:
		var x := fposmod(i * 107.0 + 40.0, maxf(1, size.x))
		var y := size.y * (0.70 + fposmod(i * 0.37, 0.26))
		draw_line(Vector2(x, y), Vector2(x + 10 + i % 4 * 7, y), line_color, 2)
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.79), 0.0, Vector2(2.6, 0.45))
	draw_circle(Vector2.ZERO, size.y * 0.17, Color(0.08, 0.16, 0.15, 0.30))
	draw_set_transform(Vector2.ZERO)
