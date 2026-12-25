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
	_streams["crow"] = _noise(0.22, 14.0, 0.18)
	_streams["radio"] = _tune()
	_streams["night"] = _tone([196.0, 294.0, 392.0], 2.6, 1.6, 0.25)

var _radio: AudioStreamPlayer

## เปิดวิทยุ เสียงดังเบาตามระยะห่าง
func radio(on: bool) -> void:
	if _radio == null:
		_radio = AudioStreamPlayer.new()
		_radio.stream = _streams["radio"]
		add_child(_radio)
		_radio.finished.connect(func() -> void: if _radio_on: _radio.play())
	_radio_on = on
	if on:
		_radio.play()
	else:
		_radio.stop()

var _radio_on := false

func radio_near(d: float) -> void:
	if _radio:
		_radio.volume_db = lerpf(-4.0, -46.0, clampf(d / 22.0, 0.0, 1.0))

## ทำนองชั่วคราวแบบกล่องดนตรี แต่งขึ้นใหม่ รอเปลี่ยนเป็นเพลงจริง
func _tune() -> AudioStreamWAV:
	var notes := [67, 71, 74, 71, 69, 0, 66, 69, 64, 67, 71, 67, 62, 0, 66, 0, 67, 74, 76, 74, 71, 0, 69, 67, 66, 69, 62, 66, 67, 0, 0, 0]
	var beat := 0.34
	var n := int(notes.size() * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in notes.size():
		if notes[i] == 0:
			continue
		var f := 440.0 * pow(2.0, (notes[i] - 69) / 12.0)
		var from := int(i * beat * RATE)
		for k in mini(int(1.3 * RATE), n - from):
			var t := float(k) / RATE
			buf[from + k] += (sin(TAU * f * t) + 0.35 * sin(TAU * f * 3.0 * t) * exp(-9.0 * t)) * exp(-3.4 * t) * 0.16
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1, 1) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w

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
