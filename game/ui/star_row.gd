class_name StarRow
extends Control
## Ba ngôi sao nhỏ: số sao đã đạt tô vàng, còn lại xám.

var stars := 0


func _init(n := 0, px := 30.0) -> void:
	stars = n
	custom_minimum_size = Vector2(px * 3.3, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var r := size.y / 2.0
	for i in 3:
		draw_colored_polygon(Kit.star_points(Vector2(r + i * r * 2.2, r), r), Kit.GOLD if i < stars else Color("e2dcf0"))
