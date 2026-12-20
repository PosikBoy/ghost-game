class_name ReelSound
extends AudioStreamPlayer

const RATE := 22050
const NOTES := [262.0, 330.0, 392.0, 494.0, 523.0]


func play_channel(room: String, level: int) -> void:
	if level < 1 or level > NOTES.size() or AudioServer.is_bus_mute(0):
		return
	var samples := PackedByteArray()
	var step := floori(RATE * 0.21)
	samples.resize(2 * step * (level + 1))
	var upstairs := room == "workshop"
	for i in level:
		var hz: float = NOTES[i] * (1.5 if upstairs else 1.0)
		for frame in step * 2:
			var t := float(frame) / RATE
			var phase := TAU * hz * t
			var tone := sin(phase) + 0.3 * sin(phase * (3.0 if upstairs else 2.0))
			var env := minf(1, t * 240) * exp(-16 * t)
			var pos := 2 * (i * step + frame)
			samples.encode_s16(pos, samples.decode_s16(pos) + roundi(9500 * tone * env))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = samples
	stream = clip
	if AudioServer.get_driver_name() != "Dummy":
		play()
