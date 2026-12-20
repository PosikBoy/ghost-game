class_name NightPanel
extends VBoxContainer

signal changed(save: bool)

var entry := HBoxContainer.new()
var _deck := ReelDeck.new()
var _open: ActionButton
var _shield := Control.new()
var _active := false


func setup(game: VBoxContainer, panel: VBoxContainer, scene: Control) -> void:
	panel.add_child(entry)
	_open = Palette.action(entry, "Reels", "", _show_deck)
	game.add_child(self)
	add_child(_deck)
	_deck.closed.connect(_back)
	_deck.changed.connect(changed.emit.bind(true))
	scene.add_child(_deck.art)
	_deck.art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.add_child(_shield)
	_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close()


func active() -> bool:
	return _active


func close() -> void:
	_active = false
	hide()
	_shield.hide()


func _back() -> void:
	close()
	changed.emit(false)


func _show_deck() -> void:
	_active = true
	changed.emit(false)


func render(state: GameState, reduced: bool) -> void:
	_deck.render(state, reduced)


func present(state: GameState, inspecting: bool) -> bool:
	entry.visible = state.radio_solved and not inspecting
	visible = active()
	_shield.visible = visible
	if visible:
		_deck.present(state)
	elif entry.visible:
		var price := state.reels.price(state.room)
		if state.room == "workshop" and not state.radio:
			price = state.reels.price("kitchen")
		_open.text = tr("reel.title") + (" · %d" % price if price > 0 else "")
		ShopTheme.button(_open, ShopTheme.SEA if ReelDeck.affordable(state) else ShopTheme.STEEL)
	return visible
