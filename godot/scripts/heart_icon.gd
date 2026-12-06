class_name HeartIcon
extends Control
## A small drawn heart (no font glyph needed). Used for the loved-tag marker.

@export var color := Color("e0577a")
@export var dim := false

func _init(size_px := 28.0, c := Color("e0577a")) -> void:
	custom_minimum_size = Vector2(size_px, size_px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = c

func _draw() -> void:
	var pts := PackedVector2Array()
	var s := minf(size.x, size.y) / 34.0
	var c := size * 0.5
	for i in 40:
		var t := TAU * i / 40.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y + 1.0) * s)
	var col := color if not dim else Color(color, 0.25)
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.35), maxf(1.5 * s, 1.0), true)
