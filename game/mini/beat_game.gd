class_name BeatGame
extends MiniGame
## Vuốt đúng nhịp: vòng ngoài co lại, đúng lúc nó khít vòng trong thì vuốt theo hướng mũi tên
## (hoặc chạm nếu là chấm tròn). Sai hướng hay lệch nhịp đều mất lòng khán giả.

const BEATS := 9
const DIRS := [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
var beat_times: Array = []
var beat_dirs: Array = []
var judged := 0
var hits := 0
var window := 0.18
var crowd := 0.5
var hero: Node3D
var fans: Array = []


func _setup() -> void:
	demo = "swipe"
	head(cfg.get("title", "Sân khấu"), cfg.get("hint", "Khi vòng ngoài co khít vòng trong: vuốt theo mũi tên, hoặc chạm nếu là chấm tròn."))
	add_bar("Khán giả", Kit.GOLD, crowd)
	window = lerpf(0.13, 0.26, ease_k)
	var t := 1.4
	for i in BEATS:
		beat_times.append(t)
		var pool: Array = [Vector2.ZERO]
		if tier >= 1:
			pool = [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT]
		if tier >= 2:
			pool = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
		beat_dirs.append(Vector2.ZERO if i < 2 else pool[randi() % pool.size()])
		t += 1.25 - i * 0.04
	Kit.cube(set3d, Vector3(7.0, 0.6, 3.4), Vector3(0, 0.3, -1.0), Color("7a4b3a"))
	Kit.cube(set3d, Vector3(7.4, 4.6, 0.2), Vector3(0, 2.6, -2.8), Color("a83246"))
	hero = Kit.person(set3d, Vector3(0, 0.6, -0.8), Color.WHITE, Color.BLACK, 1.4, hero_look)
	for x in [-2.6, 2.6]:
		Kit.cyl(set3d, 1.2, 4.2, Vector3(x * 0.6, 2.7, -0.8), Color(1.0, 0.95, 0.7, 0.16), 0.1)
	for i in 7:
		fans.append(Kit.person(set3d, Vector3(-3.3 + i * 1.1, 0, 2.6 + (i % 2) * 0.7), Color.WHITE, Color.BLACK, 0.95, ["female-a", "male-b", "female-e", "male-f", "female-b", "male-a", "female-f"][i]))
		fans[i].rotation.y = PI
	look(Vector3(0, 5.2, 10.5), Vector3(0, 0.6, 0))
	info("Nhịp 1/%d" % BEATS)


func _tick(_delta: float) -> void:
	if judged < BEATS and time > beat_times[judged] + window:
		_judge(false, false, "Lỡ nhịp!")
	for i in fans.size():
		fans[i].position.y = absf(sin(time * 5.0 + i)) * 0.25 * crowd


func _release(p: Vector2) -> void:
	if judged >= BEATS:
		return
	var diff := absf(time - beat_times[judged])
	if diff > 0.5:
		return
	var v := p - press_start
	var dir := Vector2.ZERO
	if v.length() > 45.0:
		dir = Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
	if dir != beat_dirs[judged]:
		_judge(false, false, "Sai hướng!")
	elif diff <= window:
		_judge(true, diff <= window / 2.0, "")
	else:
		_judge(false, false, "Lệch nhịp!")


func _judge(ok: bool, exact: bool, why: String) -> void:
	final_round = judged >= BEATS - 1
	var dir: Vector2 = beat_dirs[judged]
	judged += 1
	if ok:
		hits += 1
		crowd += 0.08
		hit(exact, "Đúng nhịp!" if exact else "Hay!", Vector2(size.x / 2.0, size.y * 0.7))
		Kit.act(hero, "emote-yes" if dir == Vector2.ZERO else "jump", false, true)
		var tw := create_tween()
		tw.tween_property(hero, "position", Vector3(dir.x * 1.2, 0.6 + (0.9 if dir.y < 0 else 0.3), -0.8 + maxf(dir.y, 0.0)), 0.14)
		tw.tween_property(hero, "position", Vector3(0, 0.6, -0.8), 0.2)
	else:
		crowd -= 0.13
		miss(why)
	set_bar("Khán giả", crowd)
	info("Nhịp %d/%d" % [mini(judged + 1, BEATS), BEATS])
	if judged >= BEATS:
		finish(stars_for(hits, 8, 6, 4))


func _paint() -> void:
	var c := Vector2(size.x / 2.0, size.y * 0.78)
	draw_circle(c, 78, Color(Kit.NIGHT, 0.6))
	draw_arc(c, 78, 0, TAU, 48, Color.WHITE, 8.0, true)
	if judged >= BEATS:
		return
	var dir: Vector2 = beat_dirs[judged]
	if dir == Vector2.ZERO:
		draw_circle(c, 22, Kit.GOLD)
	else:
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon([c + dir * 46, c - dir * 14 + side * 36, c - dir * 14 - side * 36], Kit.GOLD)
		draw_line(c - dir * 44, c - dir * 10, Kit.GOLD, 26.0)
	var dt: float = beat_times[judged] - time
	if dt < 1.3:
		var rad := 78.0 + maxf(dt, -0.3) * 170.0
		draw_arc(c, maxf(rad, 10.0), 0, TAU, 48, Kit.GOLD if absf(dt) > window else Color("8be29a"), 10.0, true)
