extends "res://tests/playtests/quiet_case.gd"

const FORWARD := ["cord", "tea"]
const REVERSE := ["tea", "cord"]

var _variant_b := false
var _expected: Dictionary
var _income: float


func test_silent_pairs_cancel_install_and_restart(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	for variant in [false, true]:
		_variant_b = variant
		for order in [FORWARD, REVERSE]:
			await launch(variant)
			_expected = _game.state.snapshot()
			_income = _game.state.income()
			if not _ready_pair() or not await _prepare(order) or not await _install(order):
				printerr("Quiet trial failed in editor, B = ", variant, ", order ", order)
				return false
			await launch(variant, true)
			if not await _answer(order):
				printerr("Quiet trial failed after restart, B = ", variant, ", order ", order)
				return false
	return true


func _unchanged() -> bool:
	return _game.state.snapshot() == _expected and _game.state.income() == _income


func _marks(order: Array) -> bool:
	var shown := _variant_b and not order.is_empty()
	var expected := PackedStringArray(order) if shown else PackedStringArray()
	return (
		trial.marks.is_visible_in_tree() == shown
		and trial.marks.pair == expected
		and not _game._journal.player.playing
		and _unchanged()
	)


func _pair(order: Array, heard := false) -> bool:
	var first := _game.tr("album.short." + order[0])
	var second := _game.tr("album.short." + order[1])
	return (
		editor._draft == PackedStringArray(order)
		and _label("AlbumPreview") == first + " → " + second
		and _button("AlbumPlay").is_visible_in_tree()
		and not _button("AlbumPlay").disabled
		and not _button("AlbumInstall").disabled
		and _marks(order if heard else [])
	)


func _ready_pair() -> bool:
	var state := _game.state
	return (
		AudioServer.is_bus_mute(0)
		and _game.options.large
		and _game.options.reduced
		and _game.options.language == language
		and not state.radio
		and state.reels.level("kitchen") == 0
		and state.reels.level("workshop") == 0
		and state.album.found == PackedStringArray(FORWARD)
		and state.album.installed().is_empty()
		and _pair(FORWARD)
	)


func _prepare(order: Array) -> bool:
	var point := _button("AlbumPlay").get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false, true)
	if not _pair(FORWARD):
		return false
	await _tap("AlbumPlay")
	if order == FORWARD:
		return _pair(FORWARD, true)
	if not _pair(FORWARD, true):
		return false
	await _tap("AlbumPlay")
	if not _pair(FORWARD, true):
		return false
	var other := "en" if language == "ru" else "ru"
	await _language("English" if other == "en" else "Russian")
	await settle()
	if _game.options.language != other or not _pair(FORWARD, true):
		return false
	return await _reverse_and_remove()


func _reverse_and_remove() -> bool:
	await _tap("AlbumSwap")
	if not _pair(REVERSE):
		return false
	await _tap("AlbumPlay")
	if not _pair(REVERSE, true):
		return false
	await _tap("PickCord")
	await _tap("AlbumPlay")
	if (
		not _marks([])
		or editor._draft != PackedStringArray(["tea"])
		or not _button("AlbumPlay").disabled
		or not _button("AlbumInstall").disabled
	):
		return false
	await _tap("PickCord")
	if not _pair(REVERSE):
		return false
	await _tap("AlbumPlay")
	return _pair(REVERSE, true)


func _install(order: Array) -> bool:
	await _tap("AlbumInstall")
	_expected.album.ring = order.duplicate()
	if not _button("AlbumPair").is_visible_in_tree() or not _marks([]):
		return false
	# Cancel a different preview without replacing the installed ring.
	await _tap("AlbumPair")
	if not _pair(order):
		return false
	await _tap("AlbumSwap")
	await _tap("AlbumPlay")
	if not _pair(REVERSE if order == FORWARD else FORWARD, true):
		return false
	await _tap("AlbumBack")
	if not _button("AlbumPair").is_visible_in_tree() or not _marks([]):
		return false
	await _tap("AlbumClose")
	await tap("JournalBack")
	return _badge(order) and _unchanged()


func _badge(order: Array) -> bool:
	var badge := _game.find_child("PipeBadge", true, false) as PipeBadge
	return (
		_game.state.room == "kitchen"
		and badge.is_visible_in_tree()
		and badge.pair == PackedStringArray(order)
	)


func _answer(order: Array) -> bool:
	if not _unchanged() or not _button("Reply").is_visible_in_tree():
		return false
	if _button("Reels").is_visible_in_tree() or _button("Tea").is_visible_in_tree():
		return false
	await _tap("Radiator" if order == FORWARD else "Reply")
	if not _game.state.answering or not _badge(order):
		return false
	for id in ["Light", "Knock", "Send"]:
		await _tap(id)
	if not _game.state.solved or _game.state.answering or not _unchanged():
		return false
	return order == FORWARD or await _reopen(order)


func _reopen(order: Array) -> bool:
	await tap("Journal")
	if _button("Bells").is_visible_in_tree() or _button("Alarm").is_visible_in_tree():
		return false
	await _tap("Album")
	await _tap("AlbumPair")
	editor = _game._journal._activity as AlbumPanel
	if not _pair(order):
		return false
	await _tap("AlbumPlay")
	if not _pair(order, true):
		return false
	await _tap("AlbumBack")
	return _marks([])
