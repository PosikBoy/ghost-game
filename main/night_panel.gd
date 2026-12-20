class_name NightPanel
extends VBoxContainer

signal changed(save: bool)

enum Page { CLOSED, DECK, TEA }

var entry := HBoxContainer.new()
var _deck := ReelDeck.new()
var _open: ActionButton
var _shield := Control.new()
var _page := Page.CLOSED
var _tea := TeaPanel.new()
var _glass: ActionButton
var _trace := TeaTrace.new()
var _state: GameState


func setup(game: VBoxContainer, panel: VBoxContainer, scene: Control) -> void:
	panel.add_child(entry)
	entry.add_theme_constant_override("separation", 8)
	_open = Palette.action(entry, "Reels", "", _show_page.bind(Page.DECK))
	_open.draw.connect(_draw_link)
	_glass = Palette.action(entry, "Tea", "", _show_page.bind(Page.TEA))
	_glass.exclude_simultaneous_presses_with(_open)
	_glass.draw.connect(TeaTrace.glass.bind(_glass))
	_glass.size_flags_stretch_ratio = 1.16
	game.add_child(self)
	add_child(_deck)
	add_child(_tea)
	for header: ActionButton in game.get_node("Header").find_children(
		"*", "ActionButton", true, false
	):
		for button: ActionButton in find_children("*", "ActionButton", true, false):
			button.exclude_simultaneous_presses_with(header)
	_deck.closed.connect(_back)
	_deck.changed.connect(changed.emit.bind(true))
	_tea.closed.connect(_back)
	_tea.changed.connect(changed.emit.bind(true))
	_tea.visit.connect(_visit)
	for overlay: Control in [_deck.art, _trace, _shield]:
		scene.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close()


func active() -> bool:
	return _page != Page.CLOSED


func on_line() -> bool:
	return _page == Page.TEA


func close() -> void:
	_page = Page.CLOSED
	_deck.clear_confirmation()
	hide()
	_shield.hide()


func _back() -> void:
	close()
	changed.emit(false)


func _visit(room: String) -> void:
	if _state.tea.destination == room and _state.open_room(room):
		close()
		changed.emit(true)


func _show_page(page: Page) -> void:
	_page = page
	var first_call := on_line() and _tea.begin(_state.tea)
	changed.emit(first_call)


func render(state: GameState, reduced: bool) -> void:
	_deck.render(state, reduced)
	_trace.present(state.room, state.tea.destination)


func present(state: GameState, inspecting: bool) -> bool:
	_state = state
	entry.visible = state.radio_solved and not inspecting
	visible = active()
	_shield.visible = visible
	_deck.visible = _page == Page.DECK
	_tea.visible = on_line()
	size_flags_vertical = SIZE_EXPAND_FILL if on_line() else SIZE_FILL
	if on_line():
		_tea.present()
	elif visible:
		_deck.present(state)
	elif entry.visible:
		_present_entry(state)
	return visible


func _present_entry(state: GameState) -> void:
	_open.text = tr("reel.title")
	_glass.text = tr(state.tea.status_key())
	var pt := 17 if get_theme_default_font_size() >= 19 else 16
	ShopTheme.button(_open, ShopTheme.SEA if ReelDeck.affordable(state) else ShopTheme.STEEL, pt)
	ShopTheme.button(_glass, ShopTheme.SEA, pt)
	for style in ["normal", "pressed", "hover", "disabled"]:
		_glass.get_theme_stylebox(style).content_margin_left = 32
		_open.get_theme_stylebox(style).content_margin_right = 20


func _draw_link() -> void:
	var center := Vector2(_open.size.x - 15, floorf(_open.size.y / 2))
	for step in range(-3, 4):
		var pos := center + Vector2(-abs(step) * 2, step * 2)
		_open.draw_rect(Rect2(pos, Vector2(5, 3)), Palette.LIGHT)
