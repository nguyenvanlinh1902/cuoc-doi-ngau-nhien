class_name Music
extends Node
## Nhạc nền tự tổng hợp (không cần file âm thanh): mỗi "tâm trạng" là một vòng hợp âm
## với tiếng đàn rải, tiếng nền và một giai điệu ngũ cung. Dựng ở luồng phụ rồi phát lặp.

const RATE := 11025
const MOODS := {
	"calm": {"bpm": 72, "chords": [[53, 57, 60], [57, 60, 64], [50, 53, 57], [58, 62, 65]], "scale": [65, 67, 69, 72, 74], "seed": 3},
	"warm": {"bpm": 84, "chords": [[60, 64, 67], [55, 59, 62], [57, 60, 64], [53, 57, 60]], "scale": [72, 74, 76, 79, 81], "seed": 7},
	"bright": {"bpm": 104, "chords": [[62, 66, 69], [57, 61, 64], [59, 62, 66], [55, 59, 62]], "scale": [74, 76, 78, 81, 83], "seed": 11},
	"sad": {"bpm": 64, "chords": [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]], "scale": [69, 72, 74, 76, 79], "seed": 5},
	"dark": {"bpm": 58, "chords": [[50, 53, 57], [46, 50, 53], [55, 58, 62], [45, 49, 52]], "scale": [62, 65, 67, 69, 72], "seed": 13},
}
const MOOD_LABEL := {"calm": "Lặng", "warm": "Ấm áp", "bright": "Rạng rỡ", "sad": "Tiếc nuối", "dark": "U tối"}

var player := AudioStreamPlayer.new()
var _cache := {}
var _want := ""
var _mutex := Mutex.new()


func _ready() -> void:
	add_child(player)
	player.volume_db = -8.0


## Nhóm nhạc cho từng kết cục, đoán theo tên.
static func mood_for(ending_id: String) -> String:
	var s := ending_id.to_lower()
	for k in ["sa ngã", "nợ nần", "chết sớm", "liều lĩnh"]:
		if k in s: return "dark"
	for k in ["tiếc nuối", "lạnh", "trả giá", "đi xa"]:
		if k in s: return "sad"
	for k in ["thịnh vượng", "nổi tiếng", "vận may", "thương hiệu", "ông chủ", "bậc thầy", "đôi tay vàng", "của cải"]:
		if k in s: return "bright"
	for k in ["bình thường", "giản dị", "thông thái", "ý nghĩa", "sống khỏe"]:
		if k in s: return "calm"
	return "warm"


func play(mood: String) -> void:
	if mood == _want:
		return
	_want = mood
	if _cache.has(mood):
		_start(mood)
	else:
		WorkerThreadPool.add_task(_render_task.bind(mood))


func set_on(on: bool) -> void:
	player.volume_db = -8.0 if on else -80.0


func _start(mood: String) -> void:
	if mood != _want:
		return
	player.stream = _cache[mood]
	player.play()


func _render_task(mood: String) -> void:
	var wav := render(MOODS[mood])
	_mutex.lock()
	_cache[mood] = wav
	_mutex.unlock()
	_start.call_deferred(mood)


static func render(m: Dictionary) -> AudioStreamWAV:
	var beat: float = 60.0 / m.bpm
	var bars: int = m.chords.size() * 2
	var n := int(bars * 4 * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = m.seed
	var last := 2
	for bar in bars:
		var chord: Array = m.chords[bar % m.chords.size()]
		var t0 := bar * 4 * beat
		# tiếng nền: gốc và quãng năm, vào chậm
		_note(buf, t0, chord[0] - 12, 4 * beat, 0.11, 0.5)
		_note(buf, t0, chord[2] - 12, 4 * beat, 0.07, 0.5)
		# đàn rải móc đơn
		for i in 8:
			var tone: int = chord[[0, 1, 2, 1, 0, 2, 1, 2][i]]
			_note(buf, t0 + i * beat * 0.5, tone, beat * 1.1, 0.10, 0.0)
		# giai điệu: bước gần trong thang ngũ cung, có chỗ nghỉ
		var b := 0.0
		while b < 4.0:
			var dur: float = [1.0, 1.0, 2.0, 0.5][rng.randi_range(0, 3)]
			if rng.randf() < 0.78:
				last = clampi(last + rng.randi_range(-2, 2), 0, m.scale.size() - 1)
				_note(buf, t0 + b * beat, m.scale[last], dur * beat * 1.3, 0.15, 0.0)
			b += dur
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


## Cộng một nốt vào bộ đệm; đuôi nốt vòng về đầu để vòng lặp liền mạch.
static func _note(buf: PackedFloat32Array, t: float, midi: int, dur: float, amp: float, attack: float) -> void:
	var n := buf.size()
	var start := int(t * RATE)
	var len := int(dur * RATE)
	var w := TAU * 440.0 * pow(2.0, (midi - 69) / 12.0) / RATE
	var att := maxf(attack * RATE, 40.0)
	for i in len:
		var env: float
		if attack > 0.0:
			env = minf(i / att, 1.0) * minf((len - i) / att, 1.0)
		else:
			env = minf(i / att, 1.0) * exp(-3.5 * i / len)
		var j := (start + i) % n
		buf[j] += amp * env * (sin(w * i) + 0.3 * sin(2.0 * w * i))
