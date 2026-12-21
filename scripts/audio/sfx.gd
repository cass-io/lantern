extends Node
## Autoload. Lightweight procedural tones and noise sweeps.
##
## No external audio files. Headless runs use a dummy driver; every play
## is guarded so a missing device never throws.

var _players: Array[AudioStreamPlayer] = []
var _ready_audio := false
var _breeze: AudioStreamPlayer
var _brook: AudioStreamPlayer
var _folk: AudioStreamPlayer
var _woodland_mix := 0.0


func _ready() -> void:
	_ready_audio = _audio_ok()
	if not _ready_audio:
		return
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_breeze = _loop_player(_noise_loop(2.4, 0.18, 0.22))
	_brook = _loop_player(_brook_loop())
	_folk = _loop_player(_folk_loop())
	_breeze.play()
	_brook.play()
	_folk.play()


func set_woodland_mix(amount: float) -> void:
	_woodland_mix = clampf(amount, 0.0, 1.0)
	if not _ready_audio:
		return
	if _breeze != null:
		_breeze.volume_db = lerpf(-48.0, -18.0, _woodland_mix)
	if _brook != null:
		_brook.volume_db = lerpf(-52.0, -16.0, _woodland_mix)
	if _folk != null:
		_folk.volume_db = lerpf(-54.0, -22.0, _woodland_mix)


func play(kind: StringName) -> void:
	if not _ready_audio or _players.is_empty():
		return
	var stream := _stream_for(kind)
	if stream == null:
		return
	var player := _free_player()
	player.stream = stream
	player.volume_db = -8.0
	player.play()


func _audio_ok() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if AudioServer.get_bus_count() <= 0:
		return false
	return true


func _free_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	return _players[0]


func _stream_for(kind: StringName) -> AudioStreamWAV:
	match String(kind):
		"swing":
			return _sweep(420.0, 180.0, 0.09, 0.35, false)
		"impact":
			return _thump(90.0, 0.11, 0.55)
		"heavy":
			return _thump(62.0, 0.16, 0.7)
		"bolt":
			return _sweep(640.0, 980.0, 0.12, 0.28, true)
		"bhop":
			return _sweep(220.0, 140.0, 0.07, 0.22, false)
		"slide":
			return _noise(0.16, 0.28, 0.55)
		"flask":
			return _sweep(520.0, 740.0, 0.14, 0.3, true)
		"enchant":
			return _chord(0.22)
		"pickup":
			return _sweep(700.0, 1100.0, 0.1, 0.25, true)
		"brew":
			return _sweep(300.0, 520.0, 0.18, 0.32, true)
		"parry":
			return _sweep(880.0, 440.0, 0.1, 0.4, true)
		_:
			return _thump(140.0, 0.08, 0.3)


func _sweep(from_hz: float, to_hz: float, duration: float, volume: float, rising: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(int(rate * duration), 8)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(rate)
		var u := float(i) / float(count)
		var hz := lerpf(from_hz, to_hz, u if rising or from_hz < to_hz else u)
		if not rising and from_hz > to_hz:
			hz = lerpf(from_hz, to_hz, u)
		var env := (1.0 - u) * (0.15 + 0.85 * (1.0 - u))
		var sample := int(sin(t * hz * TAU) * env * volume * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	return _wav(data, rate)


func _thump(hz: float, duration: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(int(rate * duration), 8)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(rate)
		var u := float(i) / float(count)
		var env := exp(-u * 8.0)
		var noise := (randf() * 2.0 - 1.0) * 0.35
		var sample := int((sin(t * hz * TAU) * 0.75 + noise) * env * volume * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	return _wav(data, rate)


func _noise(duration: float, volume: float, decay: float) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(int(rate * duration), 8)
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev := 0.0
	for i in count:
		var u := float(i) / float(count)
		var env := pow(1.0 - u, decay * 4.0)
		prev = lerpf(prev, randf() * 2.0 - 1.0, 0.35)
		var sample := int(prev * env * volume * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	return _wav(data, rate)


func _chord(duration: float) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(int(rate * duration), 8)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(rate)
		var u := float(i) / float(count)
		var env := sin(u * PI)
		var wave := sin(t * 392.0 * TAU) * 0.4 + sin(t * 523.25 * TAU) * 0.35 + sin(t * 659.25 * TAU) * 0.25
		var sample := int(wave * env * 0.32 * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	return _wav(data, rate)


func _loop_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = "Master"
	player.stream = stream
	player.volume_db = -48.0
	add_child(player)
	return player


func _noise_loop(duration: float, volume: float, smooth: float) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(int(rate * duration), 8)
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev := 0.0
	for i in count:
		prev = lerpf(prev, randf() * 2.0 - 1.0, smooth)
		var sample := int(prev * volume * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	var stream := _wav(data, rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	return stream


func _brook_loop() -> AudioStreamWAV:
	var rate := 22050
	var duration := 2.8
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev := 0.0
	for i in count:
		var t := float(i) / float(rate)
		prev = lerpf(prev, randf() * 2.0 - 1.0, 0.18)
		var bubble := sin(t * 420.0 * TAU) * 0.08 * (0.5 + 0.5 * sin(t * 3.1 * TAU))
		var sample := int((prev * 0.22 + bubble) * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	var stream := _wav(data, rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	return stream


func _folk_loop() -> AudioStreamWAV:
	var rate := 22050
	var duration := 4.0
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(rate)
		var wave := sin(t * 196.0 * TAU) * 0.12 + sin(t * 246.94 * TAU) * 0.08 + sin(t * 293.66 * TAU) * 0.06
		wave *= 0.55 + 0.45 * sin(t * 0.5 * TAU)
		var sample := int(wave * 32767.0)
		data.encode_s16(i * 2, clampi(sample, -32767, 32767))
	var stream := _wav(data, rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	return stream


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
