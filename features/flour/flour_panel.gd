class_name FlourPanel
extends VBoxContainer

signal selected(place: String)
signal closed

var _bowl: ActionButton
var _wall: ActionButton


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


func present(place: String) -> void:
	_bowl.disabled = place == "bowl"
	_wall.disabled = place == "wall"
