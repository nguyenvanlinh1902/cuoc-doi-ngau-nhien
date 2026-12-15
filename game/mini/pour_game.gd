class_name PourGame
extends MiniGame
## Rót vừa phải: đặt ngón tay rồi kéo lên để nghiêng chai, kéo xuống để dựng lại.
## Nghiêng mạnh thì rót nhanh nhưng sủi bọt. Buông tay khi mực bia (kể cả bọt) nằm trong vạch.

const ROUNDS := 5
var round_i := 0
var hits := 0
var level := 0.0
var froth := 0.0
var tilt := 0.0
var target := 0.5
var band := 0.15
var rate := 0.7
var sober := 1.0
var harmony := 1.0
var lock := 0.0
var pouring := false
var beer: MeshInstance3D
var foam: MeshInstance3D
var bottle := Node3D.new()
var stream: MeshInstance3D
var base_target := 0.5
var nudge := 0.0
var nudge_at := 2.0


func _setup() -> void:
	demo = "drag_v"
	head(cfg.get("title", "Cuộc nhậu · Rót vừa phải"), "Kéo ngón tay lên để nghiêng chai, kéo xuống để dựng lại. Buông khi bia vừa tới vạch xanh. Rót vội thì sủi bọt.")
	add_bar("Tỉnh táo", Kit.TEAL)
	add_bar("Hòa khí", Kit.GOLD)
	band = lerpf(0.10, 0.2, ease_k)
	rate = lerpf(0.85, 0.6, ease_k)
	Kit.cyl(set3d, 2.6, 0.2, Vector3(0, 1.4, 0), Color("b07a4f"), -1.0, 32)
	Kit.cyl(set3d, 0.3, 1.4, Vector3(0, 0.7, 0), Color("8a5a3c"))
	for i in 4:
		var a := PI + (i - 1.5) * 0.62
		var p := Kit.person(set3d, Vector3(sin(a) * 3.4, 0, cos(a) * 3.4), Color.WHITE, Color.BLACK, 1.4, ["male-a", "female-b", "male-e", "female-e"][i])
		p.rotation.y = a + PI
	Kit.cyl(set3d, 0.5, 1.5, Vector3(0, 2.25, 0.9), Color(0.85, 0.95, 1.0, 0.28))
	beer = Kit.cyl(set3d, 0.44, 1.4, Vector3(0, 1.55, 0.9), Color("f2a51e"))
	foam = Kit.cyl(set3d, 0.46, 0.14, Vector3(0, 1.6, 0.9), Color.WHITE)
	Kit.cyl(set3d, 0.54, 0.06, Vector3(0, 3.02, 0.9), Color(1, 1, 1, 0.55))
	set3d.add_child(bottle)
	bottle.position = Vector3(1.25, 3.7, 0.9)
	Kit.cyl(bottle, 0.26, 1.1, Vector3(0, 0, 0), Color("2f7d4a"))
	Kit.cyl(bottle, 0.1, 0.55, Vector3(0, 0.8, 0), Color("2f7d4a"), 0.09)
	Kit.cube(bottle, Vector3(0.54, 0.4, 0.02), Vector3(0, 0, 0.26), Color("f6e3c5"))
	stream = Kit.cyl(set3d, 0.05, 1.0, Vector3(0.1, 3.0, 0.9), Color("f2a51e"))
	var dishes := ["food/pizza", "food/meat-cooked", "food/glass", "food/soda-glass", "food/plate-dinner"]
	for i in dishes.size():
		var a := i * 1.2 + 1.9
		Kit.fitted(set3d, dishes[i], Vector3(cos(a) * 1.8, 1.5, sin(a) * 1.4 - 0.5), 0.75 if i % 2 == 0 else 0.55, a)
	look(Vector3(0, 5.2, 9.0), Vector3(0, 1.5, 0))
	_next_round()


func _next_round() -> void:
	if sober <= 0.0 or harmony <= 0.0:
		finish(0)
		return
	if round_i >= ROUNDS:
		finish(stars_for(hits, 5, 4, 3))
		return
	round_i += 1
	final_round = round_i >= ROUNDS
	level = 0.0
	froth = 0.0
	tilt = 0.0
	pouring = false
	base_target = randf_range(0.42, 0.8)
	target = base_target
	nudge_at = time + randf_range(0.8, 1.6)
	lock = 0.25
	info("Lượt %d/%d" % [round_i, ROUNDS])


func _tick(delta: float) -> void:
	if lock > 0.0:
		lock -= delta
	elif pouring:
		if tier >= 1:
			# Mức vừa: ly bị xê dịch, vạch đích trôi nhẹ.
			target = base_target + 0.07 * sin(time * 2.2)
		if tier >= 2 and time >= nudge_at:
			# Mức khó: bạn nhậu huých tay, chai nghiêng thêm trong chốc lát.
			nudge_at = time + randf_range(1.2, 2.0)
			nudge = 0.4
			_shake = 0.12
			flash("Bị huých tay!", Kit.GOLD)
		nudge = maxf(nudge - delta * 1.2, 0.0)
		tilt = clampf((press_start.y - press_pos.y) / 260.0 + nudge, 0.0, 1.0)
		level += rate * (1.0 + 0.12 * round_i) * pow(tilt, 1.4) * delta
		# Rót quá nghiêng thì sủi bọt; bọt cũng tính vào mực trong ly.
		froth = clampf(froth + (maxf(tilt - 0.65, 0.0) * 0.9 - 0.04) * delta, 0.0, 0.3)
		if level + froth >= 1.0:
			_judge()
	bottle.rotation.z = lerpf(bottle.rotation.z, 0.3 + tilt * 1.6, 0.3)
	stream.visible = pouring and tilt > 0.08 and lock <= 0.0
	stream.scale.x = 0.6 + tilt
	stream.scale.z = 0.6 + tilt
	beer.scale.y = maxf(level, 0.02)
	beer.position.y = 1.55 + 0.7 * beer.scale.y
	foam.scale.y = 1.0 + froth * 14.0
	foam.position.y = 1.55 + 1.4 * beer.scale.y + 0.07 * foam.scale.y


func _press(_p: Vector2) -> void:
	if lock <= 0.0:
		pouring = true


func _release(_p: Vector2) -> void:
	if pouring and level > 0.02:
		_judge()
	pouring = false
	tilt = 0.0


func _judge() -> void:
	pouring = false
	tilt = 0.0
	lock = 0.9
	var total := level + froth
	if absf(total - target) <= band / 2.0:
		hits += 1
		var exact := absf(total - target) <= band / 5.0 and froth < 0.05
		hit(exact, "Chuẩn từng giọt!" if exact else "Vừa đẹp!")
	elif total > target:
		sober -= 0.36
		miss("Trào bọt rồi!" if froth > 0.1 else "Quá chén!")
	else:
		harmony -= 0.36
		miss("Chưa nể mặt!")
	set_bar("Tỉnh táo", sober)
	set_bar("Hòa khí", harmony)
	get_tree().create_timer(0.85).timeout.connect(_next_round)


func _paint() -> void:
	var r := vgauge(level + froth, target - band / 2.0, target + band / 2.0, Color("f2a51e"))
	draw_style_box(Kit.box(Color(Kit.NIGHT, 0.7), 20, 0), Rect2(40, r.position.y, 56, r.size.y))
	draw_style_box(Kit.box(Kit.GOLD, 16, 0), Rect2(46, r.position.y + r.size.y * (1.0 - tilt) - 22, 44, 44))
	var f := Kit.heavy()
	draw_string(f, Vector2(20, r.position.y - 16), "NGHIÊNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(f, Vector2(0, size.y * 0.86), "KÉO LÊN ĐỂ RÓT · BUÔNG ĐỂ DỪNG", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
