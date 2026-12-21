extends Node
## Autoload. Lightweight procedural tones and noise sweeps.
##
## No external audio files. Headless runs use a dummy driver; every play
## is guarded so a missing device never throws.

var _players: Array[AudioStreamPlayer] = []
var _ready_audio := false


func _ready() -> void:
	_ready_audio = _audio_ok()
	if not _ready_audio:
		return
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)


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


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
