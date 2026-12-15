class_name MemoryGame
extends MiniGame
## Lật thẻ nhớ: các thẻ ngửa ra một lúc rồi úp lại. Chạm để lật, tìm từng cặp giống nhau
## trước khi hết giờ. Mức khó: mỗi lần lật sai, hai thẻ úp đổi chỗ cho nhau.

const COLORS := [Color("ff6b6b"), Color("2ec4b6"), Color("f2a51e"), Color("7c5cff"), Color("35c267"), Color("3d8bfd")]
var cards: Array = []
var cols := 4
var open: Array = []
var hide_at := -1.0
var peek := 2.0
var pairs := 4
var found := 0
var wrong := 0
var limit := 40.0
var left := 40.0
var face_down := false
var moved: Array = []
var moved_t := 0.0
var hero: Node3D


func _setup() -> void:
	demo = "none"
	head(cfg.get("title", "Ôn bài"), cfg.get("hint", "Nhớ vị trí các thẻ khi chúng còn ngửa. Sau đó chạm để lật, tìm từng cặp giống nhau trước khi hết giờ."))
	add_bar(cfg.get("bar", "Thời gian"), Kit.TEAL)
	pairs = 4 if tier == 0 else 6
	limit = lerpf(30.0, 44.0, ease_k)
	left = limit
	peek = 2.4 if tier == 0 else 2.0
	var kinds: Array = []
	for i in pairs:
		kinds.append(i)
		kinds.append(i)
	kinds.shuffle()
	for k in kinds:
		cards.append({"kind": k, "up": true, "done": false})
	Kit.fitted(set3d, "home/bookcaseOpen", Vector3(-3.6, 0, -2.0), 4.4, 0.3)
	Kit.fitted(set3d, "home/lampRoundFloor", Vector3(3.5, 0, -1.6), 4.0)
	hero = Kit.person(set3d, Vector3(0, 0, 0), Color.WHITE, Color.BLACK, 2.0, hero_look)
	look(Vector3(0, 1.9, 9.0), Vector3(0, 0.5, 0))
	info("0/%d cặp" % pairs)


func card_rect(i: int) -> Rect2:
	var w := minf(size.x - 96.0, 620.0)
	var cw := (w - 16.0 * (cols - 1)) / cols
	var ch := cw * 1.12
	@warning_ignore("integer_division")
	var row := i / cols
	return Rect2((size.x - w) / 2.0 + (i % cols) * (cw + 16.0), size.y * 0.36 + row * (ch + 16.0), cw, ch)


func _tick(delta: float) -> void:
	moved_t -= delta
	if time < peek:
		return
	if not face_down:
		face_down = true
		for c in cards:
			c.up = false
		sfx.play("tick")
	left -= delta
	set_bar(cfg.get("bar", "Thời gian"), left / limit)
	if hide_at >= 0.0 and time >= hide_at:
		hide_at = -1.0
		for i in open:
			cards[i].up = false
		open.clear()
		if tier >= 2:
			_swap_two()
	if left <= 0.0:
		miss("Hết giờ!")
		finish(1 if found >= pairs - 1 else 0)


## Mức khó: hai thẻ đang úp đổi chỗ (có viền vàng báo cho người chơi thấy).
func _swap_two() -> void:
	var down: Array = []
	for i in cards.size():
		if not cards[i].done:
			down.append(i)
	if down.size() < 4:
		return
	down.shuffle()
	var t: Dictionary = cards[down[0]]
	cards[down[0]] = cards[down[1]]
	cards[down[1]] = t
	moved = [down[0], down[1]]
	moved_t = 1.0
	flash("Hai thẻ đổi chỗ!", Kit.GOLD)


func _press(p: Vector2) -> void:
	if not face_down or hide_at >= 0.0:
		return
	for i in cards.size():
		if card_rect(i).has_point(p) and not cards[i].up and not cards[i].done:
			cards[i].up = true
			open.append(i)
			sfx.play("tick")
			if open.size() == 2:
				_judge()
			return


func _judge() -> void:
	var a: Dictionary = cards[open[0]]
	var b: Dictionary = cards[open[1]]
	if a.kind == b.kind:
		a.done = true
		b.done = true
		found += 1
		final_round = found >= pairs
		hit(combo >= 1, "Đúng cặp!", card_rect(open[1]).get_center())
		open.clear()
		Kit.act(hero, "emote-yes", false, true)
		info("%d/%d cặp" % [found, pairs])
		if found >= pairs:
			@warning_ignore("integer_division")
			finish(3 if wrong <= pairs / 2 else (2 if wrong <= pairs else 1))
	else:
		wrong += 1
		miss("Chưa khớp!")
		Kit.act(hero, "emote-no", false, true)
		hide_at = time + 0.7


func _shape(kind: int, c: Vector2, r: float, col: Color) -> void:
	match kind:
		0: draw_circle(c, r, col)
		1: draw_rect(Rect2(c - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), col)
		2: draw_colored_polygon([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)], col)
		3: draw_colored_polygon(Kit.star_points(c, r * 1.1), col)
		4: draw_colored_polygon([c + Vector2(0, -r * 1.1), c + Vector2(r * 0.8, 0), c + Vector2(0, r * 1.1), c + Vector2(-r * 0.8, 0)], col)
		_: draw_arc(c, r * 0.75, 0, TAU, 32, col, r * 0.4, true)


func _paint() -> void:
	var f := Kit.heavy()
	for i in cards.size():
		var c: Dictionary = cards[i]
		var r := card_rect(i)
		if c.up or c.done:
			draw_style_box(Kit.card_box(Color.WHITE if not c.done else Color("e9f8ee"), 22, 0), r)
			_shape(c.kind, r.get_center(), r.size.x * 0.27, Color(COLORS[c.kind], 0.45 if c.done else 1.0))
		else:
			draw_style_box(Kit.key_box(Color("7c5cff"), Color("5a3fd1"), false, 22), r)
			draw_string(f, Vector2(r.position.x, r.get_center().y + 20), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 56, Color(1, 1, 1, 0.85))
		if moved_t > 0.0 and i in moved:
			draw_style_box(Kit.box(Color.TRANSPARENT, 22, 0, Kit.GOLD), r.grow(4))
	var text := "NHỚ VỊ TRÍ CÁC THẺ…" if not face_down else "CHẠM ĐỂ LẬT TỪNG CẶP"
	draw_string(f, Vector2(0, size.y * 0.9), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
