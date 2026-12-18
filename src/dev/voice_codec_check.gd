extends SceneTree
## P2-14 codec smoke check: encode one second of a 220 Hz tone with the same Opus settings the game uses.
##   godot --headless -s res://src/dev/voice_codec_check.gd   -> prints VOICE CODEC PASS / FAIL


func _init() -> void:
	var enc := TwoVoipOpusEncoder.new()
	var ok := enc.initialize(48000, 1, 960) == OK
	enc.set_bitrate(16000)
	enc.set_signal_type(TwoVoipOpusEncoder.SIGNAL_VOICE)
	var total := 0
	var packets := 0
	for chunk: int in 50:  # 50 x 20 ms
		var pcm := PackedVector2Array()
		pcm.resize(960)
		for i: int in 960:
			var s := 0.4 * sin(TAU * 220.0 * float(chunk * 960 + i) / 48000.0)
			pcm[i] = Vector2(s, s)
		var pkt: PackedByteArray = enc.encode_chunk(pcm, PackedByteArray())
		if pkt.size() > 0:
			packets += 1
			total += pkt.size()
	var kbps := total * 8.0 / 1000.0
	print("opus packets: %d, bytes: %d, ~%.1f kbps" % [packets, total, kbps])
	ok = ok and packets == 50 and kbps > 4.0 and kbps < 40.0
	print("VOICE CODEC %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
