class_name BiscuitPanel
extends HBoxContainer

signal leave
signal take
signal restart

var _message := Label.new()
var _leave: ActionButton
var _take: ActionButton
var _again: ActionButton


func _ready() -> void:
	# Leave and take occupy opposite sides so a second tap cannot undo the first.
	_leave = Palette.action(self, "LeaveBiscuit", "flour.leave", leave.emit, Palette.GOLD)
	_leave.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size_flags_horizontal = SIZE_EXPAND_FILL
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_message)
	_take = Palette.action(self, "TakeBiscuit", "flour.take", take.emit)
	_again = Palette.action(self, "FlourAgain", "flour.again", restart.emit, Palette.MINT)


func present(trail: FlourTrail, can_save: bool) -> void:
	_leave.visible = trail.biscuit.is_empty() and can_save
	_take.visible = trail.biscuit == "waiting"
	_again.visible = trail.biscuit == "answered"
	if not can_save and not _again.visible:
		_message.text = tr("flour.unsaved")
	elif _take.visible:
		_message.text = tr("flour.wait")
	elif _again.visible:
		_message.text = tr("flour.crumbs" if trail.place == "bowl" else "flour.hand")
	else:
		_message.text = tr("flour.paws" if trail.place == "bowl" else "flour.boots")
