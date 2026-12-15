class_name PickGame
extends MiniGame
## Kéo thả: mỗi lượt một lời dặn, các món đổi chỗ; nhấc đúng món và kéo vào giỏ trước khi hết giờ.

const ROUNDS := 6
const VEG := [
	["cà chua", "food/tomato"], ["cà rốt", "food/carrot"], ["bắp cải", "food/cabbage"],
	["quả trứng", "food/egg"], ["cà tím", "food/eggplant"], ["trái bắp", "food/corn"],
	["con cá", "food/fish"], ["bí đỏ", "food/pumpkin"], ["củ hành", "food/onion"],
]
const BASKET := Vector3(0, 1.0, 3.9)
var items: Array = []
var nodes: Array = []
var slots: Array = []
var order: Array = []
var home: Array = []
var target := 0
var round_i := 0
var hits := 0
var mood := 1.0
var limit := 3.0
var left := 0.0
var lock := 0.0
var grabbed := -1
var bar_name := "Mẹ hài lòng"
var basket: Node3D
var need := 1
var second := -1
var reshuffled := false


func _setup() -> void:
	demo = "drag_to"
	items = cfg.get("items", VEG)
	bar_name = cfg.get("bar", bar_name)
	head(cfg.get("title", "Đi chợ cùng mẹ"), cfg.get("hint", "Mẹ dặn món nào, nhấc món đó kéo vào giỏ trước khi hết giờ."))
	add_bar(bar_name, Kit.GOLD)
	limit = lerpf(3.2, 4.6, ease_k) + (1.2 if tier >= 1 else 0.0)
	Kit.cube(set3d, Vector3(5.6, 0.5, 4.6), Vector3(0, 0.75, 0), Color("b07a4f"))
	Kit.cube(set3d, Vector3(6.0, 0.12, 5.0), Vector3(0, 1.05, 0), Color("fff3d6"))
	if cfg.get("stall", true):
		for x in [-3.0, 3.0]:
			Kit.cube(set3d, Vector3(0.14, 3.6, 0.14), Vector3(x, 1.8, -2.3), Color("8a5a3c"))
		for i in 6:
			Kit.cube(set3d, Vector3(1.1, 0.1, 1.2), Vector3(-2.75 + i * 1.1, 3.6, -1.9), [Kit.CORAL, Color.WHITE][i % 2])
	else:
		# Trong nhà: tường và cửa sổ thay cho mái sạp.
		Kit.cube(set3d, Vector3(9.0, 4.6, 0.2), Vector3(0, 2.3, -4.4), cfg.get("wall", Color("f6e3c5")))
		Kit.cube(set3d, Vector3(1.8, 1.4, 0.1), Vector3(-2.6, 3.0, -4.25), Color("ffb347"))
		Kit.cube(set3d, Vector3(1.8, 1.4, 0.1), Vector3(2.6, 3.0, -4.25), Color("ffb347"))
	Kit.person(set3d, Vector3(0, 0, -3.4), Color.WHITE, Color.BLACK, 2.0, cfg.get("who", "female-d"))
	basket = Node3D.new()
	set3d.add_child(basket)
	basket.position = BASKET
	Kit.cyl(basket, 0.75, 0.7, Vector3(0, 0, 0), Color("c98a4b"), 1.0, 14)
	Kit.cyl(basket, 0.9, 0.08, Vector3(0, 0.36, 0), Color("8a5a3c"), 1.0, 14)
	Kit.cyl(basket, 0.82, 0.04, Vector3(0, 0.3, 0), Color("5a3a22"), 0.82, 14)
	for r in 3:
		for c in 3:
			slots.append(Vector3(-1.85 + c * 1.85, 1.5, -1.6 + r * 1.3))
	for i in items.size():
		var holder := Node3D.new()
		set3d.add_child(holder)
		Kit.fitted(holder, items[i][1], Vector3(0, -0.38, 0), 0.95, 0.6)
		nodes.append(holder)
		order.append(i)
		home.append(Vector3.ZERO)
	look(Vector3(0, 10.6, 10.6), Vector3(0, 0.9, 0.9))
	_next_round()


func _next_round() -> void:
	if round_i >= ROUNDS or mood <= 0.0:
		finish(stars_for(hits, 5, 4, 3) if mood > 0.0 else 0)
		return
	round_i += 1
	final_round = round_i >= ROUNDS
	target = randi() % items.size()
	# Mức vừa trở lên: nửa sau mỗi lượt phải lấy hai món, đúng thứ tự.
	need = 2 if (tier >= 1 and round_i > ROUNDS / 2) else 1
	second = (target + 1 + randi() % (items.size() - 1)) % items.size()
	reshuffled = false
	order.shuffle()
	grabbed = -1
	for i in nodes.size():
		home[order[i]] = slots[i]
		nodes[order[i]].scale = Vector3.ONE
		create_tween().tween_property(nodes[order[i]], "position", slots[i], 0.25).set_trans(Tween.TRANS_QUAD)
	left = limit
	lock = 0.3
	info("Món %d/%d" % [round_i, ROUNDS])


func _tick(delta: float) -> void:
	if lock > 0.0:
		lock -= delta
		return
	left -= delta
	if tier >= 2 and not reshuffled and left < limit * 0.5 and grabbed < 0:
		# Mức khó: giữa lượt, sạp hàng bị xô, các món đổi chỗ lần nữa.
		reshuffled = true
		order.shuffle()
		for i in nodes.size():
			home[order[i]] = slots[i]
			create_tween().tween_property(nodes[order[i]], "position", slots[i], 0.25)
		sfx.play("tick")
	if left <= 0.0:
		_judge(false, "Chậm rồi!")


func _press(p: Vector2) -> void:
	if lock > 0.0:
		return
	var best_d := 100.0
	for i in nodes.size():
		var d: float = cam.unproject_position(nodes[i].global_position).distance_to(p)
		if d < best_d:
			best_d = d
			grabbed = i
	if grabbed >= 0:
		sfx.play("tick")
		_drag(p, Vector2.ZERO)


func _drag(p: Vector2, _rel: Vector2) -> void:
	if grabbed < 0 or lock > 0.0:
		return
	# Món đang cầm bay theo ngón tay, nhấc cao hơn mặt bàn một chút.
	nodes[grabbed].position = ground_point(p, 2.3)
	nodes[grabbed].scale = Vector3.ONE * 1.25


func _release(p: Vector2) -> void:
	if grabbed < 0 or lock > 0.0:
		return
	var g := grabbed
	grabbed = -1
	nodes[g].scale = Vector3.ONE
	if cam.unproject_position(basket.global_position).distance_to(p) < 130.0:
		var tw := create_tween()
		tw.tween_property(nodes[g], "position", BASKET + Vector3(0, 0.2, 0), 0.12)
		tw.parallel().tween_property(nodes[g], "scale", Vector3.ONE * 0.4, 0.12)
		if g == target and need == 2:
			# Món đầu đúng: còn món thứ hai.
			need = 1
			target = second
			sfx.play("hit")
			flash("Còn một món!", Kit.GOLD)
			get_tree().create_timer(0.3).timeout.connect(func():
				nodes[g].scale = Vector3.ONE
				nodes[g].position = home[g])
		else:
			_judge(g == target, "Nhầm món rồi!")
	else:
		create_tween().tween_property(nodes[g], "position", home[g], 0.18)


func _judge(ok: bool, miss_text: String) -> void:
	if grabbed >= 0:
		create_tween().tween_property(nodes[grabbed], "position", home[grabbed], 0.18)
		grabbed = -1
	if ok:
		hits += 1
		var fast := left > limit * 0.5
		hit(fast, "Nhanh tay!" if fast else "Đúng rồi!", cam.unproject_position(basket.global_position))
	else:
		mood -= 0.26
		miss(miss_text)
	set_bar(bar_name, mood)
	lock = 0.6
	get_tree().create_timer(0.55).timeout.connect(_next_round)


func _paint() -> void:
	var w := size.x - 96.0
	var y := size.y * 0.83
	draw_style_box(Kit.card_box(Color.WHITE, 30, 0), Rect2(48, y, w, 120))
	var what: String = items[target][0]
	if need == 2:
		what += " rồi " + items[second][0]
	var text: String = cfg.get("ask", "Mẹ dặn: lấy %s!") % what
	draw_string(Kit.heavy(), Vector2(48, y + 58), text, HORIZONTAL_ALIGNMENT_CENTER, w, 34 if need == 1 else 28, Kit.INK)
	draw_style_box(Kit.box(Color(Kit.INK, 0.12), 8, 0), Rect2(80, y + 84, w - 64, 16))
	draw_style_box(Kit.box(Kit.CORAL if left < limit * 0.35 else Kit.TEAL, 8, 0), Rect2(80, y + 84, (w - 64) * clampf(left / limit, 0.0, 1.0), 16))
