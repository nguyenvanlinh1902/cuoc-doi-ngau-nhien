class_name MiniGame
extends Control
## Khung chung cho mini game: cảnh 3D riêng, máy quay riêng, thanh chỉ số trong game,
## nút bỏ qua. Game con viết _setup / _tick / _press / _release / _paint rồi gọi finish(sao).

signal done(stars: int)

## 0 = khó nhất, 1 = dễ nhất; tính từ chỉ số nhân vật (xem MiniDefs.ease_for).
var ease_k := 0.5
## Mức độ: 0 dễ, 1 vừa, 2 khó. Mức cao hơn không chỉ nhanh hơn mà còn thêm thao tác.
var tier := 1
var cfg: Dictionary = {}
## Ngoại hình nhân vật chính (trùng với nhân vật ngoài đảo).
var hero_look := "male-d"
var set3d := Node3D.new()
var cam := Camera3D.new()
var over := false
var time := 0.0
var held := false
var press_pos := Vector2.ZERO
var press_start := Vector2.ZERO
## Cử chỉ minh họa trong lúc đếm ngược: "hold", "drag_h", "drag_v", "drag_to", "swipe".
var demo := "hold"
var _title: Label
var _hint: Label
var _info: Label
var _bars := {}
var _bar_box: VBoxContainer
var _flash: Label
var _ready_left := 2.0
var _result := -1
var _result_t := 0.0
## Điểm, chuỗi trúng liên tiếp và kỷ lục cũ: thứ khiến người chơi muốn thử lại.
var score := 0
var combo := 0
var best := 0
## Lượt cuối tính điểm gấp đôi.
var final_round := false
var sfx := Sfx.new()
var _pops: Array = []
var _bits: Array = []
var _shake := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tier = 0 if ease_k >= 0.67 else (1 if ease_k >= 0.34 else 2)
	add_child(set3d)
	add_child(sfx)
	set3d.position = Vector3(0, 0, -300)
	set3d.add_child(cam)
	cam.fov = 50
	look(Vector3(0, 4.2, 9.5), Vector3(0, 0.2, 0))
	cam.current = true
	Kit.cyl(set3d, 6.5, 0.4, Vector3(0, -0.2, 0), cfg.get("floor", Color("e9dcc3")), -1.0, 40)

	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", Kit.card_box(Color(1, 1, 1, 0.96), 34, 22))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16; top.offset_right = -16; top.offset_top = 16
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var vb := Kit.vbox(8)
	top.add_child(vb)
	var row := HBoxContainer.new()
	vb.add_child(row)
	_title = Kit.label("", 34)
	row.add_child(_title)
	_info = Kit.label("", 32, Kit.CORAL)
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	_info.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(_info)
	_hint = Kit.label("", 23, Kit.MUTED)
	vb.add_child(_hint)
	_bar_box = Kit.vbox(6)
	vb.add_child(_bar_box)

	_flash = Kit.label("", 76, Color.WHITE, true)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_flash.add_theme_color_override("font_outline_color", Kit.INK)
	_flash.add_theme_constant_override("outline_size", 14)
	_flash.autowrap_mode = TextServer.AUTOWRAP_OFF
	_flash.offset_top = 330
	_flash.modulate.a = 0
	add_child(_flash)

	var skip := Kit.button("Bỏ qua", "ghost", 24)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.offset_left = -190; skip.offset_right = -16; skip.offset_top = -100; skip.offset_bottom = -16
	skip.add_theme_color_override("font_color", Color.WHITE)
	skip.pressed.connect(func(): if not over: finish(0))
	add_child(skip)
	_setup()


func _exit_tree() -> void:
	set3d.queue_free()


func _process(delta: float) -> void:
	if _ready_left > 0.0:
		_ready_left -= delta
		if _ready_left <= 0.0:
			flash("Bắt đầu!", Kit.GOLD)
	elif not over:
		time += delta
		_tick(delta)
	if _result >= 0:
		_result_t += delta
	_shake = maxf(_shake - delta, 0.0)
	cam.h_offset = randf_range(-1.0, 1.0) * _shake * 0.5
	cam.v_offset = randf_range(-1.0, 1.0) * _shake * 0.3
	for pop in _pops:
		pop.t += delta
	_pops = _pops.filter(func(x): return x.t < 0.9)
	for b in _bits:
		b.t += delta
		b.v.y += 1500.0 * delta
		b.p += b.v * delta
	_bits = _bits.filter(func(x): return x.t < 0.8)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		held = e.pressed
		press_pos = e.position
		if e.pressed:
			press_start = e.position
		if over or _ready_left > 0.0:
			return
		if e.pressed:
			_press(e.position)
		else:
			_release(e.position)
	elif e is InputEventMouseMotion and held:
		press_pos = e.position
		if not over and _ready_left <= 0.0:
			_drag(e.position, e.relative)


func _draw() -> void:
	if _result < 0:
		_paint()
		_paint_juice()
		if _ready_left > 0.0:
			_paint_demo()
		return
	# Bảng kết quả: ba ngôi sao bật ra lần lượt.
	draw_rect(Rect2(-3000, -400, size.x + 6000, size.y + 800), Color(Kit.NIGHT, minf(_result_t * 3.0, 0.6)))
	var c := Vector2(size.x / 2.0, size.y * 0.46)
	draw_style_box(Kit.card_box(), Rect2(c.x - 270, c.y - 170, 540, 460))
	var f := Kit.heavy()
	draw_string(f, Vector2(c.x - 270, c.y - 86), "Thành công!" if _result > 0 else "Chưa được rồi", HORIZONTAL_ALIGNMENT_CENTER, 540, 48, Kit.INK)
	var shown := int(score * clampf((_result_t - 0.3) * 1.6, 0.0, 1.0))
	draw_string(f, Vector2(c.x - 270, c.y + 180), "%d điểm" % shown, HORIZONTAL_ALIGNMENT_CENTER, 540, 56, Kit.CORAL)
	var record := score > best and score > 0
	draw_string(f, Vector2(c.x - 270, c.y + 240), "Kỷ lục mới!" if record else "Kỷ lục của bạn: %d" % best, HORIZONTAL_ALIGNMENT_CENTER, 540, 28, Color("c98a00") if record else Kit.MUTED)
	for i in 3:
		var k := clampf((_result_t - 0.15 - i * 0.18) * 5.0, 0.0, 1.0)
		var on := i < _result
		var r := 58.0 * (1.0 + 0.25 * sin(k * PI)) * (k if on else 1.0)
		var sc := c + Vector2((i - 1) * 150, 40 - (20 if i == 1 else 0))
		draw_colored_polygon(Kit.star_points(sc, 60.0), Color("e6e1f2"))
		if on and k > 0.1:
			draw_colored_polygon(Kit.star_points(sc + Vector2(0, 5), r), Color("d99a00"))
			draw_colored_polygon(Kit.star_points(sc, r), Kit.GOLD)


# ---------- cho game con ----------

func _setup() -> void: pass
func _tick(_delta: float) -> void: pass
func _press(_pos: Vector2) -> void: pass
func _release(_pos: Vector2) -> void: pass
func _drag(_pos: Vector2, _rel: Vector2) -> void: pass
func _paint() -> void: pass


func look(from: Vector3, at: Vector3) -> void:
	cam.position = from
	cam.look_at(set3d.global_position + at)


func head(title: String, hint: String) -> void:
	_title.text = title
	_hint.text = hint


func info(text: String) -> void:
	_info.text = text


func add_bar(name: String, color: Color, value := 1.0) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := Kit.label(name, 22, Kit.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_FILL
	l.custom_minimum_size.x = 170
	row.add_child(l)
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.max_value = 1.0
	pb.value = value
	pb.custom_minimum_size.y = 18
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.add_theme_stylebox_override("background", Kit.box(Color(Kit.INK, 0.1), 9, 0))
	pb.add_theme_stylebox_override("fill", Kit.box(color, 9, 0))
	row.add_child(pb)
	_bar_box.add_child(row)
	_bars[name] = pb


func set_bar(name: String, value: float) -> void:
	_bars[name].value = clampf(value, 0.0, 1.0)


func flash(text: String, color := Color.WHITE) -> void:
	_flash.text = text
	_flash.add_theme_color_override("font_color", color)
	_flash.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_flash, "modulate:a", 0.0, 0.3)


## Một lần trúng: cộng điểm theo chuỗi (mỗi lần liên tiếp thêm 20%, tối đa gấp đôi), bắn pháo giấy.
func hit(perfect: bool, text := "", at := Vector2(-1, -1)) -> void:
	combo += 1
	var pts := int((100.0 if perfect else 60.0) * (1.0 + minf(combo - 1, 5) * 0.2) * (2.0 if final_round else 1.0))
	score += pts
	if at.x < 0.0:
		at = Vector2(size.x / 2.0, size.y * 0.6)
	var col := Kit.GOLD if perfect else Color("8be29a")
	_pops.append({"p": at, "t": 0.0, "text": "+%d" % pts, "color": col})
	burst(at, 16 if perfect else 8, col)
	sfx.play("perfect" if perfect else "hit", 1.0 + minf(combo, 8) * 0.06)
	if Sfx.on:
		Input.vibrate_handheld(30 if perfect else 15)
	flash(text if text != "" else ("Tuyệt!" if perfect else "Được!"), col)


## Một lần trượt: đứt chuỗi, rung màn hình.
func miss(text := "Trượt!") -> void:
	combo = 0
	_shake = 0.3
	sfx.play("miss")
	if Sfx.on:
		Input.vibrate_handheld(70)
	flash(text, Kit.CORAL)


func burst(at: Vector2, count: int, color: Color) -> void:
	for i in count:
		var a := randf() * TAU
		_bits.append({"p": at, "v": Vector2(cos(a), sin(a) - 0.8) * randf_range(250.0, 620.0), "t": 0.0,
			"c": [color, Kit.CORAL, Kit.TEAL, Color.WHITE][i % 4]})


## Điểm trên mặt phẳng ngang cao y (tọa độ trong cảnh mini game) nằm dưới ngón tay.
func ground_point(screen: Vector2, y: float) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var gy := set3d.global_position.y + y
	if absf(d.y) < 0.001:
		return Vector3.ZERO
	return o + d * ((gy - o.y) / d.y) - set3d.global_position


## Bàn tay minh họa cử chỉ trong lúc đếm ngược, để người chơi biết phải thao tác thế nào.
func _paint_demo() -> void:
	var f0 := Kit.heavy()
	if demo == "none":
		draw_string_outline(f0, Vector2(0, size.y * 0.33), "Sẵn sàng…", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, 12, Kit.INK)
		draw_string(f0, Vector2(0, size.y * 0.33), "Sẵn sàng…", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Color.WHITE)
		return
	var t := fmod(Time.get_ticks_msec() / 1000.0, 1.2) / 1.2
	var c := Vector2(size.x / 2.0, size.y * 0.6)
	var p := c
	var r := 34.0
	match demo:
		"hold": r = 34.0 + 10.0 * sin(t * TAU)
		"drag_h": p = c + Vector2(sin(t * TAU) * 190.0, 0)
		"drag_v": p = c + Vector2(0, 120.0 - t * 240.0)
		"drag_to": p = c + Vector2(-150.0 + t * 300.0, -60.0 + t * 160.0)
		"swipe": p = c + Vector2(-140.0 + minf(t * 2.0, 1.0) * 280.0, 0)
	draw_circle(p, r + 14.0, Color(1, 1, 1, 0.35))
	draw_circle(p, r, Color(1, 1, 1, 0.9))
	draw_arc(p, r, 0, TAU, 32, Kit.INK, 5.0, true)
	var f := Kit.heavy()
	draw_string_outline(f, Vector2(0, size.y * 0.6 + 150), "Sẵn sàng…", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, 12, Kit.INK)
	draw_string(f, Vector2(0, size.y * 0.6 + 150), "Sẵn sàng…", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Color.WHITE)


## Thanh dọc bên phải: nền, vùng tốt, vạch. Mọi giá trị trong 0..1 (0 ở đáy).
func vgauge(marker: float, zone_from: float, zone_to: float, fill := Color.TRANSPARENT) -> Rect2:
	var h := size.y * 0.36
	var r := Rect2(size.x - 120, size.y * 0.4, 64, h)
	draw_style_box(Kit.card_box(Color.WHITE, 30, 0), r.grow(10))
	draw_style_box(Kit.box(Color("ece8f7"), 24, 0), r)
	draw_style_box(Kit.box(Color("35c267"), 12, 0), Rect2(r.position.x, r.position.y + h * (1.0 - zone_to), 64, h * (zone_to - zone_from)))
	if fill.a > 0.0:
		draw_style_box(Kit.box(fill, 12, 0), Rect2(r.position.x + 16, r.position.y + h * (1.0 - marker), 32, maxf(h * marker, 1.0)))
	var my := r.position.y + h * (1.0 - clampf(marker, 0.0, 1.0))
	draw_style_box(Kit.box(Kit.INK, 8, 0), Rect2(r.position.x - 14, my - 8, 92, 16))
	draw_style_box(Kit.box(Kit.CORAL, 5, 0), Rect2(r.position.x - 10, my - 4, 84, 8))
	return r


func _paint_juice() -> void:
	var f := Kit.heavy()
	# điểm và chuỗi
	draw_style_box(Kit.box(Color(Kit.NIGHT, 0.7), 22, 0), Rect2(24, size.y * 0.2, 210, 56))
	draw_string(f, Vector2(24, size.y * 0.2 + 39), "%d điểm" % score, HORIZONTAL_ALIGNMENT_CENTER, 210, 26, Color.WHITE)
	if combo >= 2:
		var w := 230.0
		draw_style_box(Kit.box(Kit.CORAL, 22, 0), Rect2(size.x - w - 24, size.y * 0.2, w, 56))
		draw_string(f, Vector2(size.x - w - 24, size.y * 0.2 + 39), "Chuỗi ×%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color.WHITE)
	if final_round and not over:
		draw_string(f, Vector2(0, size.y * 0.2 + 100), "LƯỢT CUỐI · ĐIỂM ×2", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Kit.GOLD)
	for b in _bits:
		draw_rect(Rect2(b.p, Vector2(12, 12)), Color(b.c, 1.0 - b.t / 0.8))
	for pop in _pops:
		var pos: Vector2 = pop.p + Vector2(-100, -60 - pop.t * 120.0)
		draw_string_outline(f, pos, pop.text, HORIZONTAL_ALIGNMENT_CENTER, 200, 44, 10, Color(Kit.INK, 1.0 - pop.t))
		draw_string(f, pos, pop.text, HORIZONTAL_ALIGNMENT_CENTER, 200, 44, Color(pop.color, 1.0 - pop.t))


func finish(stars: int) -> void:
	if over:
		return
	over = true
	stars = clampi(stars, 0, 3)
	await get_tree().create_timer(0.6).timeout
	_result = stars
	sfx.play("win" if stars > 0 else "lose")
	if stars > 0:
		burst(Vector2(size.x / 2.0, size.y * 0.4), 40, Kit.GOLD)
	await get_tree().create_timer(2.2).timeout
	done.emit(stars)


## Thanh ngang ở phần dưới màn hình: nền, vùng tốt, vạch chạy. Mọi giá trị trong 0..1.
func gauge(marker: float, zone_from: float, zone_to: float, y_ratio := 0.74) -> void:
	var w := size.x - 96.0
	var r := Rect2(48, size.y * y_ratio, w, 64)
	draw_style_box(Kit.card_box(Color.WHITE, 32, 0), r.grow(10))
	draw_style_box(Kit.box(Color("ece8f7"), 26, 0), r)
	var z := Rect2(r.position.x + w * zone_from, r.position.y, w * (zone_to - zone_from), 64)
	draw_style_box(Kit.box(Color("35c267"), 22, 0), z)
	draw_style_box(Kit.box(Color("7fe39c"), 14, 0), Rect2(z.position.x + z.size.x * 0.3, z.position.y + 8, z.size.x * 0.4, 48))
	var mx := r.position.x + w * clampf(marker, 0.0, 1.0)
	draw_style_box(Kit.box(Kit.INK, 9, 0), Rect2(mx - 9, r.position.y - 16, 18, 96))
	draw_style_box(Kit.box(Kit.CORAL, 6, 0), Rect2(mx - 5, r.position.y - 12, 10, 88))
	draw_colored_polygon([Vector2(mx - 16, r.position.y - 40), Vector2(mx + 16, r.position.y - 40), Vector2(mx, r.position.y - 18)], Kit.INK)


static func stars_for(hits: int, three: int, two: int, one: int) -> int:
	if hits >= three: return 3
	if hits >= two: return 2
	if hits >= one: return 1
	return 0
