class_name SoundFX
extends Node

const SAMPLE_RATE := 22050

var sfx_enabled := true
var tts_enabled := true
var _korean_voice_id := ""
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0

func _ready() -> void:
	for _i in range(6):
		var asp := AudioStreamPlayer.new()
		asp.volume_db = -6.0
		add_child(asp)
		_players.append(asp)
	_resolve_korean_voice()

func _resolve_korean_voice() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var voices := DisplayServer.tts_get_voices_for_language("ko")
	if not voices.is_empty():
		_korean_voice_id = voices[0]

func speak_korean(text: String) -> void:
	if not tts_enabled or DisplayServer.get_name() == "headless":
		return
	if _korean_voice_id.is_empty():
		_resolve_korean_voice()
	if _korean_voice_id.is_empty():
		return
	var clean := text.strip_edges()
	if clean.is_empty():
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(clean, _korean_voice_id, 85, 1.05, 1.05, 0, false)

func stop_speech() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()

func _synth_notes(notes: Array) -> AudioStreamWAV:
	# notes: Array of [freq_start, freq_end, duration_sec, delay_sec, gain, wave_type]
	var max_end := 0.05
	for n in notes:
		max_end = maxf(max_end, float(n[3]) + float(n[2]))
	var total_samples := int(ceil(max_end * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	for n in notes:
		var f0 := float(n[0])
		var f1 := float(n[1])
		var dur := float(n[2])
		var delay := float(n[3])
		var gain := float(n[4])
		var wtype := str(n[5])
		var start_i := int(delay * SAMPLE_RATE)
		var count := int(dur * SAMPLE_RATE)
		var phase := 0.0
		for k in range(count):
			var idx := start_i + k
			if idx >= total_samples:
				break
			var t := float(k) / float(maxi(1, count))
			var freq := lerpf(f0, f1, t)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := minf(1.0, float(k) / 220.0) * pow(1.0 - t, 1.6)
			var s := 0.0
			if wtype == "tri":
				s = (2.0 / PI) * asin(sin(phase))
			elif wtype == "sq":
				s = 0.65 if sin(phase) >= 0.0 else -0.65
			else:
				s = sin(phase)
			buf[idx] = clampf(buf[idx] + s * gain * env, -1.0, 1.0)

	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)
	for i in range(total_samples):
		var v := int(clampf(buf[i], -1.0, 1.0) * 32767.0)
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav

func play_sfx(kind: String, step: int = 0) -> void:
	if not sfx_enabled or DisplayServer.get_name() == "headless" or _players.is_empty():
		return
	var notes: Array = []
	match kind:
		"click":
			notes = [[560, 740, 0.055, 0.0, 0.35, "tri"]]
		"dice_clack":
			var f := 250.0 + float(randi() % 140)
			notes = [[f, f * 0.6, 0.04, 0.0, 0.3, "sq"]]
		"hop":
			var b := 360.0 + float(mini(12, step)) * 28.0
			notes = [[b, b * 1.24, 0.08, 0.0, 0.38, "sine"]]
		"coin":
			notes = [[988, 988, 0.09, 0.0, 0.36, "sine"], [1319, 1319, 0.2, 0.07, 0.38, "sine"]]
		"buy":
			notes = [[392, 392, 0.09, 0.0, 0.36, "tri"], [523, 523, 0.1, 0.07, 0.36, "tri"], [659, 659, 0.18, 0.14, 0.4, "tri"]]
		"hotel":
			notes = [
				[523, 523, 0.18, 0.0, 0.35, "tri"],
				[659, 659, 0.18, 0.08, 0.35, "tri"],
				[784, 784, 0.18, 0.16, 0.38, "tri"],
				[1047, 1047, 0.32, 0.24, 0.42, "tri"],
			]
		"double":
			notes = [[587, 587, 0.11, 0.0, 0.35, "sine"], [740, 740, 0.11, 0.06, 0.35, "sine"], [880, 880, 0.12, 0.12, 0.36, "sine"], [1175, 1175, 0.2, 0.18, 0.4, "sine"]]
		"key":
			notes = [[659, 659, 0.12, 0.0, 0.3, "sine"], [880, 880, 0.12, 0.05, 0.3, "sine"], [1047, 1047, 0.14, 0.1, 0.32, "sine"], [1319, 1319, 0.2, 0.15, 0.35, "sine"]]
		"island":
			notes = [[420, 180, 0.22, 0.0, 0.32, "tri"], [210, 130, 0.24, 0.16, 0.32, "tri"]]
		"rocket":
			notes = [[180, 920, 0.38, 0.0, 0.3, "tri"], [320, 1200, 0.32, 0.06, 0.28, "sine"]]
		"pay":
			notes = [[523, 392, 0.1, 0.0, 0.34, "tri"], [349, 262, 0.18, 0.09, 0.34, "tri"]]
		"win":
			notes = [
				[523, 523, 0.12, 0.0, 0.36, "tri"],
				[659, 659, 0.12, 0.09, 0.36, "tri"],
				[784, 784, 0.12, 0.18, 0.36, "tri"],
				[1047, 1047, 0.16, 0.27, 0.38, "tri"],
				[784, 784, 0.12, 0.38, 0.35, "tri"],
				[1319, 1319, 0.4, 0.48, 0.42, "tri"],
			]
		_:
			return
	var asp := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	asp.stream = _synth_notes(notes)
	asp.play()
