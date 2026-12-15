class_name CatchGame
extends MiniGame
## Hứng đồ rơi: kéo ngón tay sang hai bên, nhân vật chạy theo. Hứng quả lành, né đá và cành khô.
## Quả rơi xuống đất gây tiếng động; hứng nhầm đá cũng vậy.

const TOTAL := 16
var hero: Node3D
var target_x := 0.0
var drops: Array = []
var spawned := 0
var next_at := 0.6
var caught := 0
var fruit_total := 0
var quiet := 1.0
var fall := 4.0
var gap := 1.0
var bar_name := "Im lặng"


func _setup() -> void:
	demo = "drag_h"
	bar_name = cfg.get("bar", bar_name)
	head(cfg.get("title", "Hứng ổi"), cfg.get("hint", "Kéo ngón tay sang trái, phải để chạy hứng ổi. Né đá. Để ổi rơi xuống đất là chó sủa."))
	add_bar(bar_name, Kit.TEAL)
	fall = lerpf(6.2, 3.8, ease_k)
	gap = lerpf(0.75, 1.15, ease_k)
	Kit.model(set3d, "nature/tree_oak", Vector3(0, 0, -1.6), 6.5)
	for i in 8:
		Kit.model(set3d, "suburb/fence", Vector3(-4.2 + i * 1.2, 0, -2.6), 2.5)
	Kit.model(set3d, "suburb/building-type-a", Vector3(-4.6, 0, -5.5), 3.2, 0.4)
	Kit.model(set3d, "nature/plant_bush", Vector3(3.6, 0, -1.2), 3.0)
	hero = Kit.person(set3d, Vector3(0, 0, 1.4), Color.WHITE, Color.BLACK, 1.25, hero_look)
	Kit.cyl(hero, 0.42, 0.3, Vector3(0, 0.95, 0.35), Color("c98a4b"), 0.5, 12)
	look(Vector3(0, 5.5, 16.5), Vector3(0, 3.6, 0))
	info("0 quả")


func _press(p: Vector2) -> void:
	_drag(p, Vector2.ZERO)


func _drag(p: Vector2, _rel: Vector2) -> void:
	target_x = clampf(ground_point(p, 0.0).x, -3.4, 3.4)


func _tick(delta: float) -> void:
	var before := hero.position.x
	hero.position.x = move_toward(hero.position.x, target_x, 11.0 * delta)
	var moving := absf(hero.position.x - before) > 0.002
	if moving != hero.get_meta("run", false):
		hero.set_meta("run", moving)
		Kit.act(hero, "walk" if moving else "idle")
	if moving:
		hero.rotation.y = lerp_angle(hero.rotation.y, PI / 2 * signf(target_x - before), 0.3)
	if spawned < TOTAL and time >= next_at:
		_spawn()
	for d in drops.duplicate():
		d.node.position.y -= fall * d.fast * (1.0 + time * 0.02) * delta
		d.node.position.x = clampf(d.node.position.x + d.drift * delta, -3.3, 3.3)
		d.node.rotation.z += 3.0 * delta
		if d.node.position.y < 1.9 and absf(d.node.position.x - hero.position.x) < 0.8:
			_land(d, true)
		elif d.node.position.y < 0.2:
			_land(d, false)
	if quiet <= 0.0:
		miss("Chó sủa ầm lên!")
		finish(0)
	elif spawned >= TOTAL and drops.is_empty():
		finish(stars_for(caught, fruit_total - 1, fruit_total - 3, fruit_total - 6))


func _spawn() -> void:
	spawned += 1
	final_round = spawned > TOTAL - 3
	next_at = time + gap * randf_range(0.7, 1.2)
	var bad := spawned > 2 and randf() < (0.2 if tier == 0 else (0.28 if tier == 1 else 0.36))
	if not bad:
		fruit_total += 1
	var n := Kit.fitted(set3d, "nature/stone_smallB" if bad else cfg.get("fruit", "food/apple"), Vector3(randf_range(-3.2, 3.2), 9.0, 1.4), 0.7)
	# Mức vừa trở lên: gió thổi, quả rơi xiên. Mức khó: có quả rơi nhanh gấp rưỡi.
	drops.append({"node": n, "bad": bad, "drift": randf_range(-1.6, 1.6) if tier >= 1 else 0.0, "fast": 1.5 if (tier >= 2 and randf() < 0.3) else 1.0})


func _land(d: Dictionary, in_basket: bool) -> void:
	drops.erase(d)
	var at := cam.unproject_position(d.node.global_position)
	d.node.queue_free()
	if in_basket and not d.bad:
		caught += 1
		hit(true, "Hứng được!", at)
		info("%d quả" % caught)
	elif in_basket:
		quiet -= 0.3
		miss("Ối, đá!")
	elif not d.bad:
		quiet -= 0.2
		miss("Bịch!")
	set_bar(bar_name, quiet)


func _paint() -> void:
	draw_string(Kit.heavy(), Vector2(0, size.y * 0.9), "KÉO SANG TRÁI · PHẢI ĐỂ HỨNG", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
