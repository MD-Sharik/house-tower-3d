class_name SoundFX
extends Node
## Procedural audio synthesizer for crisp stacking chimes, slice snips, and game-over tones.

const MIX_RATE: int = 22050
const PENTATONIC_SEMITONES: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _muted: bool = false


func _ready() -> void:
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.volume_db = -6.0
		add_child(player)
		_players.append(player)


func set_muted(muted: bool) -> void:
	_muted = muted


func is_muted() -> bool:
	return _muted


func play_perfect(streak: int) -> void:
	if _muted:
		return
	var idx: int = mini(maxi(streak - 1, 0), PENTATONIC_SEMITONES.size() - 1)
	var freq: float = 523.25 * pow(2.0, float(PENTATONIC_SEMITONES[idx]) / 12.0)
	var stream := _make_tone(freq, 0.24, 0.35, true)
	_play_stream(stream, -4.0)


func play_slice() -> void:
	if _muted:
		return
	var stream := _make_slice_sound()
	_play_stream(stream, -5.0)


func play_widen() -> void:
	if _muted:
		return
	var stream := _make_chord([659.25, 783.99, 1046.50], 0.32, 0.30)
	_play_stream(stream, -4.0)


func play_game_over() -> void:
	if _muted:
		return
	var stream := _make_drop_sound()
	_play_stream(stream, -4.0)


func _play_stream(stream: AudioStreamWAV, volume_db: float) -> void:
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.play()


func _make_tone(freq: float, duration: float, amp: float, add_harmonic: bool) -> AudioStreamWAV:
	var sample_count: int = int(float(MIX_RATE) * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	for i in sample_count:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = minf(t / 0.008, 1.0) * exp(-t * 11.0)
		var val: float = sin(TAU * freq * t)
		if add_harmonic:
			val += 0.35 * sin(TAU * freq * 2.0 * t) * exp(-t * 16.0)
		var s: int = clampi(int(val * env * amp * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, s)

	return _build_wav(bytes)


func _make_chord(freqs: Array[float], duration: float, amp: float) -> AudioStreamWAV:
	var sample_count: int = int(float(MIX_RATE) * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	for i in sample_count:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = minf(t / 0.01, 1.0) * exp(-t * 8.0)
		var val: float = 0.0
		for f in freqs:
			val += sin(TAU * f * t)
		val /= float(freqs.size())
		var s: int = clampi(int(val * env * amp * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, s)

	return _build_wav(bytes)


func _make_slice_sound() -> AudioStreamWAV:
	var duration: float = 0.14
	var sample_count: int = int(float(MIX_RATE) * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	for i in sample_count:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = minf(t / 0.004, 1.0) * exp(-t * 22.0)
		var thud: float = sin(TAU * lerpf(240.0, 120.0, t / duration) * t)
		var snip: float = sin(TAU * 680.0 * t) * exp(-t * 45.0) * 0.4
		var s: int = clampi(int((thud * 0.7 + snip) * env * 0.42 * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, s)

	return _build_wav(bytes)


func _make_drop_sound() -> AudioStreamWAV:
	var duration: float = 0.42
	var sample_count: int = int(float(MIX_RATE) * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	for i in sample_count:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = minf(t / 0.01, 1.0) * exp(-t * 5.5)
		var freq: float = lerpf(320.0, 110.0, minf(t / duration, 1.0))
		var val: float = sin(TAU * freq * t) + 0.25 * sin(TAU * freq * 1.5 * t)
		var s: int = clampi(int(val * env * 0.38 * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, s)

	return _build_wav(bytes)


func _build_wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
