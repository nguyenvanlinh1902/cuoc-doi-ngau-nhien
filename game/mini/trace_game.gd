class_name TraceGame
extends MiniGame
## Tô theo nét: đặt ngón tay ở chấm xanh rồi kéo dọc theo nét mờ tới hết. Lệch nét thì hao mực.
## Mức vừa: tờ giấy đung đưa. Mức khó: nét mờ phía trước bị che, chỉ thấy một đoạn ngắn.

const N := 56
const ROUNDS := 4
var pts: Array = []
var prog := 0
var round_i := 0
var done_n := 0
var ink := 1.0
var clean := true
var off := false
var limit := 9.0
var left := 9.0
var tol := 44.0
var lock := 0.0
var shown_t := 0.0
var bar_name := "Mực"
var hero: Node3D


func _setup() -> void:
	demo = "drag_to"
	bar_name = cfg.get("bar", bar_name)
	head(cfg.get("title", "Viết thư"), cfg.get("hint", "Đặt ngón tay ở chấm xanh rồi kéo dọc theo nét mờ tới hết. Lệch nét là hao mực."))
	add_bar(bar_name, Kit.TEAL)
	limit = lerpf(7.0, 11.0, ease_k)
	tol = lerpf(36.0, 54.0, ease_k)
	Kit.fitted(set3d, "home/lampRoundFloor", Vector3(-3.5, 0, -1.6), 4.0)
	Kit.fitted(set3d, "home/pottedPlant", Vector3(3.5, 0, -1.6), 3.0)
	hero = Kit.person(set3d, Vector3(0, 0, 0), Color.WHITE, Color.BLACK, 2.0, hero_look)
	look(Vector3(0, 1.9, 9.0), Vector3(0, 0.5, 0))
	_next_round()


func _shape(shape: String) -> Array:
	var out: Array = []
	for i in N:
		var k := float(i) / (N - 1)
		match shape:
			"heart":
				var t := k * TAU
				out.append(Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 17.0)
			"zigzag":
				out.append(Vector2(lerpf(-1.0, 1.0, k), 0.6 * (absf(fmod(k * 4.0, 2.0) - 1.0) * 2.0 - 1.0)))
			"spiral":
				var a := k * TAU * 1.75
				out.append(Vector2(cos(a), sin(a)) * (0.15 + 0.85 * k))
			"sign":
				out.append(Vector2(lerpf(-1.0, 1.0, k), 0.55 * sin(k * TAU * 2.0) * (1.0 - 0.5 * k) - 0.25 * k + 0.1))
			_:
				out.append(Vector2(lerpf(-1.0, 1.0, k), 0.55 * sin(k * TAU * 1.5)))
	return out


func _next_round() -> void:
	if round_i >= ROUNDS or ink <= 0.0:
		finish(stars_for(done_n, 4, 3, 2) if ink > 0.0 else stars_for(done_n, 9, 3, 2))
		return
	var shapes: Array = cfg.get("shapes", ["wave", "zigzag", "heart", "spiral"])
	pts = _shape(shapes[round_i % shapes.size()])
	round_i += 1
	final_round = round_i >= ROUNDS
	prog = 0
	clean = true
	left = limit
	lock = 0.3
	shown_t = 0.0
	info("Nét %d/%d" % [round_i, ROUNDS])


func pt(i: int) -> Vector2:
	var c := Vector2(size.x / 2.0, size.y * 0.6)
	if tier >= 1:
		c += Vector2(sin(time * 1.4) * 26.0, cos(time * 1.1) * 16.0)
	return c + pts[clampi(i, 0, N - 1)] * minf(size.x * 0.38, 270.0)


func _tick(delta: float) -> void:
	shown_t += delta
	if lock > 0.0:
		lock -= delta
		return
	left -= delta
	off = false
	if held:
		while prog < N and press_pos.distance_to(pt(prog)) < tol:
			prog += 1
			if prog % 7 == 0:
				sfx.play("tick", 0.9 + prog * 0.01)
		if prog > 0 and prog < N and press_pos.distance_to(pt(prog)) > tol * 2.6:
			off = true
			clean = false
			ink -= 0.3 * delta
	set_bar(bar_name, ink)
	if prog >= N:
		done_n += 1
		hit(clean, "Nét đẹp!" if clean else "Xong nét!")
		Kit.act(hero, "emote-yes", false, true)
		lock = 0.6
		get_tree().create_timer(0.55).timeout.connect(_next_round)
	elif left <= 0.0:
		ink -= 0.22
		miss("Chậm tay rồi!")
		lock = 0.6
		get_tree().create_timer(0.55).timeout.connect(_next_round)
	elif ink <= 0.0:
		miss("Hết mực!")
		_next_round()


func _paint() -> void:
	var r := minf(size.x * 0.38, 270.0)
	var first: Vector2 = pts[0]
	var c: Vector2 = pt(0) - first * r
	draw_style_box(Kit.card_box(Color("fffaf0"), 30, 0), Rect2(c - Vector2(r + 60, r + 60), Vector2(r + 60, r + 60) * 2.0))
	# Mức khó: sau lúc xem trước, chỉ còn thấy một đoạn ngắn phía trước ngòi bút.
	var see := N if (tier < 2 or shown_t < 1.4) else mini(prog + 9, N)
	for i in range(prog, see):
		draw_circle(pt(i), 7.0, Color(Kit.INK, 0.22))
	if prog > 1:
		var line := PackedVector2Array()
		for i in prog:
			line.append(pt(i))
		draw_polyline(line, Kit.CORAL if off else cfg.get("ink", Color("3d4eac")), 12.0, true)
	if prog < N:
		draw_circle(pt(prog), 20.0 + 5.0 * sin(time * 8.0), Color("35c267"))
		draw_circle(pt(prog), 9.0, Color.WHITE)
	var f := Kit.heavy()
	var w := minf(size.x - 160.0, 560.0)
	var y := size.y * 0.88
	draw_style_box(Kit.box(Color(Kit.NIGHT, 0.5), 8, 0), Rect2((size.x - w) / 2.0, y, w, 14))
	draw_style_box(Kit.box(Kit.CORAL if left < limit * 0.3 else Color.WHITE, 8, 0), Rect2((size.x - w) / 2.0, y, w * clampf(left / limit, 0.0, 1.0), 14))
	draw_string(f, Vector2(0, size.y * 0.94), "KÉO THEO NÉT MỜ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
