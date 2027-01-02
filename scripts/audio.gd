extends Node
## Procedural audio: a V8 engine synth (no sample files) plus UI beeps.
##
## The engine is built from the firing frequency of a cross-plane V8 (four
## firings per crank revolution), six harmonics with a per-bank detune, an
## exhaust rasp synced to the firing order, and a two-pole lowpass whose cutoff
## opens with throttle and rpm. The rev limiter cuts the ignition, so it reads
## as a bounce, not as a pitch change.

const RATE := 22050.0
const CYLS := 4.0          # firings per revolution, V8

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var rpm := 0.0             # 0..1 of the rev range
var throttle := 0.0        # 0..1
var gear := 1
var active := false
var muted := false

# synth state
var _ph := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _bank_ph := 0.0
var _lp1 := 0.0
var _lp2 := 0.0
var _noise := 0
var _vol_s := 0.0
var _cut_s := 0.0
var _lim_ph := 0.0
var _pop_t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1337
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.12
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = -4.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()


## one engine sample; shared by the live stream and the offline dump
func _sample() -> float:
	# crank 900..8000 rpm -> firing 60..533 Hz
	var crank := 900.0 + rpm * 7100.0
	var f := crank / 60.0 * CYLS
	var dt := 1.0 / RATE
	# rev limiter: ignition cut at the top of the range
	var cut := 1.0
	if rpm > 0.965:
		_lim_ph = fmod(_lim_ph + dt * 14.0, 1.0)
		if _lim_ph < 0.42:
			cut = 0.15
	var target_vol := 0.0
	if active and not muted:
		target_vol = 0.085 + throttle * 0.135 + rpm * 0.05
	_vol_s += (target_vol - _vol_s) * 0.002
	var s := 0.0
	# harmonics with a cross-plane V8's uneven bank timing
	var amps := [1.0, 0.62, 0.42, 0.26, 0.16, 0.10]
	for k in 6:
		var hk := float(k + 1)
		_ph[k] = fmod(_ph[k] + f * hk * dt, 1.0)
		s += sin(_ph[k] * TAU) * amps[k] / pow(hk, 1.15)
	# the second bank sits a hair off, which is what makes a V8 beat
	_bank_ph = fmod(_bank_ph + f * 1.007 * dt, 1.0)
	s += sin(_bank_ph * TAU) * 0.30
	# sub octave for body at low rpm
	s += sin(_ph[0] * TAU * 0.5) * 0.35
	# exhaust rasp: noise gated by the firing pulse, only under load
	_noise = int((_noise * 1103515245 + 12345) & 0x7fffffff)
	var nz := (float(_noise) / 2147483647.0 - 0.5) * 2.0
	var pulse := pow(maxf(0.0, sin(_ph[0] * TAU)), 6.0)
	s += nz * pulse * (0.20 + throttle * 0.55) * (0.25 + rpm * 0.75)
	# a backfire pop when the throttle is lifted high in the revs
	if _pop_t > 0.0:
		_pop_t -= dt
		s += nz * 1.6 * clampf(_pop_t / 0.06, 0.0, 1.0)
	# two-pole lowpass: cutoff opens with load
	var target_cut := 220.0 + throttle * 2400.0 + rpm * 1900.0
	_cut_s += (target_cut - _cut_s) * 0.004
	var a := clampf(_cut_s / (RATE * 0.5), 0.0, 0.98)
	_lp1 += (s - _lp1) * a
	_lp2 += (_lp1 - _lp2) * a
	var out := _lp2 * 0.55 * _vol_s * cut
	return clampf(out, -0.95, 0.95)


func pop() -> void:
	_pop_t = 0.07


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	for i in frames:
		var out := _sample()
		_playback.push_frame(Vector2(out, out))


## Offline render for verification: writes a 16-bit mono WAV of the synth at a
## fixed rpm/throttle sweep, so the engine can be looked at without a speaker.
func dump_wav(path: String, seconds: float) -> void:
	var n := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	var save_rpm := rpm
	var save_thr := throttle
	var save_act := active
	active = true
	muted = false
	for i in n:
		var t := float(i) / RATE
		var seg := int(t / (seconds / 5.0))
		match seg:
			0:
				rpm = 0.08
				throttle = 0.0
			1:
				rpm = 0.35
				throttle = 1.0
			2:
				rpm = 0.62
				throttle = 1.0
			3:
				rpm = 0.88
				throttle = 1.0
			_:
				rpm = 0.99
				throttle = 0.2
		var v := int(_sample() * 32767.0)
		data.encode_s16(i * 2, v)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer("RIFF".to_utf8_buffer())
	f.store_32(36 + n * 2)
	f.store_buffer("WAVEfmt ".to_utf8_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(int(RATE))
	f.store_32(int(RATE) * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_utf8_buffer())
	f.store_32(n * 2)
	f.store_buffer(data)
	f.close()
	rpm = save_rpm
	throttle = save_thr
	active = save_act
	print("AUDIO: wrote %s (%d samples)" % [path, n])


func beep(freq := 660.0, dur := 0.09, vol := 0.22) -> void:
	if muted:
		return
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 16.0)
		var v := sin(t * freq * TAU) * env * vol
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(RATE)
	wav.stereo = false
	wav.data = data
	var p := AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = -7.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func ui_click() -> void:
	beep(880.0, 0.05, 0.16)
