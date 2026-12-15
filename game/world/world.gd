class_name World
extends Node3D
## Hòn đảo nhỏ trôi giữa trời: cảnh đổi theo chặng đời, nhân vật lớn lên theo tuổi.
## Kéo ngang để xoay đảo, chạm để nhân vật nhảy. Xúc xắc 3D rơi xuống giữa đảo.

const SKIES := {
	0: [Color("3aa0ff"), Color("ffd98a")],
	1: [Color("2f9bff"), Color("ffe9a3")],
	2: [Color("2b7fff"), Color("a8e6ff")],
	3: [Color("3b5bdb"), Color("ffb38a")],
	4: [Color("ff7a45"), Color("ffd36b")],
	5: [Color("5a3fa8"), Color("ff9a62")],
}
const GRASS := {0: Color("7bd651"), 1: Color("7bd651"), 2: Color("5fc95a"), 3: Color("a9b6cc"), 4: Color("6fcb5f"), 5: Color("b5c94f")}
const SHIRTS := {1: Color("ffc857"), 2: Color("5b8def"), 3: Color("2ec4b6"), 4: Color("7a6ad8"), 5: Color("c98b6b")}

var orbit_speed := 0.12
var pivot := Node3D.new()
var cam := Camera3D.new()
var sky_mat := ProceduralSkyMaterial.new()
var island: MeshInstance3D
var rim: MeshInstance3D
var clouds := Node3D.new()
var stage_root := Node3D.new()
var hero: Node3D
var family := Node3D.new()
var die := Node3D.new()
var die_cube: MeshInstance3D
var die_label := Label3D.new()
var stage := -1
var _hero_key := ""
## Ngoại hình nhân vật chính của cuộc đời này (tên trong Kit.PEOPLE).
var hero_look := "male-d"
var _family_key := ""
var _drag := 0.0
var _busy := false
var _spinning := false
var _tap := false
var bubble := Label3D.new()
const HELLO := ["Chào!", "Hì hì!", "Sống tiếp nào!", "Hôm nay đẹp trời ghê."]


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	sky_mat.sun_angle_max = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("eef1ff")
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.0
	sun.light_color = Color("fff1d6")
	sun.shadow_blur = 2.0
	sun.shadow_opacity = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	add_child(sun)

	add_child(pivot)
	pivot.add_child(cam)
	cam.fov = 50
	cam.position = Vector3(0, 7.2, 14.5)
	cam.look_at(Vector3(0, -3.4, 0))
	cam.current = true

	island = Kit.cyl(self, 5.4, 0.5, Vector3(0, -0.25, 0), GRASS[1], -1.0, 48)
	rim = Kit.cyl(self, 5.5, 0.45, Vector3(0, -0.7, 0), GRASS[1].darkened(0.18), 5.3, 48)
	Kit.cyl(self, 3.6, 1.5, Vector3(0, -1.65, 0), Color("b97a4e"), 5.25, 14)
	Kit.cyl(self, 1.1, 2.0, Vector3(0, -3.3, 0), Color("8f5a3a"), 3.55, 10)
	for i in 9:
		var a := i * 0.7 + 0.3
		var kind: String = ["nature/plant_bush", "nature/stone_smallB", "nature/plant_bushLarge", "nature/grass_large", "nature/stone_smallA"][i % 5]
		Kit.model(self, kind, Vector3(cos(a) * 4.75, 0, sin(a) * 4.75), 1.8 + (i % 3) * 0.4, a)
	for i in 6:
		var cl := Node3D.new()
		var a := i * TAU / 6.0 + 0.4
		cl.position = Vector3(cos(a) * (10.0 + (i % 2) * 3.0), -1.5 - (i % 3) * 2.2, sin(a) * (10.0 + (i % 2) * 3.0))
		cl.scale = Vector3.ONE * (0.8 + (i % 3) * 0.3)
		clouds.add_child(cl)
		for k in 3:
			var puff := Kit.ball(cl, 1.0 - absi(k - 1) * 0.25, Vector3((k - 1) * 1.1, absi(k - 1) * -0.15, 0), Color.WHITE)
			puff.scale = Vector3(1.0, 0.72, 0.9)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	add_child(stage_root)
	add_child(family)

	cam.add_child(die)
	die.visible = false
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 1.1
	die_cube = Kit.mesh(die, bm, Vector3.ZERO, Color.WHITE)
	for p in [Vector3(0, 0, 0.56), Vector3(0.56, 0, 0), Vector3(0, 0.56, 0), Vector3(0, 0, -0.56), Vector3(-0.56, 0, 0), Vector3(0, -0.56, 0)]:
		Kit.ball(die_cube, 0.13, p, Kit.INK)
	die_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	die_label.no_depth_test = true
	die_label.font_size = 220
	die_label.outline_size = 40
	die_label.pixel_size = 0.008
	die_label.position = Vector3(0, 1.45, 0)
	die.add_child(die_label)
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.font = Kit.heavy()
	bubble.font_size = 80
	bubble.outline_size = 28
	bubble.pixel_size = 0.006
	bubble.modulate = Color.WHITE
	bubble.outline_modulate = Kit.INK
	bubble.visible = false
	add_child(bubble)
	set_stage(0, 0)


func _process(delta: float) -> void:
	pivot.rotation.y += orbit_speed * delta
	clouds.rotation.y -= 0.02 * delta
	if _spinning:
		die_cube.rotate_x(9.0 * delta)
		die_cube.rotate_y(13.0 * delta)
		die.position.y = -1.0 + 0.25 * sin(Time.get_ticks_msec() / 130.0)
	if hero:
		pass


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotation.y -= e.relative.x * 0.008
		_drag += absf(e.relative.x)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_drag = 0.0
			if _spinning:
				_tap = true
		elif _drag < 8.0 and not die.visible:
			hop()
			say(HELLO.pick_random())


## Dựng lại cảnh khi sang chặng mới; nhân vật đổi theo tuổi.
func set_stage(s: int, age: int) -> void:
	if s != stage:
		stage = s
		var sky: Array = SKIES[s]
		sky_mat.sky_top_color = sky[0]
		sky_mat.sky_horizon_color = sky[1]
		sky_mat.ground_horizon_color = sky[1]
		sky_mat.ground_bottom_color = sky[0].lightened(0.25)
		sky_mat.sky_curve = 0.25
		sky_mat.ground_curve = 0.12
		island.material_override = Kit.mat(GRASS[s])
		rim.material_override = Kit.mat(GRASS[s].darkened(0.18))
		for c in stage_root.get_children():
			c.queue_free()
		_build_stage(s)
		for c in stage_root.get_children():
			c.scale = Vector3.ONE * 0.01
			var target: Vector3 = c.get_meta("s", Vector3.ONE)
			var tw := create_tween()
			tw.tween_property(c, "scale", target, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(randf() * 0.3)
	_set_hero(s, age)


## Người thân hiện trên đảo: bạn đời và con cái.
func set_family(partner: bool, kids: int) -> void:
	var key := "%s-%d" % [partner, kids]
	if key == _family_key:
		return
	_family_key = key
	for c in family.get_children():
		c.queue_free()
	if partner:
		Kit.person(family, Vector3(1.1, 0, 2.5), Color.WHITE, Color.BLACK, 1.0, "male-a" if hero_look.begins_with("female") else "female-d").rotation.y = -0.3
	for i in mini(kids, 3):
		Kit.person(family, Vector3(-1.0 - i * 0.75, 0, 2.8), Color.WHITE, Color.BLACK, 0.55, ["female-b", "male-e", "female-f"][i]).rotation.y = 0.3


func hop() -> void:
	if _busy or hero == null:
		return
	_busy = true
	Kit.act(hero, "jump", false, true)
	var tw := create_tween()
	tw.tween_property(hero, "position:y", 0.9, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(hero, "position:y", 0.0, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): _busy = false)


## Nhân vật phản ứng với kết quả: nhảy mừng và gật đầu, hoặc lắc đầu.
func react(win: bool) -> void:
	if hero == null:
		return
	if win:
		hop()
	else:
		Kit.act(hero, "emote-no", false, true)


## Xúc xắc xoay trước mặt, chờ người chơi chạm để gieo (tự gieo sau 3 giây), rồi hiện điểm.
func roll_dice(value: int, win: bool) -> void:
	die.visible = true
	die.position = Vector3(0, -1.0, -9.0)
	die_label.text = ""
	_tap = false
	_spinning = true
	var waited := 0.0
	while not _tap and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_spinning = false
	var tw := create_tween()
	tw.tween_property(die, "position:y", 1.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(die_cube, "rotation", die_cube.rotation + Vector3(TAU, TAU * 2, 0), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(die, "position:y", -1.6, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished
	die_label.text = str(value)
	die_label.font = Kit.heavy()
	die_label.modulate = Color("3fd06f") if win else Kit.CORAL
	die_label.outline_modulate = Color.WHITE
	die_label.scale = Vector3.ONE * 0.2
	var t2 := create_tween()
	t2.tween_property(die_label, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.0).timeout
	die.visible = false


## Bong bóng lời nói ngắn phía trên đầu nhân vật.
func say(text: String) -> void:
	if hero == null:
		return
	bubble.text = text
	bubble.position = hero.position + Vector3(0, 2.2 * hero.scale.y + 0.3, 0)
	bubble.visible = true
	bubble.modulate.a = 1.0
	bubble.outline_modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.3)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.4)
	tw.parallel().tween_property(bubble, "outline_modulate:a", 0.0, 0.4)


## Tỉ lệ màn hình rộng/cao: màn càng rộng thì máy quay càng lùi và nhìn thẳng hơn.
func set_wide(aspect: float) -> void:
	var t := clampf((aspect - 0.6) / 1.2, 0.0, 1.0)
	cam.position = Vector3(0, 7.2, 14.5).lerp(Vector3(0, 6.0, 17.5), t)
	cam.look_at(Vector3(0, lerpf(-3.4, -1.2, t), 0))


func show_world(on: bool) -> void:
	visible = on
	if on:
		cam.current = true


# ---------- dựng cảnh ----------

func _set_hero(s: int, age: int) -> void:
	var size := 1.0
	if age < 3: size = 0.45
	elif age < 13: size = 0.62
	elif age < 18: size = 0.84
	var old := age >= 56
	var key := "%.2f-%s-%s" % [size, old, hero_look]
	if key == _hero_key:
		return
	_hero_key = key
	if hero:
		hero.queue_free()
	hero = Kit.person(self, Vector3(0, 0, 2.2), Color.WHITE, Color.BLACK, size, hero_look)
	if old:
		# Tuổi già: thêm cây gậy chống.
		Kit.model(hero, "chars/aid-cane", Vector3(0.55, 0, 0.25), 2.6)


func _put(n: Node3D) -> Node3D:
	n.set_meta("s", n.scale)
	return n


func _m(path: String, pos: Vector3, sc := 1.0, rot := 0.0) -> Node3D:
	return _put(Kit.model(stage_root, path, pos, sc, rot))


func _f(path: String, pos: Vector3, dim: float, rot := 0.0) -> Node3D:
	return _put(Kit.fitted(stage_root, path, pos, dim, rot))


func _flowers(center: Vector3, count: int, spread: float) -> void:
	for i in count:
		var a := i * 2.4
		var kind: String = ["flower_redA", "flower_yellowA", "flower_purpleA", "flower_yellowB", "flower_redB", "flower_purpleB"][i % 6]
		_m("nature/" + kind, center + Vector3(cos(a), 0, sin(a) * 0.6) * spread * (0.4 + 0.6 * fmod(i * 0.37, 1.0)), 2.4, a)


func _build_stage(s: int) -> void:
	var r := stage_root
	match s:
		0:
			_m("suburb/building-type-a", Vector3(0, 0, -1.6), 3.2)
			_m("nature/tree_oak", Vector3(-3.5, 0, 0.2), 2.6)
			_m("nature/tree_default", Vector3(3.5, 0, -0.9), 2.4, 1.0)
			_m("suburb/path-stones-long", Vector3(0.3, 0.02, 0.6), 4.0)
			_m("suburb/planter", Vector3(-1.9, 0, 0.4), 2.6)
			_flowers(Vector3(2.4, 0, 1.6), 6, 1.2)
			_f("home/bedSingle", Vector3(1.5, 0, 2.5), 1.5, 0.5)
			_f("home/bear", Vector3(0.5, 0, 2.9), 0.55, 0.3)
		1:
			_m("suburb/building-type-c", Vector3(-1.5, 0, -2.0), 3.2)
			_m("nature/tree_oak", Vector3(3.0, 0, -1.7), 3.0)
			_m("nature/tree_small", Vector3(-4.0, 0, 0.8), 2.4)
			for i in 4:
				_m("suburb/fence", Vector3(1.0 + i * 1.2, 0, -3.3), 2.5)
			_flowers(Vector3(-2.4, 0, 2.2), 8, 1.5)
			_m("nature/mushroom_redGroup", Vector3(3.9, 0, 0.3), 2.4)
			_put(Kit.ball(r, 0.28, Vector3(1.5, 0.28, 2.7), Kit.CORAL))
			var sw := _put(Node3D.new())
			r.add_child(sw)
			sw.position = Vector3(3.0, 0, 1.4)
			Kit.cube(sw, Vector3(0.1, 1.6, 0.1), Vector3(-0.6, 0.8, 0), Color("8a5a3c"))
			Kit.cube(sw, Vector3(0.1, 1.6, 0.1), Vector3(0.6, 0.8, 0), Color("8a5a3c"))
			Kit.cube(sw, Vector3(1.4, 0.1, 0.1), Vector3(0, 1.6, 0), Color("8a5a3c"))
			Kit.cube(sw, Vector3(0.5, 0.06, 0.25), Vector3(0, 0.5, 0), Kit.GOLD)
		2:
			_m("suburb/building-type-d", Vector3(-0.2, 0, -2.3), 3.8)
			var pole := _put(Kit.cyl(r, 0.05, 3.4, Vector3(3.5, 1.7, -0.2), Color("d8d8de")))
			Kit.cube(pole, Vector3(0.95, 0.6, 0.04), Vector3(0.5, 1.35, 0), Color("da251d"))
			_m("nature/tree_cone", Vector3(-3.9, 0, 0.4), 2.6)
			_m("nature/tree_cone", Vector3(3.9, 0, -2.2), 2.2)
			for i in 3:
				_m("suburb/fence-low", Vector3(-3.6 + i * 1.2, 0, 2.9), 2.5)
			_flowers(Vector3(2.6, 0, 2.3), 5, 1.0)
			var bike := _put(Node3D.new())
			r.add_child(bike)
			bike.position = Vector3(-1.9, 0, 2.3)
			for x in [-0.45, 0.45]:
				var w := Kit.cyl(bike, 0.32, 0.06, Vector3(x, 0.32, 0), Kit.INK)
				w.rotation.x = PI / 2
			Kit.cube(bike, Vector3(0.9, 0.07, 0.07), Vector3(0, 0.55, 0), Kit.CORAL)
			Kit.cube(bike, Vector3(0.07, 0.5, 0.07), Vector3(0.4, 0.7, 0), Kit.CORAL)
		3:
			_m("city/building-skyscraper-a", Vector3(-2.7, 0, -2.7), 1.5)
			_m("city/building-m", Vector3(-0.3, 0, -3.0), 1.5)
			_m("city/building-skyscraper-c", Vector3(2.3, 0, -2.6), 1.4)
			_m("city/building-a", Vector3(4.0, 0, -0.6), 1.5, -0.4)
			Kit.cube(r, Vector3(9.4, 0.04, 1.7), Vector3(0, 0.03, 0.5), Color("5b5f6e"))
			for i in 5:
				Kit.cube(r, Vector3(0.7, 0.05, 0.12), Vector3(-3.6 + i * 1.8, 0.05, 0.5), Color.WHITE)
			_m("city/detail-parasol-a", Vector3(2.9, 0, 2.6), 3.0)
			_f("cars/taxi", Vector3(1.6, 0.05, 0.5), 2.0, PI / 2)
			_f("cars/delivery", Vector3(-2.6, 0.05, 0.5), 2.3, PI / 2)
			var lamp := _put(Kit.cyl(r, 0.06, 2.4, Vector3(-3.6, 1.2, 1.9), Kit.INK))
			Kit.ball(lamp, 0.2, Vector3(0, 1.25, 0), Color("fff2a8"))
			var moto := _put(Node3D.new())
			r.add_child(moto)
			moto.position = Vector3(-1.9, 0, 2.9)
			for x in [-0.45, 0.45]:
				var w := Kit.cyl(moto, 0.26, 0.12, Vector3(x, 0.26, 0), Kit.INK)
				w.rotation.x = PI / 2
			Kit.cube(moto, Vector3(0.95, 0.3, 0.3), Vector3(0, 0.5, 0), Kit.TEAL)
			Kit.cube(moto, Vector3(0.08, 0.5, 0.4), Vector3(0.42, 0.8, 0), Kit.INK)
		4:
			_m("suburb/building-type-f", Vector3(-1.7, 0, -1.9), 3.3)
			_m("city/building-skyscraper-e", Vector3(3.2, 0, -2.7), 1.4)
			_m("nature/tree_detailed", Vector3(-4.2, 0, 1.0), 2.6)
			_m("suburb/driveway-short", Vector3(1.4, 0.02, 0.4), 3.0)
			_m("suburb/planter", Vector3(-2.6, 0, 1.0), 2.6)
			_flowers(Vector3(-2.2, 0, 2.6), 5, 1.0)
			_f("cars/sedan", Vector3(2.6, 0, 2.2), 2.3, 1.2)
		5:
			_m("suburb/building-type-h", Vector3(2.0, 0, -2.2), 3.2)
			_m("nature/tree_default_fall", Vector3(-2.7, 0, -1.5), 3.4)
			_m("nature/tree_oak_fall", Vector3(4.0, 0, 0.6), 2.0)
			for i in 3:
				_m("nature/crop_pumpkin", Vector3(2.0 + i * 0.9, 0, 2.6), 2.2, i * 1.0)
			_m("nature/pot_large", Vector3(0.9, 0, -0.4), 2.2)
			_flowers(Vector3(-2.6, 0, 2.6), 10, 1.7)
			_f("home/bench", Vector3(-1.6, 0, 1.2), 1.8, 0.3)
