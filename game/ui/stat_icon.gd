class_name StatIcon
extends Control
## Biểu tượng chỉ số vẽ bằng mã (tim, bóng đèn, đồng xu, hai người, mặt cười, cỏ bốn lá)
## trên nền ô vuông bo góc, nên không cần file ảnh.

var kind := "hp"
var color := Color.WHITE


func _init(k := "hp", c := Color.WHITE, px := 46.0) -> void:
	kind = k
	color = c
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var s := size.x
	draw_style_box(Kit.box(color, int(s * 0.3), 0), Rect2(Vector2.ZERO, size))
	var c := size / 2.0
	var w := Color.WHITE
	var u := s / 46.0
	match kind:
		"hp":
			draw_circle(c + Vector2(-6, -4) * u, 7.2 * u, w)
			draw_circle(c + Vector2(6, -4) * u, 7.2 * u, w)
			draw_colored_polygon([c + Vector2(-12.6, -0.5) * u, c + Vector2(12.6, -0.5) * u, c + Vector2(0, 13) * u], w)
		"int":
			draw_circle(c + Vector2(0, -4) * u, 10 * u, w)
			draw_rect(Rect2(c + Vector2(-5, 5) * u, Vector2(10, 5) * u), w)
			draw_rect(Rect2(c + Vector2(-3.5, 11.5) * u, Vector2(7, 2.5) * u), w)
		"cash":
			draw_circle(c, 13 * u, w)
			draw_circle(c, 9 * u, color)
			draw_rect(Rect2(c + Vector2(-1.8, -6) * u, Vector2(3.6, 12) * u), w)
		"bond":
			draw_circle(c + Vector2(-6.5, -6) * u, 5.2 * u, w)
			draw_circle(c + Vector2(6.5, -6) * u, 5.2 * u, w)
			draw_style_box(Kit.box(w, int(6 * u), 0), Rect2(c + Vector2(-13, 1) * u, Vector2(12, 12) * u))
			draw_style_box(Kit.box(w, int(6 * u), 0), Rect2(c + Vector2(1, 1) * u, Vector2(12, 12) * u))
		"joy":
			draw_circle(c, 13 * u, w)
			draw_circle(c + Vector2(-4.5, -3) * u, 2.2 * u, color)
			draw_circle(c + Vector2(4.5, -3) * u, 2.2 * u, color)
			draw_arc(c + Vector2(0, 1) * u, 6.5 * u, 0.25, PI - 0.25, 12, color, 2.6 * u, true)
		_:
			for d in [Vector2(-5.5, -5.5), Vector2(5.5, -5.5), Vector2(-5.5, 5.5), Vector2(5.5, 5.5)]:
				draw_circle(c + d * u, 6.2 * u, w)
			draw_line(c + Vector2(2, 4) * u, c + Vector2(9, 15) * u, w, 2.6 * u, true)
