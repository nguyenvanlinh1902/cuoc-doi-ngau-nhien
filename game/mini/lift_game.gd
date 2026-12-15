class_name LiftGame
extends MiniGame
## Nâng tạ bằng lực giữ: giữ tay thì thanh tạ lên, nhả thì rơi. Phải giữ thanh tạ trong
## vùng xanh (vùng này trôi lên xuống) cho tới khi đầy thanh "hiệp". Ra ngoài thì tụt thể lực.

const REPS := 5
var rep := 0
var done_reps := 0
var h := 0.15
var vel := 0.0
var zone := 0.25
var zone_c := 0.5
var fill := 0.0
var clean := true
var rep_time := 0.0
var stamina := 1.0
var barbell := Node3D.new()
var lifter: Node3D
var jolt_at := 3.0
var live_zone := 0.25


func _setup() -> void:
	demo = "hold"
	head(cfg.get("title", "Phòng gym · Nâng tạ"), cfg.get("hint", "Giữ tay để nâng, nhả để hạ. Ghìm thanh tạ trong vùng xanh cho tới khi xong hiệp."))
	add_bar("Thể lực", Kit.CORAL)
	add_bar("Hiệp này", Kit.TEAL, 0.0)
	zone = lerpf(0.26, 0.4, ease_k)
	lifter = Kit.person(set3d, Vector3(0, 0, 0), Color.WHITE, Color.BLACK, 1.5, hero_look)
	Kit.act(lifter, "holding-both")
	set3d.add_child(barbell)
	var rod := Kit.cyl(barbell, 0.07, 3.6, Vector3.ZERO, Color("c9ccd6"))
	rod.rotation.z = PI / 2
	for x in [-1.5, 1.5]:
		for k in 2:
			var d := Kit.cyl(barbell, 0.55 - k * 0.12, 0.16, Vector3(x + signf(x) * k * 0.18, 0, 0), [Kit.INK, Kit.CORAL][k])
			d.rotation.z = PI / 2
	Kit.cube(set3d, Vector3(5.0, 3.6, 0.2), Vector3(0, 1.8, -2.4), Color("bfe3ee"))
	Kit.cube(set3d, Vector3(1.0, 0.4, 2.2), Vector3(-3.4, 0.5, 0), Color("5b5f6e"))
	for i in 3:
		Kit.ball(set3d, 0.3, Vector3(2.6 + i * 0.7, 0.3, 0.8), [Kit.GOLD, Kit.CORAL, Kit.TEAL][i])
	look(Vector3(0, 3.6, 10.0), Vector3(0, 0.9, 0))
	info("Hiệp 1/%d" % REPS)


func _tick(delta: float) -> void:
	rep_time += delta
	# Vùng xanh trôi; mỗi hiệp trôi nhanh hơn và thanh tạ nặng hơn.
	zone_c = 0.5 + 0.28 * sin(time * (0.9 + rep * 0.22))
	var z := zone * (1.0 - 0.25 * fill) if tier >= 1 else zone
	if tier >= 2 and time >= jolt_at:
		# Mức khó: tạ thỉnh thoảng giật xuống, phải ghì lại ngay.
		jolt_at = time + randf_range(1.6, 2.8)
		vel -= 1.0
		_shake = 0.15
		flash("Giật!", Kit.GOLD)
	vel += ((2.6 if held else -2.0 - rep * 0.15) - vel * 2.2) * delta
	h = clampf(h + vel * delta, 0.0, 1.0)
	if h <= 0.0 or h >= 1.0:
		vel = 0.0
	barbell.position = Vector3(0, 1.1 + h * 2.0, 0.75)
	live_zone = z
	if absf(h - zone_c) <= z / 2.0:
		fill += delta / 1.7
	else:
		clean = false
		stamina -= 0.15 * delta
		fill = maxf(fill - 0.25 * delta, 0.0)
	set_bar("Thể lực", stamina)
	set_bar("Hiệp này", fill)
	if fill >= 1.0:
		final_round = rep >= REPS - 1
		done_reps += 1
		hit(clean, "Hiệp sạch!" if clean else "Xong hiệp!")
		_next_rep()
	elif rep_time > 7.0:
		miss("Hết giờ hiệp!")
		_next_rep()
	if stamina <= 0.0:
		miss("Kiệt sức!")
		finish(stars_for(done_reps, 5, 4, 3))


func _next_rep() -> void:
	rep += 1
	fill = 0.0
	clean = true
	rep_time = 0.0
	info("Hiệp %d/%d" % [mini(rep + 1, REPS), REPS])
	if rep >= REPS:
		finish(stars_for(done_reps, 5, 4, 3))


func _paint() -> void:
	vgauge(h, zone_c - live_zone / 2.0, zone_c + live_zone / 2.0)
	draw_string(Kit.heavy(), Vector2(0, size.y * 0.86), "GIỮ ĐỂ NÂNG · NHẢ ĐỂ HẠ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
