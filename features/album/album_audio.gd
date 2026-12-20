class_name AlbumAudio
extends AudioStreamPlayer

const RATE := 22050
const VOICES := {
	"ru": preload("res://features/album/sixth_ru.wav"),
	"en": preload("res://features/album/sixth_en.wav"),
}
const TRACKS := ["cord", "tea", "slippers", "lawyer", "weekend"]

var _clips: Dictionary[String, AudioStreamWAV] = {}


func listen(ids: PackedStringArray) -> void:
	stop()
	if ids.is_empty() or AudioServer.is_bus_mute(0):
		return
	var locale := TranslationServer.get_locale().get_slice("_", 0)
	var key := locale if ids[0] == "montage" else ",".join(ids)
	if not _clips.has(key):
		_clips[key] = _mix(ids, locale)
	stream = _clips[key]
	play()


func _mix(ids: PackedStringArray, locale: String) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	if ids[0] == "montage":
		bytes.resize(2 * roundi(1.75 * RATE))
		for i in TRACKS.size():
			_cue(bytes, TRACKS[i], 0.30 * i)
		for i in range(roundi(1.5 * RATE), roundi(1.75 * RATE)):
			bytes.encode_s16(i * 2, 0)
		var voice: AudioStreamWAV = VOICES.get(locale, VOICES.en)
		bytes.append_array(voice.data)
	else:
		bytes.resize(2 * roundi(RATE * 0.6 * ids.size()))
		for i in ids.size():
			_cue(bytes, ids[i], 0.6 * i)
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	return clip


func _cue(buffer: PackedByteArray, id: String, start: float) -> void:
	match id:
		"cord":
			_note(buffer, start, 1600, 0.034)
			_note(buffer, start + 0.14, 640, 0.065)
		"tea":
			for i in 3:
				_note(buffer, start + i * 0.12, 1180 + i * 175, 0.26)
		"slippers":
			for i in 2:
				_note(buffer, start + i * 0.23, 137 + 41 * i, 0.16, -80)
		"lawyer":
			_note(buffer, start, 800, 0.05)
			_note(buffer, start + 0.07, 490, 0.17, 290)
			_note(buffer, start + 0.20, 710, 0.35, -390)
		"weekend":
			_note(buffer, start, 2150, 0.065)
			_note(buffer, start + 0.12, 1350, 0.15, 700, true)


func _note(
	buffer: PackedByteArray, start: float, hz: float, length: float, slide := 0.0, reverse := false
) -> void:
	var offset := roundi(start * RATE)
	for i in roundi(length * RATE):
		var pos := 2 * (offset + i)
		var t := float(i) / RATE
		var age := length - t if reverse else t
		var envelope := minf(1, age * 500) * exp(-4.2 * age / length)
		var phase := TAU * t * (hz + 0.5 * slide * t / length)
		var sample := sin(phase) + 0.32 * sin(phase * 2.03) + 0.16 * sin(phase * 3.8)
		var mixed := buffer.decode_s16(pos) + roundi(8300 * envelope * sample)
		buffer.encode_s16(pos, clampi(mixed, -32767, 32767))
