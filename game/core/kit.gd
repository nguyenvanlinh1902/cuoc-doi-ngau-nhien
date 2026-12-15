class_name Kit
extends RefCounted
## Bảng màu và các hàm dựng nhanh: nút, nhãn, thẻ cho giao diện; khối 3D cho thế giới.

const INK := Color("2b2440")
const PAPER := Color("fff8ec")
const MUTED := Color("7a7390")
const CORAL := Color("ff6b5e")
const TEAL := Color("2ec4b6")
const GOLD := Color("ffc857")
const LEAF := Color("5fb760")
const NIGHT := Color("1d1836")

const STAT_LABEL := {
	"hp": "Sức khỏe", "int": "Trí tuệ", "cash": "Tiền", "bond": "Tình cảm", "joy": "Hạnh phúc", "luck": "May mắn",
	"f_study": "Chăm học", "art": "Nghệ thuật",
}
const STAT_COLOR := {
	"hp": Color("ff6b5e"), "int": Color("5b8def"), "cash": Color("e0a100"),
	"bond": Color("e56fa8"), "joy": Color("f29e38"), "luck": Color("3fae6a"),
}
## Tên dấu ấn hiện ở màn "Nhìn lại".
const MARKS := [
	["f_kind", "Tử tế"], ["f_friends", "Bạn bè"], ["f_skill", "Tay nghề"], ["f_rep", "Uy tín"],
	["f_debt", "Nợ nần"], ["f_habit", "Thói quen tốt"], ["f_vice", "Thói xấu"], ["f_risk", "Liều lĩnh"],
	["f_fame", "Nổi tiếng"], ["f_faith", "Ý nghĩa sống"], ["f_home", "Gắn bó nhà"], ["art", "Nghệ thuật"],
]


# ---------- 2D ----------

const STAGE_COLOR := {0: Color("ff8a3d"), 1: Color("ff9f1c"), 2: Color("4c8dff"), 3: Color("14b8a6"), 4: Color("7c5cff"), 5: Color("f0764a")}
static var _heavy: FontVariation
static var _regular: FontVariation
static var _scenes := {}


## Phông Baloo 2 (tròn, đủ dấu tiếng Việt, giấy phép OFL) ở hai độ đậm.
static func heavy() -> Font:
	if _heavy == null:
		_heavy = _baloo(800)
	return _heavy


static func regular() -> Font:
	if _regular == null:
		_regular = _baloo(560)
	return _regular


static func _baloo(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Baloo2.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	f.spacing_top = -4
	f.spacing_bottom = -4
	return f


static func box(color: Color, radius := 28, pad := 24, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.5
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(3)
	return s


## Thẻ nổi: nền trắng, bo lớn, đổ bóng mềm.
static func card_box(color := Color.WHITE, radius := 44, pad := 30) -> StyleBoxFlat:
	var s := box(color, radius, pad)
	s.shadow_color = Color(INK, 0.22)
	s.shadow_size = 26
	s.shadow_offset = Vector2(0, 10)
	return s


## Nút kiểu game: có "gờ" đậm phía dưới, bấm thì lún xuống.
static func key_box(bg: Color, edge: Color, down := false, radius := 26) -> StyleBoxFlat:
	var s := box(bg, radius, 22)
	s.border_color = edge
	s.border_width_bottom = 3 if down else 10
	s.content_margin_top = 28 if down else 21
	s.content_margin_bottom = 20 if down else 27
	return s


static func label(text: String, size := 30, color := INK, center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", heavy() if size >= 32 else regular())
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## kind: "primary" (cam san hô), "dark", "plain" (trắng), "ghost" (chữ trần).
static func button(text: String, kind := "plain", size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", size)
	var bg := Color.WHITE
	var fg := INK
	var edge := Color("d8d2ea")
	if kind == "primary":
		bg = CORAL; fg = Color.WHITE; edge = Color("d24a3f")
	elif kind == "dark":
		bg = INK; fg = Color.WHITE; edge = Color("120e22")
	if kind == "ghost":
		fg = MUTED
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, box(Color.TRANSPARENT, 20, 14))
	else:
		b.add_theme_font_override("font", heavy())
		b.add_theme_stylebox_override("normal", key_box(bg, edge))
		b.add_theme_stylebox_override("hover", key_box(bg.lightened(0.05), edge))
		b.add_theme_stylebox_override("pressed", key_box(bg.darkened(0.04), edge, true))
		b.add_theme_stylebox_override("disabled", key_box(bg.darkened(0.05), edge))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	return b


## Nhãn nhỏ bo tròn. solid = nền đặc chữ trắng; không thì nền nhạt chữ đậm màu.
static func chip(text: String, color: Color, size := 22, solid := false) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(color if solid else Color(color, 0.16), 18, 8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, size, Color.WHITE if solid else color.darkened(0.4))
	l.add_theme_font_override("font", heavy())
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Năm cánh sao, tâm c, bán kính r.
static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	return pts


static func vbox(sep := 16) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func flow(sep := 10) -> HFlowContainer:
	var b := HFlowContainer.new()
	b.add_theme_constant_override("h_separation", sep)
	b.add_theme_constant_override("v_separation", sep)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func signed(x: float) -> String:
	return ("+%d" if x >= 0 else "%d") % int(x)


# ---------- 3D ----------

static func mat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func mesh(parent: Node3D, m: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat(color)
	parent.add_child(mi)
	return mi


static func cube(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(parent, m, pos, color)


static func ball(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2
	m.radial_segments = 20
	m.rings = 10
	return mesh(parent, m, pos, color)


## Trụ; top = 0 thành nón.
static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, top := -1.0, sides := 20) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0 else top
	m.height = height
	m.radial_segments = sides
	return mesh(parent, m, pos, color)


static func tree(parent: Node3D, pos: Vector3, s := 1.0, leaf := Color("4fa35a")) -> Node3D:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * s
	parent.add_child(t)
	cyl(t, 0.14, 1.0, Vector3(0, 0.5, 0), Color("8a5a3c"))
	ball(t, 0.7, Vector3(0, 1.4, 0), leaf)
	ball(t, 0.5, Vector3(0.35, 1.9, 0.1), leaf.lightened(0.1))
	return t


static func house(parent: Node3D, pos: Vector3, wall := Color("f6e3c5"), roof := Color("d9644a"), s := 1.0) -> Node3D:
	var h := Node3D.new()
	h.position = pos
	h.scale = Vector3.ONE * s
	parent.add_child(h)
	cube(h, Vector3(2.2, 1.5, 1.8), Vector3(0, 0.75, 0), wall)
	var r := cyl(h, 1.75, 1.0, Vector3(0, 2.0, 0), roof, 0.0, 4)
	r.rotation.y = PI / 4
	cube(h, Vector3(0.5, 0.9, 0.06), Vector3(-0.4, 0.45, 0.91), Color("8a5a3c"))
	cube(h, Vector3(0.5, 0.5, 0.06), Vector3(0.55, 0.9, 0.91), Color("9fd8ef"))
	return h


const PEOPLE := ["male-d", "female-b", "male-a", "female-d", "male-e", "female-e", "male-f", "female-a", "male-c", "female-c", "male-b", "female-f", "male-g"]


## Tên ngoại hình -> [mô hình KayKit (CC0), màu nhuộm]. Năm mô hình gốc, nhuộm màu để có thêm biến thể.
static var _tints := {}
const KAY := {
	"male-a": ["Rogue", Color.WHITE], "male-b": ["Knight", Color.WHITE], "male-c": ["Barbarian", Color.WHITE],
	"male-d": ["Rogue", Color(0.8, 0.9, 1.15)], "male-e": ["Knight", Color(1.1, 0.95, 0.8)],
	"male-f": ["Barbarian", Color(1.1, 0.9, 0.85)], "male-g": ["Rogue_Hooded", Color.WHITE],
	"female-a": ["Mage", Color.WHITE], "female-b": ["Mage", Color(1.2, 0.85, 0.9)],
	"female-c": ["Rogue_Hooded", Color(1.15, 0.9, 1.1)], "female-d": ["Mage", Color(0.85, 1.1, 1.05)],
	"female-e": ["Rogue", Color(1.2, 0.9, 0.95)], "female-f": ["Mage", Color(1.15, 1.05, 0.8)],
}
## Ngoại hình dùng cho nhân vật chính (không có mẫu để râu, vì nhân vật bắt đầu từ lúc sơ sinh).
const HEROES := ["male-a", "female-a", "male-d", "female-b", "male-b", "female-d", "male-g", "female-e", "male-e", "female-f", "female-c"]
## Tên hoạt cảnh dùng trong game -> tên trong bộ KayKit.
const ANIM := {
	"idle": "Idle", "walk": "Walking_A", "sprint": "Running_A", "jump": "Jump_Full_Short", "emote-yes": "Cheer",
	"emote-no": "Hit_A", "sit": "Sit_Chair_Idle", "holding-both": "2H_Melee_Idle", "pick-up": "PickUp", "crouch": "Sit_Floor_Down",
}


## Mô hình 3D trong assets/ (bộ Kenney, CC0). path không có đuôi, ví dụ "food/tomato".
static func model(parent: Node3D, path: String, pos := Vector3.ZERO, s := 1.0, rot_y := 0.0) -> Node3D:
	if not _scenes.has(path):
		_scenes[path] = load("res://assets/%s.glb" % path)
	var n: Node3D = _scenes[path].instantiate()
	parent.add_child(n)
	n.position = pos
	n.scale = Vector3.ONE * s
	n.rotation.y = rot_y
	return n


## Như model() nhưng tự co giãn để cạnh dài nhất bằng max_dim.
static func fitted(parent: Node3D, path: String, pos: Vector3, max_dim: float, rot_y := 0.0) -> Node3D:
	var n := model(parent, path, pos, 1.0, rot_y)
	var boxes: Array = []
	_boxes(n, Transform3D.IDENTITY, boxes)
	if boxes.size() > 0:
		var a: AABB = boxes[0]
		for b in boxes:
			a = a.merge(b)
		n.scale = Vector3.ONE * (max_dim / maxf(a.get_longest_axis_size(), 0.001))
	return n


static func _boxes(n: Node, xf: Transform3D, acc: Array) -> void:
	for c in n.get_children():
		if c is Node3D:
			var t: Transform3D = xf * c.transform
			if c is MeshInstance3D:
				acc.append(t * c.get_aabb())
			_boxes(c, t, acc)


## Nhân vật có hoạt cảnh. who: tên trong PEOPLE; bỏ trống thì chọn theo màu áo. Chân đặt ở y = 0.
static func person(parent: Node3D, pos: Vector3, shirt: Color, _hair := Color.BLACK, s := 1.0, who := "") -> Node3D:
	var p := Node3D.new()
	p.position = pos
	p.scale = Vector3.ONE * s
	parent.add_child(p)
	if who == "":
		who = PEOPLE[absi(shirt.to_rgba32()) % PEOPLE.size()]
	var k: Array = KAY.get(who, KAY["male-a"])
	var m := model(p, "kay/" + k[0], Vector3.ZERO, 0.78)
	# Bộ KayKit kèm vũ khí, mũ, áo choàng gắn ở xương: giấu hết để thành người thường.
	for b in m.find_children("*", "BoneAttachment3D", true, false):
		b.visible = false
	if k[1] != Color.WHITE:
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var src: BaseMaterial3D = mi.get_active_material(i) as BaseMaterial3D
				if src == null:
					continue
				var key := "%s|%s|%d" % [who, mi.name, i]
				if not _tints.has(key):
					var mt: BaseMaterial3D = src.duplicate()
					mt.albedo_color = k[1]
					_tints[key] = mt
				mi.set_surface_override_material(i, _tints[key])
	p.set_meta("anim", m.find_child("AnimationPlayer", true, false))
	act(p, "idle")
	return p


## Cho nhân vật diễn một hoạt cảnh: idle, walk, jump, emote-yes, emote-no, sit, holding-both, pick-up...
static func act(p: Node3D, anim: String, loop := true, then_idle := false) -> void:
	var ap: AnimationPlayer = p.get_meta("anim", null)
	anim = ANIM.get(anim, anim)
	if ap == null or not ap.has_animation(anim):
		return
	ap.get_animation(anim).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	ap.play(anim, 0.15)
	if then_idle:
		ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		ap.queue("Idle")
