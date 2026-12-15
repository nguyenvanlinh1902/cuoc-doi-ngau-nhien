class_name Sfx
extends Node
## Hiệu ứng âm thanh tự tổng hợp (không cần file): trúng, hoàn hảo, trượt, thắng, thua, tích tắc.

const RATE := 22050
## Mỗi tiếng là chuỗi đoạn [tần số đầu, tần số cuối, thời lượng, âm lượng].
const DEFS := {
	"hit": [[620.0, 930.0, 0.09, 0.5]],
	"perfect": [[880.0, 880.0, 0.07, 0.5], [1320.0, 1320.0, 0.13, 0.5]],
	"miss": [[190.0, 110.0, 0.2, 0.55]],
	"tick": [[1250.0, 1250.0, 0.035, 0.3]],
	"win": [[523.0, 523.0, 0.1, 0.45], [659.0, 659.0, 0.1, 0.45], [784.0, 784.0, 0.1, 0.45], [1047.0, 1047.0, 0.3, 0.5]],
	"lose": [[392.0, 392.0, 0.16, 0.45], [330.0, 330.0, 0.16, 0.45], [262.0, 247.0, 0.34, 0.45]],
}
## Tiếng thu sẵn (Kenney Interface Sounds, CC0). Tiếng nào không có file thì tự tổng hợp.
const FILES := {"hit": "select_001", "perfect": "confirmation_001", "miss": "error_004", "tick": "click_001", "drop": "drop_002"}
static var on := true
static var _cache := {}
var _players: Array = []
var _next := 0


func _ready() -> void:
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)


func play(name: String, pitch := 1.0) -> void:
	if not on or _players.is_empty():
		return
	if not _cache.has(name):
		var f := "res://assets/sfx/%s.ogg" % FILES.get(name, "-")
		_cache[name] = load(f) if ResourceLoader.exists(f) else _make(DEFS.get(name, DEFS.hit))
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _cache[name]
	p.pitch_scale = pitch
	p.play()


static func _make(parts: Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	for part in parts:
		var n := int(part[2] * RATE)
		var phase := 0.0
		var at := bytes.size()
		bytes.resize(at + n * 2)
		for i in n:
			var k := float(i) / n
			phase += TAU * lerpf(part[0], part[1], k) / RATE
			var env := minf(i / 60.0, 1.0) * (1.0 - k) * (1.0 - k * 0.5)
			bytes.encode_s16(at + i * 2, int((sin(phase) + 0.25 * sin(phase * 2.0)) * env * part[3] * 24000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
