extends RefCounted
# Temporary procedural sounds, to be replaced by real recordings.

static func noise(seconds: float, smooth: float, fade: bool, loop: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var value := 0.0
	for i in count:
		value = lerpf(value, randf_range(-1.0, 1.0), smooth)
		var gain := pow(1.0 - float(i) / count, 3.0) if fade else 0.7 + 0.3 * sin(TAU * 3.0 * i / rate)
		data.encode_s16(i * 2, int(value * gain * 20000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	return wav

static func wail() -> AudioStreamWAV:
	var wav := noise(3.0, 1.0, false, false)
	var data := wav.data
	var phase := 0.0
	for i in data.size() / 2:
		var t := i / 22050.0
		phase += TAU * (520.0 + 60.0 * sin(t * 7.0) - 40.0 * t) / 22050.0
		data.encode_s16(i * 2, int(sin(phase) * pow(sin(PI * t / 3.0), 2.0) * 3500))
	wav.data = data
	return wav
