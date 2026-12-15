extends Node
## Bot chơi thử mọi mini game bằng chính các sự kiện chạm/kéo/vuốt (đi qua _gui_input),
## để kiểm tra thao tác có ăn, game có kết thúc, và có thắng được ở từng mức không.
## Chạy: CDNN_BOT=<0|1|2> godot --path game   (0 dễ, 1 vừa, 2 khó)

var main: Node
var holding := false
var pos := Vector2.ZERO
var step := 0
var wait := 0.0


func run(tier: int) -> void:
	var eases := [0.9, 0.5, 0.1]
	Engine.time_scale = 2.0
	var only := OS.get_environment("CDNN_MINI")
	for id in MiniDefs.DEFS:
		if only != "" and id != only:
			continue
		var def: Dictionary = MiniDefs.DEFS[id]
		holding = false
		step = 0
		var stars: int = await main._run_mini(id, def, eases[tier])
		print("BOT mức %d | %-9s | %-30s | %d sao" % [tier, def.type, id, stars])
	get_tree().quit()


func _btn(m: MiniGame, down: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	holding = down
	pos = at
	m._gui_input(e)


func _move(m: MiniGame, to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.relative = to - pos
	pos = to
	m._gui_input(e)


func _hold(m: MiniGame, want: bool, at: Vector2) -> void:
	if want and not holding:
		_btn(m, true, at)
	elif not want and holding:
		_btn(m, false, at)
	elif want:
		_move(m, at)


func _swipe(m: MiniGame, dir: Vector2) -> void:
	var c := m.size / 2.0
	_btn(m, true, c)
	_move(m, c + dir * 90.0)
	_btn(m, false, c + dir * 90.0)


func _process(delta: float) -> void:
	var m: MiniGame = main.mini
	if m == null or m.over or m._ready_left > 0.0:
		return
	wait -= delta
	var c := m.size / 2.0
	if m is LiftGame:
		_hold(m, m.h < m.zone_c, c)
	elif m is PickGame:
		if m.lock > 0.0:
			step = 0
		elif step == 0:
			_btn(m, true, m.cam.unproject_position(m.nodes[m.target].global_position))
			step = 1
		elif step == 1:
			_move(m, m.cam.unproject_position(m.basket.global_position))
			step = 2
		elif step == 2:
			_btn(m, false, pos)
			step = 0
	elif m is PourGame:
		if m.lock > 0.0:
			if holding:
				_btn(m, false, pos)
		elif not holding:
			_btn(m, true, c)
		elif m.level + m.froth >= m.target - 0.015:
			_btn(m, false, pos)
		else:
			_move(m, c - Vector2(0, 150))
	elif m is BalanceGame:
		_hold(m, true, c + Vector2(-signf(m.x + m.vx * 0.35) * minf(absf(m.x + m.vx * 0.35) * 500.0, 230.0), 0))
	elif m is BeatGame:
		if m.judged < BeatGame.BEATS and m.time >= m.beat_times[m.judged] - 0.02 and wait <= 0.0:
			wait = 0.3
			var d: Vector2 = m.beat_dirs[m.judged]
			if d == Vector2.ZERO:
				_btn(m, true, c)
				_btn(m, false, c)
			else:
				_swipe(m, d)
	elif m is CatchGame:
		var best = null
		for d in m.drops:
			if not d.bad and (best == null or d.node.position.y < best.node.position.y):
				best = d
		var tx: float = best.node.position.x if best != null else 0.0
		for d in m.drops:
			if d.bad and d.node.position.y < 4.0 and absf(d.node.position.x - tx) < 0.9:
				tx += 1.3 if tx < d.node.position.x - 0.01 or tx > 2.0 else -1.3
		_hold(m, true, m.cam.unproject_position(m.set3d.global_position + Vector3(tx, 0, 1.4)))
	elif m is MemoryGame:
		if not m.face_down or m.hide_at >= 0.0 or wait > 0.0:
			return
		wait = 0.15
		var want := -1
		for i in m.cards.size():
			var cd: Dictionary = m.cards[i]
			if cd.done or cd.up:
				continue
			if m.open.size() == 1 and cd.kind != m.cards[m.open[0]].kind:
				continue
			want = i
			break
		if want >= 0:
			var at: Vector2 = m.card_rect(want).get_center()
			_btn(m, true, at)
			_btn(m, false, at)
	elif m is HaggleGame:
		if m.lock > 0.0 or wait > 0.0:
			return
		wait = 0.3
		var lo := 0.0
		var hi := 1.0
		var pad := 0.03 if m.tier >= 2 else 0.0
		for mk in m.marks:
			if mk[1] < 0.0:
				lo = maxf(lo, mk[0] - pad)
			else:
				hi = minf(hi, mk[0] + pad)
		var t: Rect2 = m.track()
		var y := t.get_center().y
		_btn(m, true, Vector2(t.position.x + t.size.x * m.offer, y))
		_move(m, Vector2(t.position.x + t.size.x * (lo + hi) / 2.0, y))
		_btn(m, false, pos)
	elif m is TraceGame:
		if m.lock > 0.0:
			return
		_hold(m, true, m.pt(m.prog))
	elif m is RunGame:
		if wait > 0.0:
			return
		var blocked := {}
		var mine := ""
		for t in m.things:
			if t.kind in ["rock", "log", "branch"] and t.node.position.z > -11.0 and t.node.position.z < 0.5:
				blocked[t.lane] = t
		if blocked.has(m.lane):
			var t: Dictionary = blocked[m.lane]
			mine = t.kind
			if mine == "log" or mine == "branch":
				if t.node.position.z > -4.5:
					_swipe(m, Vector2.UP if mine == "log" else Vector2.DOWN)
					wait = 0.5
			else:
				for l in [m.lane - 1, m.lane + 1]:
					if l >= 0 and l <= 2 and not blocked.has(l):
						_swipe(m, Vector2(l - m.lane, 0))
						wait = 0.2
						return
				_swipe(m, Vector2(1 if m.lane == 0 else -1, 0))
				wait = 0.2
