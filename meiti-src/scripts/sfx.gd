class_name Sfx
extends Node
## เสียงชั่วคราว สร้างจากโค้ดทั้งหมด ไว้แทนด้วยเสียงจริงทีหลัง

const RATE := 22050
var _streams := {}

func _ready() -> void:
	_streams["bell"] = _tone([784.0, 1175.0], 1.4, 4.0, 0.30)
	_streams["soft"] = _tone([392.0, 523.0], 0.5, 9.0, 0.22)
	_streams["stop"] = _tone([294.0, 440.0], 0.8, 6.0, 0.30)
	_streams["click"] = _noise(0.09, 60.0, 0.5)
	_streams["night"] = _tone([196.0, 294.0, 392.0], 2.6, 1.6, 0.25)

func play(id: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _streams[id]
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _tone(freqs: Array, secs: float, decay: float, vol: float) -> AudioStreamWAV:
	return _wav(secs, func(t: float) -> float:
		var s := 0.0
		for f: float in freqs:
			s += sin(TAU * f * t)
		return s / freqs.size() * exp(-decay * t) * minf(t * 200.0, 1.0) * vol)

func _noise(secs: float, decay: float, vol: float) -> AudioStreamWAV:
	return _wav(secs, func(t: float) -> float: return randf_range(-1, 1) * exp(-decay * t) * vol)

func _wav(secs: float, fn: Callable) -> AudioStreamWAV:
	var n := int(secs * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(fn.call(float(i) / RATE), -1, 1) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w
