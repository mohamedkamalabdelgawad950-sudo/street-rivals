extends Node
## Procedural audio: engine synth (no sample files) + UI beeps.

const RATE := 22050.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _phase := 0.0
var _phase2 := 0.0
var _lp := 0.0
var rpm := 0.0
var throttle := 0.0
var active := false
var muted := false


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.12
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = -5.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	var freq := 40.0 + rpm * 155.0
	var step := freq / RATE
	var vol := 0.0
	if active and not muted:
		vol = 0.13 + throttle * 0.15
	for i in frames:
		_phase = fmod(_phase + step, 1.0)
		_phase2 = fmod(_phase2 + step * 1.51, 1.0)
		var saw := _phase * 2.0 - 1.0
		var sq := 1.0 if _phase2 < 0.5 else -1.0
		var s := (saw * 0.55 + sq * 0.22) * vol
		# one-pole lowpass to soften the buzz
		_lp += (s - _lp) * 0.28
		var out := clampf(_lp, -1.0, 1.0)
		_playback.push_frame(Vector2(out, out))


func beep(freq := 660.0, dur := 0.09, vol := 0.22) -> void:
	if muted:
		return
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 16.0)
		var v := sin(TAU * freq * t) * env * vol
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	w.stereo = false
	w.data = data
	var p := AudioStreamPlayer.new()
	p.stream = w
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func ui_click() -> void:
	beep(880.0, 0.05, 0.12)
