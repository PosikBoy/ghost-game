class_name AlbumPanel
extends VBoxContainer

signal changed
signal closed
signal listen(ids: PackedStringArray)

enum Page { INDEX, SCENE, PAIR, MONTAGE }

var album: SoundAlbum
var available := PackedStringArray()
var destination := ""
var reduced := false

var _page := Page.INDEX
var _id := ""
var _draft := PackedStringArray()
var _view: Array = []
var _voice_locale := ""
var _title := Label.new()
var _index := VBoxContainer.new()
var _status := Label.new()
var _entries: Dictionary[String, ActionButton] = {}
var _pair: ActionButton
var _montage: ActionButton
var _editor := VBoxContainer.new()
var _preview := Label.new()
var _instruction := Label.new()
var _choices: Dictionary[String, ActionButton] = {}
var _play: ActionButton
var _swap: ActionButton
var _reset: ActionButton
var _install: ActionButton
var _scene: ActionButton
var _stage := AlbumStage.new()
var _doors := DoorArt.new()
var _clock := AlarmClock.new()
var _note := Label.new()
var _close: ActionButton
var _back: ActionButton
var _inspect: ActionButton
var _replay: ActionButton


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_title.name = "AlbumTitle"
	_title.theme_type_variation = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_build_index()
	_build_editor()
	_build_scene()
	var nav := HBoxContainer.new()
	add_child(nav)
	_close = Palette.action(nav, "AlbumClose", "album.close", closed.emit)
	_back = Palette.action(nav, "AlbumBack", "", home)
	_inspect = Palette.action(nav, "AlbumInspect", "", _inspect_scene, Palette.MINT)
	_replay = Palette.action(nav, "AlbumReplay", "album.replay", _start_montage, Palette.MINT)
	_install = Palette.action(nav, "AlbumInstall", "album.pair.install", _apply_ring, Palette.MINT)
	_reset = Palette.action(nav, "AlbumReset", "album.pair.reset", _restore_ring)
	_back.exclude_simultaneous_presses_with(_install)
	_install.exclude_simultaneous_presses_with(_reset)


func _build_index() -> void:
	add_child(_index)
	_index.size_flags_vertical = SIZE_EXPAND_FILL
	_index.add_theme_constant_override("separation", 8)
	for id: String in SoundAlbum.IDS:
		var item := Palette.action(_index, "Album" + id.capitalize(), "", _open_scene.bind(id))
		item.size_flags_vertical = SIZE_EXPAND_FILL
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.draw.connect(_draw_icon.bind(item, id))
		_entries[id] = item
	_index.add_child(_status)
	_status.name = "AlbumStatus"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", Palette.GOLD)
	var actions := HBoxContainer.new()
	_index.add_child(actions)
	_pair = Palette.action(actions, "AlbumPair", "", _open_editor, Palette.MINT)
	_montage = Palette.action(actions, "AlbumMontage", "", _start_montage, Palette.GOLD)


func _build_editor() -> void:
	add_child(_editor)
	_editor.size_flags_vertical = SIZE_EXPAND_FILL
	_editor.add_theme_constant_override("separation", 8)
	_preview.name = "AlbumPreview"
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_preview.size_flags_vertical = SIZE_EXPAND_FILL
	_preview.add_theme_color_override("font_color", Palette.GOLD)
	_preview.custom_minimum_size.y = 42
	_preview.draw.connect(_draw_preview)
	_editor.add_child(_preview)
	_instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_editor.add_child(_instruction)
	for id: String in SoundAlbum.IDS:
		var item := Palette.action(_editor, "Pick" + id.capitalize(), "", _pick.bind(id))
		item.draw.connect(_draw_icon.bind(item, id))
		_choices[id] = item
	var row := HBoxContainer.new()
	_editor.add_child(row)
	_play = Palette.action(row, "AlbumPlay", "album.pair.play", _play_pair, Palette.MINT)
	_swap = Palette.action(row, "AlbumSwap", "album.pair.swap", _swap_pair)


func _build_scene() -> void:
	_scene = Palette.action(self, "AlbumScene", "", _inspect_scene)
	_scene.size_flags_vertical = SIZE_EXPAND_FILL
	_scene.custom_minimum_size.y = 182
	for art: Control in [_stage, _doors, _clock]:
		_scene.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		art.mouse_filter = MOUSE_FILTER_IGNORE
		art.clip_contents = true
	_note.name = "AlbumNote"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_color_override("font_color", Palette.GOLD)
	add_child(_note)


func home() -> void:
	if _page != Page.INDEX:
		listen.emit(PackedStringArray())
	_voice_locale = ""
	_stage.set_process(false)
	_page = Page.INDEX
	_id = ""
	_draft.clear()
	if is_node_ready() and album:
		present()


func _open_scene(id: String) -> void:
	if _page == Page.INDEX and id in available:
		_id = id
		_page = Page.SCENE
		present()


func _inspect_scene() -> void:
	if _page != Page.SCENE or _id not in available:
		return
	if album.inspect(_id, available):
		changed.emit()
	listen.emit(PackedStringArray([_id]))


func _open_editor() -> void:
	if _page == Page.INDEX and album.found.size() >= 2:
		_draft = album.installed()
		_page = Page.PAIR
		present()


func _pick(id: String) -> void:
	if _page != Page.PAIR or id not in album.found:
		return
	if id in _draft:
		_draft.remove_at(_draft.find(id))
	elif _draft.size() < 2:
		_draft.append(id)
	present()


func _play_pair() -> void:
	if _page == Page.PAIR and _draft.size() == 2:
		listen.emit(_draft.duplicate())


func _swap_pair() -> void:
	if _page == Page.PAIR and _draft.size() == 2:
		_draft.reverse()
		present()


func _apply_ring() -> void:
	if _page == Page.PAIR and album.install(_draft):
		home()
		changed.emit()


func _restore_ring() -> void:
	if _page == Page.PAIR:
		album.reset()
		home()
		changed.emit()


func _start_montage() -> void:
	if not album.complete() or _page not in [Page.INDEX, Page.MONTAGE]:
		return
	_page = Page.MONTAGE
	_id = "montage"
	_stage.rewind(reduced)
	_voice_locale = TranslationServer.get_locale()
	present()
	listen.emit(PackedStringArray(["montage"]))


func present() -> void:
	if not is_visible_in_tree():
		_stage.set_process(false)
		_voice_locale = ""
		_view.clear()
		return
	var locale := TranslationServer.get_locale()
	var view := [
		locale,
		get_theme_default_font_size(),
		_page,
		_id,
		_draft.duplicate(),
		album.snapshot(),
		available.duplicate(),
		destination,
		reduced
	]
	if _view == view:
		return
	_view = view
	var index := _page == Page.INDEX
	var editing := _page == Page.PAIR
	_index.visible = index
	_editor.visible = editing
	_scene.visible = not index and not editing
	_note.visible = _scene.visible
	_back.visible = not index
	_back.text = tr("album.pair.cancel" if editing else "album.back")
	_close.visible = index
	_inspect.visible = _page == Page.SCENE
	_replay.visible = _page == Page.MONTAGE
	_install.visible = editing
	_reset.visible = editing and not album.installed().is_empty()
	match _page:
		Page.INDEX:
			_present_index()
		Page.PAIR:
			_present_editor()
		_:
			_present_scene()
	if _page == Page.MONTAGE and _voice_locale != locale:
		_voice_locale = locale
		_stage.rewind(reduced)
		listen.emit(PackedStringArray(["montage"]))


func _present_index() -> void:
	var count := album.found.size()
	_title.text = tr("album.title") + " · %d/5" % count
	var pt := 18 if get_theme_default_font_size() >= 19 else 16
	for id in _entries:
		var item := _entries[id]
		var key := destination if id == "tea" and not destination.is_empty() else id
		var hint := "album.find." + key if id in available else "album.lock." + id
		item.text = tr("album." + id) + "\n" + tr(hint)
		item.disabled = id not in available
		ShopTheme.button(item, ShopTheme.SEA if id in album.found else ShopTheme.STEEL, pt)
		for state in ["normal", "pressed", "hover", "disabled"]:
			item.get_theme_stylebox(state).content_margin_left = 54
		item.queue_redraw()
	_pair.disabled = count < 2
	_pair.text = tr("album.pair")
	var ring := album.installed()
	if ring.is_empty():
		_status.text = tr("album.needed" if not album.complete() else "album.default")
	else:
		_status.text = tr("album.ring") + " · " + _pair_names(ring)
	_montage.disabled = not album.complete()
	_montage.text = tr("album.montage")
	for item in [_pair, _montage]:
		item.add_theme_font_size_override("font_size", pt)


func _present_editor() -> void:
	_title.text = tr("album.pair.title")
	var complete := _draft.size() == 2
	_instruction.text = tr("album.pair.edit" if complete else "album.pair.ask")
	_preview.text = _pair_names(_draft)
	_preview.queue_redraw()
	_play.disabled = not complete
	_swap.disabled = not complete
	_install.disabled = not complete
	for id in _choices:
		var item := _choices[id]
		var number := _draft.find(id)
		item.visible = id in album.found
		item.disabled = complete and number == -1
		var prefix := "%d. " % (number + 1) if number >= 0 else ""
		item.text = prefix + tr("album.short." + id)
		ShopTheme.button(item, ShopTheme.SEA if number >= 0 else ShopTheme.STEEL)
		item.queue_redraw()


func _present_scene() -> void:
	var montage := _page == Page.MONTAGE
	var done := _id in album.found
	var key := destination if _id == "tea" and not destination.is_empty() else _id
	_title.text = tr("album.six" if montage else "album." + _id)
	_note.text = tr("album.voice" if montage else "album.find." + key)
	if done:
		_note.text += "\n" + tr("album.got." + _id)
	_inspect.text = tr("album.replay" if done else "album.inspect")
	_scene.disabled = montage
	_scene.accessibility_name = _note.text
	_clock.visible = _id == "weekend"
	_doors.visible = _id in ["slippers", "lawyer"]
	_stage.visible = not _clock.visible and not _doors.visible
	_stage.present(_id, destination, done, reduced)
	if _doors.visible:
		_doors.present(_id, "")
	if _clock.visible:
		_clock.present("spoon")


func _draw_icon(button: ActionButton, id: String) -> void:
	var middle := Vector2(26, button.size.y / 2)
	AlbumArt.icon(button, id, middle, 2)
	if _page == Page.INDEX and id in album.found:
		var mark := middle + Vector2(10, 5)
		button.draw_rect(Rect2(mark, Vector2(15, 15)), ShopTheme.INK)
		for i in 4:
			button.draw_rect(Rect2(mark + Vector2(2 + i, 6 + i), Vector2(2, 3)), Palette.MINT)
		for i in 8:
			button.draw_rect(Rect2(mark + Vector2(5 + i, 9 - i), Vector2(2, 3)), Palette.MINT)


func _pair_names(pair: PackedStringArray) -> String:
	var names := PackedStringArray()
	for id in pair:
		names.append(tr("album.short." + id))
	while names.size() < 2:
		names.append("—")
	return " → ".join(names)


func _draw_preview() -> void:
	for i in _draft.size():
		var x := 24.0 if i == 0 else _preview.size.x - 24
		AlbumArt.icon(_preview, _draft[i], Vector2(x, _preview.size.y / 2), 2)
