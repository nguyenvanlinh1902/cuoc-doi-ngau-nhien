class_name HaggleGame
extends MiniGame
## Thương lượng: kéo thanh để ra giá, buông tay để chốt. Bên kia chỉ nói cao quá hay thấp quá;
## phải dò dần tới mức cả hai cùng chịu trước khi họ hết kiên nhẫn. Ba điều khoản liên tiếp.

const DEALS := 3
var deal := 0
var closed := 0
var goal := 0.5
var band := 0.1
var offer := 0.5
var tries := 0
var marks: Array = []
var patience := 1.0
var cost := 0.1
var dragging := false
var lock := 0.0
var think := 0.0
var think_limit := 5.0
var other: Node3D
var hero: Node3D
var bar_name := "Kiên nhẫn của họ"


func _setup() -> void:
	demo = "drag_h"
	bar_name = cfg.get("bar", bar_name)
	head(cfg.get("title", "Thương lượng"), cfg.get("hint", "Kéo thanh để ra giá, buông tay để chốt. Họ sẽ nói cao quá hay thấp quá: dò dần tới mức cả hai cùng chịu."))
	add_bar(bar_name, Kit.GOLD)
	band = lerpf(0.075, 0.15, ease_k)
	cost = lerpf(0.13, 0.085, ease_k)
	think_limit = lerpf(4.0, 6.0, ease_k)
	Kit.fitted(set3d, "home/tableRound", Vector3(0, 0, 0), 2.4)
	Kit.fitted(set3d, "home/laptop", Vector3(0, 1.3, 0), 0.7, 0.5)
	Kit.fitted(set3d, "home/pottedPlant", Vector3(-3.6, 0, -1.6), 2.6)
	Kit.fitted(set3d, "home/bookcaseOpen", Vector3(3.4, 0, -2.0), 3.6, -0.3)
	hero = Kit.person(set3d, Vector3(-2.0, 0, 0.4), Color.WHITE, Color.BLACK, 1.4, hero_look)
	hero.rotation.y = PI / 2.6
	other = Kit.person(set3d, Vector3(2.0, 0, 0.4), Color.WHITE, Color.BLACK, 1.4, cfg.get("who", "male-g"))
	other.rotation.y = -PI / 2.6
	look(Vector3(0, 4.2, 11.5), Vector3(0, -0.6, 0))
	_next_deal()


func _next_deal() -> void:
	if deal >= DEALS:
		finish(3 if patience >= 0.45 else 2)
		return
	deal += 1
	final_round = deal >= DEALS
	goal = randf_range(0.12, 0.88)
	marks.clear()
	tries = 0
	think = 0.0
	offer = 0.5
	var names: Array = cfg.get("terms", ["Điều khoản 1", "Điều khoản 2", "Điều khoản 3"])
	info("%s · %d/%d" % [names[deal - 1], deal, DEALS])


func track() -> Rect2:
	var w := minf(size.x - 140.0, 600.0)
	return Rect2((size.x - w) / 2.0, size.y * 0.78, w, 28.0)


func _tick(delta: float) -> void:
	if lock > 0.0:
		lock -= delta
		return
	if tier >= 1:
		# Mức vừa trở lên: chần chừ lâu là họ sốt ruột.
		think += delta
		if think >= think_limit:
			think = 0.0
			patience -= cost * 0.6
			flash("Họ sốt ruột!", Kit.GOLD)
			_check_out()
	set_bar(bar_name, patience)


func _press(p: Vector2) -> void:
	if lock <= 0.0 and absf(p.y - track().get_center().y) < 130.0:
		dragging = true
		_drag(p, Vector2.ZERO)


func _drag(p: Vector2, _rel: Vector2) -> void:
	if dragging:
		var t := track()
		offer = clampf((p.x - t.position.x) / t.size.x, 0.0, 1.0)


func _release(_p: Vector2) -> void:
	if not dragging:
		return
	dragging = false
	if lock > 0.0:
		return
	tries += 1
	think = 0.0
	var d := offer - goal
	if absf(d) <= band / 2.0:
		closed += 1
		patience = minf(patience + 0.22, 1.0)
		hit(tries <= 3, "Chốt nhanh gọn!" if tries <= 3 else "Chốt!", Vector2(size.x / 2.0, size.y * 0.66))
		Kit.act(other, "emote-yes", false, true)
		Kit.act(hero, "emote-yes", false, true)
		lock = 1.0
		get_tree().create_timer(0.95).timeout.connect(_next_deal)
	else:
		patience -= cost
		marks.append([offer, signf(d)])
		var near := absf(d) < band * 1.6
		flash(("Hơi cao chút." if near else "Cao quá!") if d > 0.0 else ("Hơi thấp chút." if near else "Thấp quá!"), Kit.CORAL)
		sfx.play("drop")
		Kit.act(other, "emote-no", false, true)
		lock = 0.35
		if tier >= 2:
			# Mức khó: mỗi lần mặc cả hụt, họ đổi ý một chút.
			goal = clampf(goal + randf_range(-0.025, 0.025), 0.08, 0.92)
		_check_out()
	set_bar(bar_name, patience)


func _check_out() -> void:
	if patience <= 0.0 and not over:
		miss("Họ bỏ về!")
		finish(1 if closed >= 2 else 0)


func _paint() -> void:
	var t := track()
	var f := Kit.heavy()
	draw_style_box(Kit.card_box(Color.WHITE, 30, 0), t.grow_individual(34, 96, 34, 44))
	draw_style_box(Kit.box(Color("ece8f7"), 14, 0), t)
	for m in marks:
		var x: float = t.position.x + t.size.x * m[0]
		var c := Vector2(x, t.get_center().y)
		var dir: float = -m[1]
		draw_colored_polygon([c + Vector2(dir * 14, 0), c + Vector2(-dir * 8, -12), c + Vector2(-dir * 8, 12)], Kit.CORAL)
	var h := Vector2(t.position.x + t.size.x * offer, t.get_center().y)
	draw_circle(h, 30.0, Kit.INK)
	draw_circle(h, 24.0, Kit.GOLD if dragging else Color.WHITE)
	var lo: float = cfg.get("lo", 0.0)
	var hi: float = cfg.get("hi", 100.0)
	var value := "%d %s" % [int(round(lerpf(lo, hi, offer))), cfg.get("unit", "%")]
	draw_string(f, Vector2(t.position.x, t.position.y - 40), value, HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 40, Kit.INK)
	draw_string(f, Vector2(t.position.x - 20, t.position.y + 64), "Lần ra giá: %d" % tries, HORIZONTAL_ALIGNMENT_CENTER, t.size.x + 40, 22, Kit.MUTED)
	if tier >= 1 and lock <= 0.0:
		draw_arc(Vector2(t.end.x + 4, t.position.y - 56), 16, -PI / 2, -PI / 2 + TAU * (1.0 - think / think_limit), 24, Kit.CORAL, 6.0, true)
	draw_string(f, Vector2(0, size.y * 0.92), "KÉO ĐỂ RA GIÁ · BUÔNG ĐỂ CHỐT", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
