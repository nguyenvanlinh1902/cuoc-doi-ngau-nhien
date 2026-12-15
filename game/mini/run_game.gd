class_name RunGame
extends MiniGame
## Chạy ba làn: vuốt trái, phải để đổi làn, vuốt lên để nhảy qua khúc gỗ. Tránh đá, nhặt sao.

const LANES := [-1.7, 0.0, 1.7]
const DURATION := 18.0
var hero: Node3D
var lane := 1
var jump_t := -1.0
var things: Array = []
var next_at := 0.8
var speed := 11.0
var gap := 1.1
var grit := 1.0
var hurt := 0
var swiped := false
var duck_t := -1.0
var bar_name := "Sức bền"


func _setup() -> void:
	demo = "swipe"
	bar_name = cfg.get("bar", bar_name)
	var how := "Vuốt trái, phải để đổi làn, tránh chướng ngại và nhặt sao."
	if tier >= 1:
		how += " Gặp khúc gỗ thì vuốt lên để nhảy."
	if tier >= 2:
		how += " Gặp cành thấp thì vuốt xuống để cúi."
	head(cfg.get("title", "Leo núi"), how)
	add_bar(bar_name, Kit.CORAL)
	add_bar("Quãng đường", Kit.TEAL, 0.0)
	speed = lerpf(15.0, 10.0, ease_k)
	gap = lerpf(0.8, 1.2, ease_k)
	Kit.cube(set3d, Vector3(6.0, 0.1, 80.0), Vector3(0, 0.04, -30.0), cfg.get("road", Color("c9a779")))
	for x in [-0.85, 0.85]:
		Kit.cube(set3d, Vector3(0.08, 0.02, 80.0), Vector3(x, 0.1, -30.0), Color("e9d3aa"))
	if cfg.get("hills", true):
		Kit.cyl(set3d, 9.0, 12.0, Vector3(-9.0, 5.0, -42.0), Color("8e9aa8"), 0.0, 6)
		Kit.cyl(set3d, 7.0, 9.0, Vector3(8.0, 4.0, -40.0), Color("a3b08f"), 0.0, 6)
	hero = Kit.person(set3d, Vector3(0, 0, 0), Color.WHITE, Color.BLACK, 1.0, hero_look)
	hero.rotation.y = PI
	_run_anim()
	look(Vector3(0, 6.6, 10.5), Vector3(0, 0.8, -7.0))


func _press(_p: Vector2) -> void:
	swiped = false


func _drag(p: Vector2, _rel: Vector2) -> void:
	if swiped:
		return
	var v := p - press_start
	if v.length() < 42.0:
		return
	swiped = true
	if absf(v.x) > absf(v.y):
		lane = clampi(lane + int(signf(v.x)), 0, 2)
		sfx.play("tick")
	elif v.y > 0.0 and tier >= 2 and jump_t < 0.0:
		duck_t = 0.0
		Kit.act(hero, "crouch", false)
		sfx.play("tick")
	elif v.y < 0.0 and jump_t < 0.0:
		jump_t = 0.0
		Kit.act(hero, "jump", false)
		sfx.play("hit")


func _tick(delta: float) -> void:
	hero.position.x = lerpf(hero.position.x, LANES[lane], 0.28)
	if jump_t >= 0.0:
		jump_t += delta
		hero.position.y = maxf(sin(jump_t / 0.62 * PI) * 1.7, 0.0)
		if jump_t >= 0.62:
			jump_t = -1.0
			hero.position.y = 0.0
			_run_anim()
	if duck_t >= 0.0:
		duck_t += delta
		hero.scale.y = 0.6
		if duck_t >= 0.7:
			duck_t = -1.0
			hero.scale.y = 1.0
			_run_anim()
	final_round = time > DURATION - 4.0
	if time >= next_at and time < DURATION - 1.5:
		_spawn_row()
	var v := speed * (1.0 + time / DURATION * 0.35)
	for t in things.duplicate():
		t.node.position.z += v * delta
		if t.kind == "tree":
			if t.node.position.z > 9.0:
				things.erase(t)
				t.node.queue_free()
			continue
		if not t.done and absf(t.node.position.z) < 0.7 and t.lane == lane:
			t.done = true
			if t.kind == "star":
				hit(true, "Sao!", cam.unproject_position(t.node.global_position))
				t.node.visible = false
			elif t.kind == "log" and hero.position.y > 0.55:
				hit(false, "Nhảy đẹp!")
			elif t.kind == "branch" and duck_t >= 0.0:
				hit(false, "Cúi kịp!")
			else:
				hurt += 1
				grit -= 0.34
				miss("Vấp rồi!")
				set_bar(bar_name, grit)
		if t.node.position.z > 9.0:
			things.erase(t)
			t.node.queue_free()
	set_bar("Quãng đường", time / DURATION)
	info("%d%%" % int(clampf(time / DURATION, 0.0, 1.0) * 100))
	if grit <= 0.0:
		finish(0)
	elif time >= DURATION:
		flash(cfg.get("goal", "Tới đỉnh!"), Color("8be29a"))
		finish(3 if hurt == 0 else (2 if hurt == 1 else 1))


func _spawn_row() -> void:
	next_at = time + gap * randf_range(0.8, 1.15)
	var lanes := [0, 1, 2]
	lanes.shuffle()
	var blocked := 2 if randf() < 0.35 else 1
	for i in blocked:
		var kind := "rock"
		if tier >= 1 and randf() < 0.4:
			kind = "log"
		elif tier >= 2 and randf() < 0.3:
			kind = "branch"
		var n: Node3D
		if kind == "branch":
			# Cành chắn ngang tầm đầu: phải vuốt xuống để cúi.
			n = Node3D.new()
			set3d.add_child(n)
			n.position = Vector3(LANES[lanes[i]], 0, -45.0)
			Kit.cube(n, Vector3(1.5, 0.22, 0.22), Vector3(0, 1.55, 0), Color("8a5a3c"))
			Kit.ball(n, 0.35, Vector3(0.5, 1.7, 0), Color("4fa35a"))
			Kit.cube(n, Vector3(0.14, 1.6, 0.14), Vector3(-0.75, 0.8, 0), Color("8a5a3c"))
		elif kind == "log":
			n = Kit.fitted(set3d, "nature/log", Vector3(LANES[lanes[i]], 0, -45.0), 1.5, PI / 2)
		else:
			n = Kit.fitted(set3d, cfg.get("rock", "nature/stone_tallB"), Vector3(LANES[lanes[i]], 0, -45.0), cfg.get("rock_dim", 1.7))
		things.append({"node": n, "kind": kind, "lane": lanes[i], "done": false})
	if randf() < 0.6:
		var s := Node3D.new()
		set3d.add_child(s)
		s.position = Vector3(LANES[lanes[2]], 1.0, -45.0)
		var star := Kit.cyl(s, 0.45, 0.12, Vector3.ZERO, Kit.GOLD, -1.0, 5)
		star.rotation.x = PI / 2
		things.append({"node": s, "kind": "star", "lane": lanes[2], "done": false})
	for x in [-4.6, 4.6]:
		if randf() < 0.7:
			var tr := Kit.fitted(set3d, cfg.get("side", "nature/tree_cone"), Vector3(x + randf_range(-0.6, 0.6), 0, -45.0), cfg.get("side_dim", 4.2), randf() * TAU if not cfg.has("side") else 0.0)
			things.append({"node": tr, "kind": "tree", "lane": -1, "done": true})


func _paint() -> void:
	draw_string(Kit.heavy(), Vector2(0, size.y * 0.9), "VUỐT TRÁI · PHẢI" if tier == 0 else ("VUỐT TRÁI · PHẢI · LÊN" if tier == 1 else "VUỐT TRÁI · PHẢI · LÊN · XUỐNG"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)


func _run_anim() -> void:
	Kit.act(hero, "sprint")
	var ap: AnimationPlayer = hero.get_meta("anim", null)
	if ap != null:
		ap.speed_scale = 1.2
