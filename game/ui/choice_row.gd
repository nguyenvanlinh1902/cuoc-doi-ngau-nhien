class_name ChoiceRow
extends PanelContainer
## Một lựa chọn: huy hiệu chữ cái, lời lựa chọn, và nhãn rủi ro hoặc mini game.
## Cư xử như nút kiểu game: bấm thì lún xuống.

signal pressed

const EDGE := Color("d8d2ea")
var _down := false


func _init(letter: String, text: String, tag := "", tag_color := Kit.CORAL, accent := Kit.TEAL) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", Kit.box(Color(accent, 0.16), 18, 0))
	badge.custom_minimum_size = Vector2(56, 56)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bl := Kit.label(letter, 28, accent.darkened(0.35), true)
	bl.add_theme_font_override("font", Kit.heavy())
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(bl)
	row.add_child(badge)
	var col := Kit.vbox(8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	col.add_child(Kit.label(text, 28))
	if tag != "":
		col.add_child(Kit.chip(tag, tag_color, 20))


func _style(down: bool) -> void:
	_down = down
	add_theme_stylebox_override("panel", Kit.key_box(Color("f6f3ff") if down else Color.WHITE, EDGE, down))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_style(true)
		elif _down:
			_style(false)
			if Rect2(Vector2.ZERO, size).has_point(e.position):
				pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _down:
		_style(false)
