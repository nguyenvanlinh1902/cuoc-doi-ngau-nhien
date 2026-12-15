extends SceneTree
## Bot chơi ngẫu nhiên nhiều cuộc đời để bắt lỗi luật chơi và dữ liệu.
## Chạy: godot --headless --path game -s tests/sim.gd -- 2000

func _init() -> void:
	var n := 2000
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		n = int(args[0])
	var content := Content.new()
	var bot := RandomNumberGenerator.new()
	bot.seed = 12345
	var endings := {}
	var events_seen := {}
	var total_steps := 0
	var games := 0
	var bad := 0
	for i in n:
		var life := Life.new(content, i + 1)
		life.begin()
		var guard := 0
		while life.scene.k != "recap":
			guard += 1
			if guard > 500:
				bad += 1
				push_error("Cuộc đời %d không kết thúc" % i)
				break
			match life.scene.k:
				"event":
					var ev := content.event(life.scene.id)
					events_seen[life.scene.id] = true
					if life.text_of(ev.intro) == "":
						bad += 1
						push_error("Sự kiện trống chữ: " + life.scene.id)
					var idx := bot.randi_range(0, ev.choices.size() - 1)
					var ch: Dictionary = ev.choices[idx]
					if ch.has("roll") and bot.randi_range(0, 3) == 0:
						games += 1
						life.resolve_game(idx, bot.randi_range(0, 3))
					else:
						life.choose(idx)
					total_steps += 1
				"outcome":
					if "$" in life.scene.text:
						bad += 1
						push_error("Còn biến chưa thay: " + life.scene.text)
					life.next()
				"groups":
					life.open_group(bot.randi_range(0, content.manifest.groups.size() - 1))
				"careers":
					var cs: Array = content.manifest.groups[life.scene.group].careers
					life.pick_career(bot.randi_range(0, cs.size() - 1))
				"death", "ending":
					endings[life.ending] = endings.get(life.ending, 0) + 1
					if life.scene.k == "ending" and not content.endings.has(life.ending):
						bad += 1
						push_error("Kết cục không có chữ: " + life.ending)
					life.next()
				_:
					bad += 1
					push_error("Màn lạ: " + str(life.scene.k))
					break
	var names := endings.keys()
	names.sort_custom(func(a, b): return endings[a] > endings[b])
	print("Cuộc đời: %d | lượt chọn trung bình: %.1f | mini game giả lập: %d" % [n, float(total_steps) / n, games])
	print("Sự kiện đã gặp: %d / %d" % [events_seen.size(), content.events.size()])
	print("Kết cục đã gặp: %d (kể cả Chết sớm) / %d" % [names.size(), content.endings.size() + 1])
	for k in names.slice(0, 8):
		print("  %5.1f%%  %s" % [100.0 * endings[k] / n, k])
	print("LỖI: %d" % bad)
	quit(1 if bad > 0 else 0)
