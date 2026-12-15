extends Node
## Điều phối: thế giới 3D phía sau, thanh chỉ số phía trên, thẻ sự kiện phía dưới.
## Mọi luật chơi nằm ở core/life.gd; file này chỉ vẽ và nhận thao tác.

var SAVE_PATH := "user://save.json"
const MAX_COLUMN := 800.0

var content: Content
var life: Life
var world := World.new()
var music := Music.new()
var ui := Control.new()
var hud: PanelContainer
var hud_title: Label
var hud_job: Label
var hud_age: Label
var hud_badge: PanelContainer
var logo: Control
var sfx := Sfx.new()
var _shown_stage := 0
var _old_stats := {}
const CHEER := ["Tuyệt quá!", "Được rồi!", "May thật đấy!", "Làm được rồi!"]
const SIGH := ["Ôi không…", "Thôi, lần sau vậy.", "Đời mà…", "Tiếc thật."]
var stat_cells := {}
var card: Control
var mini: MiniGame
var story: Control
## minis: mã game -> {"stars": số sao cao nhất, "score": điểm cao nhất}, khóa "<sự kiện>|<độ khó>".
var save := {"endings": [], "music": true, "minis": {}, "met": []}


func _ready() -> void:
	content = Content.new()
	# Chạy thử tự động thì ghi vào file lưu riêng, không đụng tiến trình của người chơi.
	if OS.get_environment("CDNN_SHOTS") != "" or OS.get_environment("CDNN_BOT") != "":
		SAVE_PATH = "user://test-save.json"
	_load_save()
	add_child(world)
	add_child(music)
	add_child(sfx)
	music.set_on(save.music)
	Sfx.on = save.music
	var layer := CanvasLayer.new()
	add_child(layer)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = Kit.regular()
	ui.theme = th
	layer.add_child(ui)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_build_hud()
	show_title()
	if OS.get_environment("CDNN_BOT") != "":
		music.set_on(false)
		_clear_card()
		var bot: Node = load("res://tests/mini_bot.gd").new()
		bot.main = self
		add_child(bot)
		bot.run(int(OS.get_environment("CDNN_BOT")))
		return
	var shots := OS.get_environment("CDNN_SHOTS")
	if shots != "":
		_autoshots(shots)


## Bố cục co giãn: nội dung nằm trong một cột rộng tối đa 800 đơn vị ở giữa màn hình
## (điện thoại dọc thì đầy chiều ngang; máy tính bảng và màn ngang thì thành cột giữa),
## và né phần tai thỏ / thanh điều hướng của máy.
func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	var w := minf(vs.x, MAX_COLUMN)
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var k := vs.y / maxf(win.y, 1.0)
	var top := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile") and safe.size.y > 0:
		top = safe.position.y * k
		bottom = maxf(win.y - safe.end.y, 0.0) * k
	# Màn ngang: cột nội dung dạt sang phải, hòn đảo dạt sang trái để cả hai cùng hiện.
	# Riêng mini game và màn kết cục luôn ở giữa vì cảnh 3D của chúng nằm giữa.
	var side: bool = vs.x / vs.y > 1.25 and mini == null and story == null
	var ax := 1.0 if side else 0.5
	ui.anchor_left = ax; ui.anchor_right = ax; ui.anchor_top = 0.0; ui.anchor_bottom = 1.0
	ui.offset_left = (-w - 48.0) if side else -w / 2.0
	ui.offset_right = -48.0 if side else w / 2.0
	world.cam.h_offset = (vs.x / vs.y) * 3.2 if side else 0.0
	ui.offset_top = top; ui.offset_bottom = -bottom
	# Màn ngang hoặc gần vuông: lùi máy quay để hòn đảo không bị cột nội dung che hết.
	world.set_wide(vs.x / vs.y)


# ---------- màn hình ----------

func show_title() -> void:
	life = null
	hud.visible = false
	world.orbit_speed = 0.25
	world.set_stage(0, 20)
	world.set_family(false, 0)
	music.play("calm")
	var vb := _card()
	logo = Kit.vbox(-14)
	logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	logo.offset_top = 70
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(logo)
	for part in [["Cuộc đời", Color.WHITE, 104], ["ngẫu nhiên", Kit.GOLD, 92]]:
		var l := Kit.label(part[0], part[2], part[1], true)
		l.add_theme_color_override("font_outline_color", Kit.INK)
		l.add_theme_constant_override("outline_size", 26)
		l.add_theme_color_override("font_shadow_color", Color(Kit.INK, 0.35))
		l.add_theme_constant_override("shadow_offset_y", 10)
		l.add_theme_constant_override("shadow_outline_size", 26)
		logo.add_child(l)
	vb.add_child(Kit.label("Bạn chọn. Xúc xắc quyết định.\nNhững gì bạn gieo sẽ quay lại tìm bạn.", 26, Kit.MUTED, true))
	var start := Kit.button("Bắt đầu một cuộc đời", "primary", 34)
	start.pressed.connect(start_life)
	vb.add_child(start)
	var gym := Kit.button("Phòng tập mini game  ·  %d / %d sao" % [_total_stars(), MiniDefs.DEFS.size() * 9], "plain", 28)
	gym.pressed.connect(show_arcade.bind(1))
	vb.add_child(gym)
	var info := Kit.chip("Kết cục đã mở %d / %d" % [save.endings.size(), content.endings.size() + 1], Kit.TEAL)
	info.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(info)
	var mb := Kit.button("Âm thanh: " + ("bật" if save.music else "tắt"), "ghost", 24)
	mb.pressed.connect(func():
		save.music = not save.music
		music.set_on(save.music)
		Sfx.on = save.music
		_write_save()
		mb.text = "Âm thanh: " + ("bật" if save.music else "tắt"))
	vb.add_child(mb)


func start_life(seed_value := -1) -> void:
	life = Life.new(content, seed_value if seed_value >= 0 else int(Time.get_unix_time_from_system() * 1000.0) % 2147483647)
	world.orbit_speed = 0.12
	world.hero_look = Kit.HEROES[life.rng.seed % Kit.HEROES.size()]
	_shown_stage = 0
	_old_stats = {}
	render()


## Vẽ lại theo màn hiện tại của cuộc đời.
func render() -> void:
	var v := life.v
	world.set_stage(int(v.stage), int(v.age))
	world.set_family(v.partner is bool and v.partner, int(v.kids))
	_refresh_hud()
	if int(v.stage) != _shown_stage and life.scene.k == "event":
		_shown_stage = int(v.stage)
		_stage_banner(life.stage_name(), Kit.STAGE_COLOR[_shown_stage])
	match life.scene.k:
		"birth": _show_birth()
		"event": _show_event()
		"outcome": _show_outcome()
		"groups": _show_groups()
		"careers": _show_careers()
		"death": _show_death()
		"ending": _show_story()
		"recap": _show_recap()


func _show_birth() -> void:
	hud.visible = true
	sfx.play("perfect")
	var fam: String = ["một gia đình nghèo nhưng đầy tiếng cười", "một gia đình bình thường, đủ ăn đủ học", "một gia đình giàu có nhưng ít khi có bố mẹ bên cạnh"][life.scene.family]
	var vb := _card()
	vb.add_child(Kit.chip("Xúc xắc số phận · %d" % life.scene.dice, Kit.CORAL, 22, true))
	vb.add_child(Kit.label("Bạn chào đời", 44))
	vb.add_child(Kit.label("Bạn sinh ra trong %s. Người ta bảo bạn có chút năng khiếu về %s." % [fam, life.v.talent], 28))
	var b := Kit.button("Bước vào tuổi thơ", "primary")
	b.pressed.connect(func(): life.begin(); render())
	vb.add_child(b)


func _show_event() -> void:
	var id: String = life.scene.id
	var ev := content.event(id)
	var accent: Color = Kit.STAGE_COLOR[int(life.v.stage)]
	var vb := _card()
	vb.add_child(Kit.chip("%s · tuổi %d" % [life.stage_name(), int(life.v.age)], accent, 22, true))
	vb.add_child(Kit.label(id, 40))
	vb.add_child(Kit.label(life.text_of(ev.intro), 28, Color("4a4466")))
	for i in ev.choices.size():
		var ch: Dictionary = ev.choices[i]
		var def := MiniDefs.find(id, i) if ch.has("roll") else {}
		var tag := ""
		var tag_color := Kit.CORAL
		if not def.is_empty():
			tag = "Mini game · " + def.name
			tag_color = Color("7c5cff")
		elif ch.has("roll"):
			var pct := int(round(MiniDefs.dice_chance(life, ch.roll) * 100))
			tag = "Gieo xúc xắc · %d%% thành công" % pct
			tag_color = Color("2f9e58") if pct >= 60 else (Color("c98a00") if pct >= 40 else Kit.CORAL)
		var row := ChoiceRow.new("ABCD"[i], ch.label, tag, tag_color, accent)
		row.pressed.connect(_on_choice.bind(i, def))
		vb.add_child(row)


func _on_choice(i: int, def: Dictionary) -> void:
	var ch: Dictionary = content.event(life.scene.id).choices[i]
	if not def.is_empty():
		_show_pregame(i, def, ch.roll)
		return
	sfx.play("tick")
	life.choose(i)
	if ch.has("roll"):
		_clear_card()
		var tip := Kit.label("Chạm để gieo xúc xắc", 40, Color.WHITE, true)
		tip.add_theme_color_override("font_outline_color", Kit.INK)
		tip.add_theme_constant_override("outline_size", 16)
		tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		tip.offset_top = -210
		ui.add_child(tip)
		var win: bool = life.scene.roll.win
		await world.roll_dice(life.scene.roll.dice, win)
		tip.queue_free()
		_cheer(win)
	render()


## Thẻ trước mini game: độ khó, chỉ số nào đang giúp, và lối đi khác (gieo xúc xắc).
func _show_pregame(i: int, def: Dictionary, roll: Dictionary) -> void:
	var ease_k := MiniDefs.ease_for(life, roll)
	var id: String = life.scene.id
	if not save.met.has(id):
		save.met.append(id)
		_write_save()
	var vb := _card()
	vb.add_child(Kit.chip("Mini game · độ khó %s" % MiniDefs.tier(ease_k).to_lower(), Color("7c5cff"), 22, true))
	vb.add_child(Kit.label(def.name, 40))
	var lv := 0 if ease_k >= 0.67 else (1 if ease_k >= 0.34 else 2)
	var how := ""
	for k in lv + 1:
		how += ("" if k == 0 else " ") + MiniDefs.LEVELS[def.type][k]
	vb.add_child(Kit.label(how, 25, Color("4a4466")))
	vb.add_child(Kit.label("Chỉ số của bạn quyết định mức độ:", 23, Kit.MUTED))
	var fl := Kit.flow()
	vb.add_child(fl)
	var merged := {}
	for t in roll.terms:
		merged[t[0]] = merged.get(t[0], 0.0) + life.num(t[0]) * float(t[1])
	for name in merged:
		var col: Color = Kit.STAT_COLOR.get(name, Kit.TEAL)
		fl.add_child(Kit.chip("%s %d: %s điểm" % [Kit.STAT_LABEL.get(name, name), int(life.num(name)), Kit.signed(round(merged[name]))], col))
	vb.add_child(Kit.label("0 sao: thất bại. 1 đến 2 sao: thành công. 3 sao: thành công và vui thêm một chút.", 23, Kit.MUTED))
	var rec: Dictionary = save.minis.get(_mini_key(id, ease_k), {})
	if not rec.is_empty():
		var rr := HBoxContainer.new()
		rr.add_theme_constant_override("separation", 14)
		rr.add_child(StarRow.new(int(rec.stars)))
		rr.add_child(Kit.label("Kỷ lục của bạn ở độ khó này: %d điểm" % int(rec.score), 23, Kit.MUTED))
		vb.add_child(rr)
	var play := Kit.button("Chơi", "primary", 32)
	play.pressed.connect(_play_mini.bind(i, def, ease_k))
	vb.add_child(play)
	var dice := Kit.button("Gieo xúc xắc thay (%d%%)" % int(round(MiniDefs.dice_chance(life, roll) * 100)), "ghost", 24)
	dice.pressed.connect(_on_choice.bind(i, {}))
	vb.add_child(dice)


func _play_mini(i: int, def: Dictionary, ease_k: float) -> void:
	var id: String = life.scene.id
	var stars := await _run_mini(id, def, ease_k)
	hud.visible = true
	life.resolve_game(i, stars)
	_cheer(stars > 0)
	render()


## Chạy một mini game trọn vẹn, ghi kỷ lục, trả về số sao.
func _run_mini(id: String, def: Dictionary, ease_k: float) -> int:
	_clear_card()
	hud.visible = false
	world.show_world(false)
	var key := _mini_key(id, ease_k)
	var rec: Dictionary = save.minis.get(key, {"stars": 0, "score": 0})
	mini = MiniDefs.make(def, ease_k, world.hero_look)
	mini.best = int(rec.score)
	ui.add_child(mini)
	_layout()
	var stars: int = await mini.done
	save.minis[key] = {"stars": maxi(int(rec.stars), stars), "score": maxi(int(rec.score), mini.score)}
	_write_save()
	mini.queue_free()
	mini = null
	world.show_world(true)
	_layout()
	return stars


## Nhân vật phản ứng với kết quả: nhảy mừng và reo, hoặc cúi đầu thở dài.
func _cheer(win: bool) -> void:
	world.react(win)
	world.say((CHEER if win else SIGH).pick_random())
	sfx.play("win" if win else "lose")


## Băng chữ lớn khi sang một chặng đời mới.
func _stage_banner(text: String, color: Color) -> void:
	var l := Kit.label(text, 96, Color.WHITE, true)
	l.add_theme_color_override("font_outline_color", color.darkened(0.35))
	l.add_theme_constant_override("outline_size", 30)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 250
	l.modulate.a = 0.0
	ui.add_child(l)
	sfx.play("perfect")
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(l, "offset_top", 290.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func _mini_key(id: String, ease_k: float) -> String:
	return "%s|%s" % [id, MiniDefs.tier(ease_k)]


func _total_stars() -> int:
	var n := 0
	for k in save.minis:
		n += int(save.minis[k].stars)
	return n


## Phòng tập: chơi lại những mini game đã gặp trong đời, ở ba độ khó, để gom sao và phá kỷ lục.
func show_arcade(tier := 1) -> void:
	var eases := [0.9, 0.5, 0.1]
	var names := ["Dễ", "Vừa", "Khó"]
	var vb := _card()
	vb.add_child(Kit.chip("Phòng tập · %d / %d sao" % [_total_stars(), MiniDefs.DEFS.size() * 9], Color("7c5cff"), 22, true))
	vb.add_child(Kit.label("Gặp một mini game trong đời là mở được nó ở đây. Gom đủ 3 sao ở cả ba độ khó.", 23, Kit.MUTED))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	vb.add_child(tabs)
	for t in 3:
		var tb := Kit.button(names[t], "dark" if t == tier else "plain", 24)
		tb.pressed.connect(show_arcade.bind(t))
		tabs.add_child(tb)
	var list := _scroll(vb, 520)
	for id in MiniDefs.DEFS:
		var def: Dictionary = MiniDefs.DEFS[id]
		var open: bool = save.met.has(id)
		var rec: Dictionary = save.minis.get("%s|%s" % [id, names[tier]], {"stars": 0, "score": 0})
		var tag: String = MiniDefs.LEVELS[def.type][tier] if open else "Chưa mở · sự kiện: " + id
		var row := ChoiceRow.new(str(int(rec.stars)) if open else "?", def.name, tag, Color("c98a00") if open else Kit.MUTED, Kit.GOLD if open else Kit.MUTED)
		if open:
			row.pressed.connect(func():
				await _run_mini(id, def, eases[tier])
				show_arcade(tier))
		else:
			row.modulate.a = 0.6
		list.add_child(row)
	var home := Kit.button("Về màn hình chính", "ghost", 24)
	home.pressed.connect(show_title)
	vb.add_child(home)


func _show_outcome() -> void:
	var sc := life.scene
	var vb := _card()
	if not sc.roll.is_empty():
		var win: bool = sc.roll.win
		var text := "Thành công" if win else "Thất bại"
		if sc.roll.has("dice"):
			text += " · gieo được %d, cần hơn %d" % [sc.roll.dice, sc.roll.th]
		elif sc.roll.has("stars"):
			text += " · %d / 3 sao" % sc.roll.stars
		vb.add_child(Kit.chip(text, Color("2f9e58") if win else Kit.CORAL, 24, true))
	vb.add_child(Kit.label(sc.id, 24, Kit.MUTED))
	vb.add_child(Kit.label(sc.text, 32))
	if sc.deltas.size() > 0:
		var fl := Kit.flow(12)
		vb.add_child(fl)
		var sum := {}
		for d in sc.deltas:
			sum[d[0]] = sum.get(d[0], 0.0) + d[1]
		for name in sum:
			if sum[name] == 0:
				continue
			var pill := PanelContainer.new()
			pill.add_theme_stylebox_override("panel", Kit.box(Color(Kit.STAT_COLOR[name], 0.14), 20, 8))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			pill.add_child(row)
			row.add_child(StatIcon.new(name, Kit.STAT_COLOR[name], 38))
			var l := Kit.label("%s %s" % [Kit.STAT_LABEL[name], Kit.signed(sum[name])], 24, Kit.STAT_COLOR[name].darkened(0.4))
			l.add_theme_font_override("font", Kit.heavy())
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(l)
			fl.add_child(pill)
	var b := Kit.button("Tiếp tục", "primary")
	b.pressed.connect(func(): life.next(); render())
	vb.add_child(b)


func _show_groups() -> void:
	var vb := _card()
	vb.add_child(Kit.label("Chọn nhóm nghề", 38))
	var list := _scroll(vb, 520)
	var groups: Array = content.manifest.groups
	for i in groups.size():
		var b := Kit.button("%s\n(%d nghề)" % [groups[i].name, groups[i].careers.size()])
		b.pressed.connect(func(): life.open_group(i); render())
		list.add_child(b)


func _show_careers() -> void:
	var g: Dictionary = content.manifest.groups[life.scene.group]
	var vb := _card()
	vb.add_child(Kit.label(g.name, 34))
	var list := _scroll(vb, 500)
	for i in g.careers.size():
		var b := Kit.button(g.careers[i].name)
		b.pressed.connect(func(): life.pick_career(i); render())
		list.add_child(b)
	var back := Kit.button("Quay lại các nhóm nghề", "ghost", 24)
	back.pressed.connect(func(): life.back(); render())
	vb.add_child(back)


func _show_death() -> void:
	_unlock("Chết sớm")
	music.play("dark")
	var vb := _card()
	vb.add_child(Kit.chip("Kết cục", Kit.CORAL, 22, true))
	vb.add_child(Kit.label("Ra đi quá sớm", 42))
	vb.add_child(Kit.label("Ở tuổi %d, cơ thể bạn không còn gắng thêm được nữa. Cuộc đời khép lại khi còn nhiều điều dang dở." % int(life.v.age), 28))
	var b := Kit.button("Nhìn lại cuộc đời", "primary")
	b.pressed.connect(func(): life.next(); render())
	vb.add_child(b)


func _show_recap() -> void:
	world.orbit_speed = 0.12
	hud.visible = false
	var vb := _card()
	vb.add_child(Kit.label("Nhìn lại", 40))
	var fl := Kit.flow()
	vb.add_child(fl)
	for m in Kit.MARKS:
		var n := int(life.num(m[0]))
		if n > 0:
			fl.add_child(Kit.chip("%s %d" % [m[1], n], Kit.TEAL))
	var list := _scroll(vb, 560)
	for line in life.diary:
		list.add_child(Kit.label(line, 24))
	vb.add_child(Kit.label("Kết cục đã mở: %d / %d" % [save.endings.size(), content.endings.size() + 1], 23, Kit.MUTED, true))
	var again := Kit.button("Sống một cuộc đời khác", "primary")
	again.pressed.connect(func(): start_life())
	vb.add_child(again)
	var home := Kit.button("Về màn hình chính", "ghost", 24)
	home.pressed.connect(show_title)
	vb.add_child(home)


# ---------- kết cục: chữ chạy trên nền nhạc ----------

func _show_story() -> void:
	var id: String = life.scene.id
	var e: Dictionary = content.endings[id]
	_unlock(id)
	_clear_card()
	hud.visible = false
	world.orbit_speed = 0.3
	var mood := Music.mood_for(id)
	music.play(mood)

	story = Control.new()
	story.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(story)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(Kit.NIGHT, 0.25), Color(Kit.NIGHT, 0.55), Color(Kit.NIGHT, 0.92)])
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var dim := TextureRect.new()
	dim.texture = gt
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.offset_left = -3000; dim.offset_right = 3000; dim.offset_top = -400; dim.offset_bottom = 400
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story.add_child(dim)

	var lines := Kit.vbox(34)
	lines.name = "Lines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story.add_child(lines)
	var texts: Array = ["Một cuộc đời"]
	texts.append_array(life.diary)
	texts.append("")
	texts.append(e.title)
	for para in life.text_of(e.text).split("\n\n", false):
		texts.append(para)
	texts.append("Hưởng thọ %d tuổi" % int(life.v.age))
	for t in texts:
		var big: bool = t == e.title or t == "Một cuộc đời"
		var l := Kit.label(t, 60 if big else 33, Kit.GOLD if big else Color.WHITE, true)
		l.custom_minimum_size.y = 30
		l.add_theme_color_override("font_outline_color", Color(Kit.NIGHT, 0.9))
		l.add_theme_constant_override("outline_size", 12)
		lines.add_child(l)

	var pill := Kit.chip("Nhạc nền · %s" % Music.MOOD_LABEL[mood], Color(Kit.NIGHT, 0.75), 22, true)
	pill.position = Vector2(24, 28)
	story.add_child(pill)
	var skip := Kit.button("Bỏ qua", "ghost", 24)
	skip.add_theme_color_override("font_color", Color.WHITE)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -190; skip.offset_right = -16; skip.offset_top = -100; skip.offset_bottom = -16
	skip.pressed.connect(_end_story)
	story.add_child(skip)
	story.set_meta("y", -1.0)
	_layout()


func _process(delta: float) -> void:
	if story == null or not story.has_node("Lines"):
		return
	var lines: VBoxContainer = story.get_node("Lines")
	var h := story.size.y
	var y: float = story.get_meta("y")
	if y < 0.0:
		y = h * 0.8
	# Giữ tay trên màn hình để chữ chạy nhanh gấp ba.
	y -= (210.0 if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 70.0) * delta
	story.set_meta("y", y)
	lines.position = Vector2(56, y)
	lines.size.x = story.size.x - 112
	# Kiểu karaoke: dòng ở giữa màn hình sáng nhất, xa dần thì mờ.
	for l in lines.get_children():
		var cy: float = y + l.position.y + l.size.y / 2.0
		var d := absf(cy - h * 0.45) / (h * 0.42)
		l.modulate.a = clampf(1.15 - d * d, 0.0, 1.0)
	if y + lines.size.y < h * 0.3:
		_end_story()


func _end_story() -> void:
	if story == null:
		return
	story.queue_free()
	story = null
	_layout()
	hud.visible = true
	var e: Dictionary = content.endings[life.scene.id]
	var vb := _card()
	vb.add_child(Kit.chip("Kết cục · hưởng thọ %d tuổi" % int(life.v.age), Color("c98a00"), 22, true))
	vb.add_child(Kit.label(e.title, 40))
	var list := _scroll(vb, 420)
	list.add_child(Kit.label(life.text_of(e.text), 26))
	var b := Kit.button("Nhìn lại cuộc đời", "primary")
	b.pressed.connect(func(): life.next(); render())
	vb.add_child(b)


# ---------- thanh chỉ số ----------

func _build_hud() -> void:
	hud = PanelContainer.new()
	hud.add_theme_stylebox_override("panel", Kit.card_box(Color(1, 1, 1, 0.96), 36, 18))
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud.offset_left = 16; hud.offset_right = -16; hud.offset_top = 16
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var vb := Kit.vbox(14)
	hud.add_child(vb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	hud_badge = PanelContainer.new()
	hud_badge.custom_minimum_size = Vector2(136, 60)
	hud_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hud_badge)
	hud_age = Kit.label("0", 28, Color.WHITE, true)
	hud_age.add_theme_font_override("font", Kit.heavy())
	hud_age.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_age.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_badge.add_child(hud_age)
	hud_title = Kit.label("", 32)
	hud_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(hud_title)
	hud_job = Kit.label("", 22, Kit.MUTED)
	hud_job.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_job.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_job.clip_text = true
	row.add_child(hud_job)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	vb.add_child(stats)
	for name in Life.STATS:
		var cv := Kit.vbox(6)
		stats.add_child(cv)
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		cv.add_child(cell)
		cell.add_child(StatIcon.new(name, Kit.STAT_COLOR[name], 38))
		var l := Kit.label("", 25, Kit.INK)
		l.add_theme_font_override("font", Kit.heavy())
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		cell.add_child(l)
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.custom_minimum_size.y = 7
		pb.max_value = 10.0 if name == "luck" else (200.0 if name == "cash" else 100.0)
		pb.add_theme_stylebox_override("background", Kit.box(Color(Kit.INK, 0.08), 4, 0))
		pb.add_theme_stylebox_override("fill", Kit.box(Kit.STAT_COLOR[name], 4, 0))
		cv.add_child(pb)
		stat_cells[name] = [l, pb, cv]


func _refresh_hud() -> void:
	var v := life.v
	hud_badge.add_theme_stylebox_override("panel", Kit.box(Kit.STAGE_COLOR[int(v.stage)], 22, 0))
	hud_age.text = "%d tuổi" % int(v.age)
	hud_title.text = life.stage_name()
	hud_job.text = (str(v.career) if str(v.career) != "" else str(v.job)).capitalize()
	for name in Life.STATS:
		var now := int(life.num(name))
		stat_cells[name][0].text = str(now)
		stat_cells[name][1].value = now
		# Chỉ số vừa đổi thì nháy xanh (tăng) hoặc đỏ (giảm).
		if _old_stats.has(name) and _old_stats[name] != now:
			var cell: Control = stat_cells[name][2]
			cell.modulate = Color(0.3, 1.5, 0.5) if now > _old_stats[name] else Color(1.7, 0.35, 0.35)
			cell.create_tween().tween_property(cell, "modulate", Color.WHITE, 0.9)
		_old_stats[name] = now


# ---------- thẻ ----------

func _clear_card() -> void:
	if card:
		card.queue_free()
		card = null
	if logo:
		logo.queue_free()
		logo = null


## Thẻ trắng trượt lên từ đáy màn hình; trả về hộp dọc để thêm nội dung.
## Nội dung dài hơn chỗ trống (màn thấp, chữ nhiều) thì tự cuộn bên trong thẻ.
func _card() -> VBoxContainer:
	_clear_card()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.card_box())
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 16; p.offset_right = -16; p.offset_bottom = 60
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ui.add_child(p)
	card = p
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var vb := Kit.vbox(18)
	sc.add_child(vb)
	var fit := func():
		var room := ui.size.y - (hud.size.y + 40.0 if hud.visible else 60.0) - 110.0
		sc.custom_minimum_size.y = minf(vb.get_combined_minimum_size().y, maxf(room, 300.0))
	vb.minimum_size_changed.connect(fit)
	p.resized.connect(fit)
	fit.call_deferred()
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_property(p, "offset_bottom", -20.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return vb


func _scroll(parent: Control, height: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = height
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var list := Kit.vbox(12)
	sc.add_child(list)
	return list


# ---------- lưu ----------

func _unlock(id: String) -> void:
	if not save.endings.has(id):
		save.endings.append(id)
		_write_save()


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is Dictionary:
		save.endings = data.get("endings", [])
		save.music = data.get("music", true)
		save.minis = data.get("minis", {})
		save.met = data.get("met", [])


func _write_save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))


# ---------- chụp màn hình tự động (chỉ khi đặt biến môi trường CDNN_SHOTS) ----------

func _shot(dir: String, name: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func _autoshots(dir: String) -> void:
	music.set_on(false)
	var only := OS.get_environment("CDNN_MINI")
	if only != "":
		_clear_card()
		for id in only.split(","):
			_run_mini(id, MiniDefs.DEFS[id], 0.5)
			await _shot(dir, "q-%s-ready" % MiniDefs.DEFS[id].type, 1.0)
			await _shot(dir, "q-%s" % MiniDefs.DEFS[id].type, 2.5)
			mini.finish(2)
			while mini != null:
				await get_tree().process_frame
		get_tree().quit()
		return
	await _shot(dir, "01-title", 1.2)
	show_arcade(1)
	await _shot(dir, "01b-arcade")
	start_life(7)
	await _shot(dir, "02-birth")
	life.begin(); render()
	await _shot(dir, "03-event")
	# đi tới một lựa chọn có xúc xắc
	var guard := 0
	while guard < 200 and life.scene.k != "groups":
		guard += 1
		match life.scene.k:
			"event":
				life.choose(0)
			"outcome":
				life.next()
			_:
				break
	render()
	await _shot(dir, "04-groups")
	life.open_group(2); render()
	await _shot(dir, "05-careers")
	life.pick_career(3); render()
	await _shot(dir, "06-event-adult", 0.9)
	var ev := content.event(life.scene.id)
	for i in ev.choices.size():
		if ev.choices[i].has("roll"):
			_on_choice(i, {})
			break
	await _shot(dir, "07-dice", 0.8)
	world._tap = true
	await _shot(dir, "07b-dice-landed", 1.0)
	await _shot(dir, "08-outcome", 1.6)
	var k := 9
	for id in ["Phòng gym", "Đi chợ cùng mẹ", "Rượu bia trong các cuộc nhậu", "Cơn bão", "Buổi biểu diễn đầu tiên", "Cây ổi hàng xóm", "Chuyến leo núi", "Tai nạn bất ngờ", "Hỏa hoạn", "Kỳ thi học sinh giỏi", "Giá thuê nhà tăng", "Tình đầu"]:
		var def: Dictionary = MiniDefs.DEFS[id]
		life.scene = {"k": "event", "id": id}
		var roll: Dictionary = content.event(id).choices[def.choice].roll
		render()
		_show_pregame(def.choice, def, roll)
		if k == 9:
			await _shot(dir, "09-pregame")
		_play_mini(def.choice, def, MiniDefs.ease_for(life, roll))
		await _shot(dir, "%02d-mini-%s-ready" % [k + 1, def.type], 1.0)
		await get_tree().create_timer(4.0).timeout
		await _shot(dir, "%02d-mini-%s" % [k + 1, def.type], 0.1)
		k += 1
		mini.finish(2)
		if k == 10:
			await _shot(dir, "19-mini-result", 1.6)
		while mini != null:
			await get_tree().process_frame
	# chạy tới kết cục
	guard = 0
	while guard < 400 and not (life.scene.k in ["ending", "death"]):
		guard += 1
		match life.scene.k:
			"event": life.choose(0)
			"outcome": life.next()
			"groups": life.open_group(0)
			"careers": life.pick_career(0)
	render()
	await _shot(dir, "20-story", 6.0)
	_end_story()
	await _shot(dir, "21-ending")
	if life.scene.k != "recap":
		life.next()
	render()
	await _shot(dir, "22-recap")
	get_tree().quit()
