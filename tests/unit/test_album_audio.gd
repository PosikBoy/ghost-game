extends RefCounted


func test_localized_voice_after_silence_and_muted_playback(tree: SceneTree) -> bool:
	var player := AlbumAudio.new()
	tree.root.add_child(player)
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, false)
	var ok := _check_voice(player)
	AudioServer.set_bus_mute(0, true)
	player.listen(PackedStringArray(["tea", "cord"]))
	ok = ok and not player.playing
	AudioServer.set_bus_mute(0, muted)
	TranslationServer.set_locale(original)
	player.free()
	return ok


func _check_voice(player: AlbumAudio) -> bool:
	var last := PackedByteArray()
	for locale in ["ru", "en"]:
		TranslationServer.set_locale(locale)
		player.listen(PackedStringArray(["montage"]))
		var stream := player.stream as AudioStreamWAV
		var voice: AudioStreamWAV = AlbumAudio.VOICES[locale]
		if voice.format != AudioStreamWAV.FORMAT_16_BITS or voice.stereo:
			return false
		if not stream or stream.mix_rate != voice.mix_rate or stream.get_length() < 3.0:
			return false
		var samples := stream.data
		var offset := 2 * roundi(1.75 * stream.mix_rate)
		var gap := samples.slice(3 * stream.mix_rate, offset)
		if gap.count(0) != gap.size() or samples.slice(offset) != voice.data:
			return false
		if voice.data == last or voice.data.count(0) == voice.data.size():
			return false
		last = voice.data
	return true
