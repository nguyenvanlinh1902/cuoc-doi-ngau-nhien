class_name Content
extends RefCounted
## Toàn bộ nội dung game, đọc từ JSON do tools/convert.ts sinh ra.

var manifest: Dictionary
var endings: Dictionary
var events: Dictionary = {}


func _init() -> void:
	manifest = _load("res://data/manifest.json")
	endings = _load("res://data/endings.json")
	for c in manifest.chunks:
		events.merge(_load("res://data/chunks/%s.json" % c))


func has(id: String) -> bool:
	return events.has(id)


func event(id: String) -> Dictionary:
	assert(events.has(id), "Không có sự kiện: " + id)
	return events[id]


static func _load(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "Không mở được " + path)
	var data = JSON.parse_string(f.get_as_text())
	assert(data is Dictionary, "JSON hỏng: " + path)
	return data
