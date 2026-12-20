class_name FlourPanel
extends VBoxContainer

signal selected(place: String)
signal closed
signal opened
signal biscuit_action(action: String)

var art := FlourArt.new()
var biscuit := BiscuitPanel.new()
var sieve := ActionButton.new()

var _bowl: ActionButton
var _wall: ActionButton


func setup(game: VBoxContainer, panel: VBoxContainer, kitchen: Kitchen) -> void:
	art.mouse_filter = MOUSE_FILTER_IGNORE
	kitchen.add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.resized.connect(_position_sieve)
	sieve.name = "Sieve"
	sieve.self_modulate.a = 0.0
	sieve.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	kitchen.add_child(sieve)
	_position_sieve()
	sieve.confirmed.connect(opened.emit)
	biscuit.hide()
	game.add_child(biscuit)
	game.move_child(biscuit, panel.get_index())
	biscuit.leave.connect(biscuit_action.emit.bind("leave"))
	biscuit.take.connect(biscuit_action.emit.bind("take"))
	biscuit.restart.connect(biscuit_action.emit.bind("again"))
	hide()
	game.add_child(self)


func _position_sieve() -> void:
	var area := art.sieve_rect()
	sieve.size = area.size
	sieve.position = area.position


func _ready() -> void:
	var locations := HBoxContainer.new()
	add_child(locations)
	_bowl = Palette.action(
		locations, "FlourBowl", "flour.bowl", selected.emit.bind("bowl"), Palette.MINT
	)
	_wall = Palette.action(
		locations, "FlourWall", "flour.wall", selected.emit.bind("wall"), Palette.GOLD
	)
	Palette.action(self, "FlourCancel", "flour.cancel", closed.emit)


func can_show_biscuit(trail: FlourTrail) -> bool:
	return art.visible and not visible and trail.prints == FlourTrail.MAX_PRINTS


func present(place: String) -> void:
	_bowl.disabled = place == "bowl"
	_wall.disabled = place == "wall"
