class_name Life
extends RefCounted
## Luật chơi thuần logic (không đụng giao diện): chuyển từ ba đoạn "Tiếp theo",
## "Rút sự kiện", "Kết thúc" của bản Twine. Giao diện và bot mô phỏng dùng chung
## các lệnh: begin / choose / resolve_game / next / open_group / back / pick_career.

const STATS := ["hp", "int", "cash", "bond", "joy", "luck"]
const FLAGS := [
	"f_study", "f_friends", "f_skill", "f_rep", "f_debt", "f_love", "f_habit", "f_vice",
	"f_kind", "f_risk", "f_fame", "f_faith", "f_home",
	"f_betray", "f_secret", "f_scandal", "f_rival", "f_twist", "f_forgive",
]
const TALENTS := ["âm nhạc", "toán học", "kể chuyện", "thể thao", "nấu ăn", "hội họa"]
const BFF := ["Minh", "An", "Linh", "Khánh", "Phương", "Hải", "Thảo", "Dương"]
const RIVAL := ["Quân", "Trang", "Việt", "Ngân", "Tuấn", "Mai"]
const CRUSH := ["Vy", "Bách", "Nhi", "Long", "Thư", "Khoa"]

## Số bước của mỗi chặng trước khi tới cổng (chặng 5: tới kết thúc).
const GATE_AT := {1: 4, 2: 5, 3: 6, 4: 6, 5: 4}
const BIG_FROM_STAGE := 3
const BIG_PCT := 9
const WILD_PCT := 15
const CAREER_PCT := 50
## Ba sao trong mini game: thắng và thêm chút niềm vui.
const THREE_STAR_JOY := 2

var content: Content
var rng := RandomNumberGenerator.new()
var v: Dictionary = {}
var seen: Array = []
var diary: Array = []
var scene: Dictionary = {}
var ending := ""


func _init(c: Content, seed_value: int) -> void:
	content = c
	rng.seed = seed_value
	_birth()


# ---------- sinh ra ----------

func _birth() -> void:
	v = {
		"age": 0, "hp": 90, "int": 10, "cash": 5, "bond": 10, "joy": 10, "luck": _ri(1, 10),
		"stage": 1, "count": 0, "step": 2,
		"partner": false, "kids": 0, "gave": false, "art": 0,
		"qnext": "", "career": "", "job": "học sinh",
	}
	for f in FLAGS:
		v[f] = 0
	v.talent = _pick(TALENTS)
	var dice := _ri(1, 100)
	# Bản Twine chỉ bốc ba cái tên một lần lúc mở trang; ở đây bốc lại mỗi cuộc đời.
	v.bff = _pick(BFF)
	v.rival = _pick(RIVAL)
	v.crush = _pick(CRUSH)
	var family := 0
	if dice <= 35:
		v.cash = 5
		_add("bond", 15); _add("joy", 5); _add("hp", 5)
		diary.append("Tuổi 0: Sinh ra trong một gia đình nghèo nhưng đầy tiếng cười.")
	elif dice <= 85:
		family = 1
		v.cash = 30
		_add("int", 5); _add("bond", 5)
		diary.append("Tuổi 0: Sinh ra trong một gia đình bình thường, đủ ăn đủ học.")
	else:
		family = 2
		v.cash = 200
		_add("int", 10); _add("bond", -5)
		diary.append("Tuổi 0: Sinh ra trong một gia đình giàu có nhưng ít khi có bố mẹ bên cạnh.")
	scene = {"k": "birth", "dice": dice, "family": family}


# ---------- lệnh ----------

func begin() -> void:
	_expect("birth")
	v.age = 6
	_draw()


## Chọn một lựa chọn; nếu có rủi ro thì gieo xúc xắc.
func choose(index: int) -> void:
	_expect("event")
	var ch: Dictionary = _choice(scene.id, index)
	if not ch.has("roll"):
		_settle(index, ch.out, {})
		return
	var d := float(_ri(1, 100)) + roll_bonus(ch.roll)
	var dice := int(round(d))
	var win: bool = dice > int(ch.roll.th)
	_settle(index, ch.win if win else ch.lose, {"dice": dice, "th": int(ch.roll.th), "win": win})


## Mini game thay cú xúc xắc: 0 sao là thua, 1-2 sao là thắng, 3 sao thắng và thêm chút vui.
func resolve_game(index: int, stars: int) -> void:
	_expect("event")
	var ch: Dictionary = _choice(scene.id, index)
	assert(ch.has("roll"), "Lựa chọn này không có rủi ro để thay bằng mini game")
	var win := stars >= 1
	_settle(index, ch.win if win else ch.lose, {"th": int(ch.roll.th), "win": win, "stars": stars})
	if stars >= 3:
		_add("joy", THREE_STAR_JOY)
		scene.deltas.append(["joy", THREE_STAR_JOY])


## Nút "Tiếp tục" ở màn kết quả, màn chết, màn kết cục.
func next() -> void:
	match scene.k:
		"outcome":
			match scene.next:
				"step": _step()
				"draw": _draw()
				_: scene = {"k": "groups"}
		"death", "ending":
			scene = {"k": "recap"}
		_:
			assert(false, "Không có Tiếp tục ở màn " + str(scene.k))


func open_group(group: int) -> void:
	_expect("groups")
	scene = {"k": "careers", "group": group}


func back() -> void:
	_expect("careers")
	scene = {"k": "groups"}


func pick_career(index: int) -> void:
	_expect("careers")
	var career: Dictionary = content.manifest.groups[scene.group].careers[index]
	v.career = career.name
	v.qnext = career.first
	_draw()


# ---------- đọc cho giao diện ----------

## Phần cộng thêm vào xúc xắc từ chỉ số và dấu ấn: Σ biến × hệ số.
func roll_bonus(roll: Dictionary) -> float:
	var b := 0.0
	for t in roll.terms:
		b += num(t[0]) * float(t[1])
	return b


func num(name: String) -> float:
	var x = v[name]
	if x is bool:
		return 1.0 if x else 0.0
	return float(x)


## Ghép đoạn văn (có nhánh theo điều kiện) và thay $tên bằng giá trị.
func text_of(parts) -> String:
	var out := ""
	if parts is String:
		out = parts
	else:
		for p in parts:
			if p is String:
				out += p
			else:
				var s: String = p.get("else", "")
				for c in p.cases:
					if eval_cond(c[0]):
						s = c[1]
						break
				out += s
	for key in ["age", "bff", "rival", "crush", "talent"]:
		var val = v[key]
		out = out.replace("$" + key, str(int(val)) if (val is float or val is int) else str(val))
	return out.strip_edges()


func stage_name() -> String:
	return ["", "Tuổi thơ", "Thiếu niên", "Trưởng thành", "Trung niên", "Tuổi già"][int(v.stage)]


func eval_cond(c: Array) -> bool:
	match c[0]:
		"and":
			for i in range(1, c.size()):
				if not eval_cond(c[i]):
					return false
			return true
		"or":
			for i in range(1, c.size()):
				if eval_cond(c[i]):
					return true
			return false
		"truthy":
			var x = v[c[1]]
			if x is bool:
				return x
			if x is String:
				return x != ""
			return float(x) != 0.0
		"is": return _same(v[c[1]], c[2])
		"isnt": return not _same(v[c[1]], c[2])
		">": return num(c[1]) > float(c[2])
		">=": return num(c[1]) >= float(c[2])
		"<": return num(c[1]) < float(c[2])
		"<=": return num(c[1]) <= float(c[2])
	assert(false, "Điều kiện lạ: " + str(c))
	return false


# ---------- luật ----------

func _settle(index: int, out: Dictionary, roll: Dictionary) -> void:
	var id: String = scene.id
	var deltas := _apply(out.ops)
	var text := text_of(out.text)
	if out.has("log"):
		diary.append("Tuổi %d: %s" % [int(v.age), text_of(out.log)])
	scene = {
		"k": "outcome", "id": id, "choice": index, "next": content.event(id).next,
		"deltas": deltas, "text": text, "roll": roll,
	}


func _apply(ops: Array) -> Array:
	var deltas := []
	for op in ops:
		if op[1] == "=":
			v[op[0]] = op[2]
			continue
		_add(op[0], float(op[2]))
		if STATS.has(op[0]):
			deltas.append([op[0], float(op[2])])
	return deltas


## Đoạn "Tiếp theo": thêm tuổi, kẹp chỉ số, rồi chết sớm / cổng chặng / bốc tiếp.
func _step() -> void:
	_add("count", 1)
	_add("age", num("step"))
	if num("hp") > 100: v.hp = 100
	if num("luck") > 10: v.luck = 10
	if num("luck") < 0: v.luck = 0
	if num("int") < 0: v.int = 0
	if num("bond") < 0: v.bond = 0
	if num("joy") < 0: v.joy = 0
	var stage := int(v.stage)
	if num("hp") <= 0:
		ending = "Chết sớm"
		scene = {"k": "death"}
	elif num("count") >= GATE_AT[stage]:
		if content.manifest.gates.has(str(stage)):
			_enter(content.manifest.gates[str(stage)])
		else:
			_finish()
	else:
		_draw()


## Đoạn "Rút sự kiện": dừng ở bước đầu tiên thỏa.
func _draw() -> void:
	var m := content.manifest
	var stage := int(v.stage)
	if str(v.qnext) != "":
		var q := str(v.qnext)
		v.qnext = ""
		seen.append(q)
		_enter(q)
		return
	# Sự kiện lớn và sự kiện hoang dại không ghi vào seen, nên có thể lặp (như bản gốc).
	if stage >= BIG_FROM_STAGE and _chance(BIG_PCT):
		_enter(_pick(m.big))
		return
	if _chance(WILD_PCT):
		_enter(_pick(m.wild))
		return
	var pool := []
	for id in m.pools.get(str(stage), []):
		if not seen.has(id):
			pool.append(id)
	for r in m.reqs:
		if int(r.stage) == stage and not seen.has(r.id) and eval_cond(r.cond):
			pool.append(r.id)
	var cp := []
	var career := career_def()
	if not career.is_empty():
		for id in career.pool.get(str(stage), []):
			if not seen.has(id):
				cp.append(id)
	if cp.size() > 0 and _chance(CAREER_PCT):
		pool = cp
	if pool.is_empty():
		pool = [m.fallback]
	var picked: String = _pick(pool)
	seen.append(picked)
	_enter(picked)


func _enter(id: String) -> void:
	assert(content.has(id), "Bốc phải sự kiện không tồn tại: " + id)
	if content.manifest.enter.has(id):
		_apply(content.manifest.enter[id])
	scene = {"k": "event", "id": id}


## Đoạn "Kết thúc": tuổi thọ rồi chuỗi kết cục, điều kiện đúng đầu tiên thắng.
func _finish() -> void:
	v.age = int(round(68 + _ri(0, 12) + num("hp") / 10.0))
	var id: String = content.manifest.endingFallback
	for e in content.manifest.endings:
		if eval_cond(e.cond):
			id = e.id
			break
	ending = id
	scene = {"k": "ending", "id": id}


# ---------- tiện ích ----------

func career_def() -> Dictionary:
	if str(v.career) == "":
		return {}
	for g in content.manifest.groups:
		for c in g.careers:
			if c.name == v.career:
				return c
	return {}


func _choice(id: String, index: int) -> Dictionary:
	return content.event(id).choices[index]


func _expect(k: String) -> void:
	assert(scene.k == k, "Lệnh cần màn %s nhưng đang ở %s" % [k, scene.k])


func _add(name: String, delta: float) -> void:
	v[name] = num(name) + delta


func _ri(a: int, b: int) -> int:
	return rng.randi_range(a, b)


func _pick(arr: Array):
	return arr[rng.randi_range(0, arr.size() - 1)]


func _chance(pct: int) -> bool:
	return rng.randi_range(1, 100) <= pct


static func _same(a, b) -> bool:
	var an := a is int or a is float
	var bn := b is int or b is float
	if an and bn:
		return float(a) == float(b)
	if typeof(a) != typeof(b):
		return false
	return a == b
