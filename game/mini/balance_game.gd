class_name BalanceGame
extends MiniGame
## Giữ thăng bằng: gió đẩy lệch, giữ nửa trái hoặc nửa phải màn hình để kéo lại vào vùng an toàn.

const DURATION := 14.0
var x := 0.0
var vx := 0.0
var safe := 0.45
var grit := 1.0
var beam := Node3D.new()
var streak := 0.0
var gust_at := 3.0
var gust_push := 0.0
var _acc := 0.0
var phases := [randf() * TAU, randf() * TAU, randf() * TAU]


func _setup() -> void:
	demo = "drag_h"
	head(cfg.get("title", "Giữ thăng bằng"), cfg.get("hint", "Gió đẩy bạn lệch. Đặt ngón tay rồi kéo sang trái hoặc phải để ghì lại vào vùng xanh."))
	add_bar(cfg.get("bar", "Vững vàng"), Kit.TEAL)
	safe = lerpf(0.30, 0.58, ease_k)
	set3d.add_child(beam)
	beam.position = Vector3(0, 1.2, 0)
	Kit.cube(beam, Vector3(5.0, 0.2, 1.0), Vector3.ZERO, Color("b07a4f"))
	Kit.person(beam, Vector3(0, 0.1, 0), Color.WHITE, Color.BLACK, 1.5, hero_look).name = "Hero"
	Kit.cyl(set3d, 0.5, 1.2, Vector3(0, 0.6, 0), Color("8a5a3c"), 0.2)
	match cfg.get("scene", ""):
		"storm":
			Kit.model(set3d, "suburb/building-type-a", Vector3(-3.4, 0, -2.6), 3.4, 0.5)
			for i in 14:
				var d := Kit.cube(set3d, Vector3(0.04, 0.9, 0.04), Vector3(-5 + i * 0.8, 3.0 + (i % 3), -1.0 + (i % 4) * 0.5), Color(0.8, 0.9, 1.0, 0.7))
				d.rotation.z = 0.4
		"mountain":
			Kit.cyl(set3d, 3.2, 5.5, Vector3(-3.0, 2.7, -3.5), Color("8e9aa8"), 0.0, 6)
			Kit.cyl(set3d, 2.6, 4.2, Vector3(3.2, 2.1, -3.0), Color("a3b08f"), 0.0, 6)
			Kit.ball(set3d, 0.9, Vector3(-3.0, 5.4, -3.5), Color.WHITE)
			Kit.model(set3d, "nature/tree_cone", Vector3(3.6, 0, -0.8), 2.6)
			Kit.model(set3d, "nature/rock_largeA", Vector3(-3.4, 0, 0.2), 2.4)
		_:
			Kit.model(set3d, "nature/tree_oak", Vector3(3.2, 0, -2.0), 4.0)
			for i in 9:
				Kit.cube(set3d, Vector3(0.25, 1.6, 0.1), Vector3(-4 + i * 1.0, 0.8, -1.4), Color("f3e2bd"))
	look(Vector3(0, 4.6, 10.0), Vector3(0, 0.8, 0))


func _tick(delta: float) -> void:
	var gust := 1.0 + time / DURATION * 0.9
	var wind := (sin(time * 1.3 + phases[0]) + 0.7 * sin(time * 2.9 + phases[1]) + 0.4 * sin(time * 5.3 + phases[2])) * 1.25 * gust
	if tier >= 1 and time >= gust_at:
		# Mức vừa trở lên: thỉnh thoảng có cơn giật mạnh về một phía.
		gust_at = time + (randf_range(2.2, 3.4) if tier == 1 else randf_range(1.9, 2.9))
		gust_push = (1.0 if randf() < 0.5 else -1.0) * (3.0 if tier == 1 else 3.5)
		flash("Gió giật!", Kit.GOLD)
		_shake = 0.15
	gust_push = move_toward(gust_push, 0.0, 6.0 * delta)
	wind += gust_push
	var push := 0.0
	if held:
		# Ngón tay càng xa giữa màn hình thì ghì càng mạnh.
		push = clampf((press_pos.x - size.x / 2.0) / (size.x * 0.32), -1.0, 1.0) * 4.2
	vx += (wind + push - vx * 1.6) * delta
	x = clampf(x + vx * delta, -1.0, 1.0)
	if absf(x) >= 1.0:
		vx = 0.0
	final_round = time >= DURATION - 4.0
	if absf(x) > safe:
		if streak > 0.0:
			_shake = 0.2
			sfx.play("miss")
		streak = 0.0
		combo = 0
		grit -= 0.42 * delta
		set_bar(cfg.get("bar", "Vững vàng"), grit)
	else:
		# Càng trụ lâu trong vùng xanh, điểm mỗi giây càng cao.
		var before := int(streak)
		streak += delta
		_acc += 50.0 * delta * (1.0 + minf(streak, 6.0) * 0.25) * (2.0 if final_round else 1.0)
		score = int(_acc)
		combo = int(streak)
		if int(streak) > before:
			sfx.play("tick", 1.0 + minf(streak, 8.0) * 0.05)
	beam.rotation.z = -x * 0.42
	beam.get_node("Hero").position.x = x * 1.6
	info("%d giây" % ceili(maxf(DURATION - time, 0.0)))
	if grit <= 0.0:
		flash("Ngã rồi!", Kit.CORAL)
		finish(0)
	elif time >= DURATION:
		flash("Trụ vững!", Color("8be29a"))
		finish(3 if grit > 0.66 else (2 if grit > 0.33 else 1))


func _paint() -> void:
	gauge((x + 1.0) / 2.0, (1.0 - safe) / 2.0, (1.0 + safe) / 2.0)
	var f := get_theme_default_font()
	draw_string(f, Vector2(48, size.y * 0.74 + 120), "KÉO SANG TRÁI", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	draw_string(f, Vector2(0, size.y * 0.74 + 120), "KÉO SANG PHẢI", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 48, 26, Color.WHITE)
