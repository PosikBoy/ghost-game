class_name AlarmPanel
extends VBoxContainer

signal changed
signal closed

var puzzle: AlarmCase
var _title := Label.new()
var _clock := AlarmClock.new()
var _tag := Label.new()
var _inscription := Label.new()
var _witness := Label.new()
var _feedback := Label.new()
var _versions: Dictionary[String, ActionButton] = {}
var _hint: ActionButton
var _close: ActionButton


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_label(self, _title, "AlarmTitle")
	_title.theme_type_variation = "Title"
	var board := VBoxContainer.new()
	board.add_theme_constant_override("separation", 0)
	board.size_flags_vertical = SIZE_EXPAND_FILL
	board.size_flags_stretch_ratio = 3.2
	add_child(board)
	_clock.name = "AlarmClock"
	_clock.clip_contents = true
	_clock.custom_minimum_size.y = 96
	_clock.size_flags_vertical = SIZE_EXPAND_FILL
	board.add_child(_clock)
	_label(board, _tag, "AlarmTag")
	_label(board, _inscription, "AlarmInscription")
	for plaque in [_tag, _inscription]:
		plaque.add_theme_stylebox_override("normal", Palette.box(Palette.GOLD, 0, 1))
		plaque.add_theme_color_override("font_color", Palette.NIGHT)
	_label(self, _witness, "AlarmWitness")
	_label(self, _feedback, "AlarmFeedback")
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line in [_witness, _feedback]:
		line.size_flags_vertical = SIZE_EXPAND_FILL
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for id: String in AlarmCase.VERSIONS:
		var button := Palette.action(self, "Alarm" + id.capitalize(), "", _check.bind(id))
		button.size_flags_vertical = SIZE_EXPAND_FILL
		_versions[id] = button
	var row := HBoxContainer.new()
	add_child(row)
	_close = Palette.action(row, "AlarmClose", "", closed.emit)
	_hint = Palette.action(row, "AlarmHint", "", _show_hint)
	ActionButton.limit_panel_to_one_press(self)
	resized.connect(_fit_route)


func _label(parent: Container, label: Label, id: String) -> void:
	label.name = id
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)


func _check(id: String) -> void:
	puzzle.try_version(id)
	changed.emit()


func _show_hint() -> void:
	puzzle.hint()
	changed.emit()


func present() -> void:
	_title.text = tr("alarm.title")
	_witness.text = tr("alarm.witness")
	_clock.present(puzzle.version)
	_tag.text = tr("alarm.tag")
	_tag.visible = not puzzle.solved
	_inscription.text = tr("alarm.inscription")
	_inscription.visible = puzzle.solved
	_close.text = tr("alarm.close")
	_hint.text = tr("alarm.hint")
	var key := "alarm.ask" if puzzle.version == "" else "alarm.break." + puzzle.version
	_feedback.text = tr("alarm.help" if puzzle.hinted else key)
	var correct := puzzle.version == "spoon" and not puzzle.hinted
	_feedback.add_theme_color_override("font_color", Palette.MINT if correct else Palette.GOLD)
	for id in _versions:
		var item := _versions[id]
		var selected := puzzle.version == id
		var suggest := id == "spoon" and (puzzle.hinted or puzzle.mistakes == 2)
		if id != "spoon":
			item.text = tr("alarm." + id)
		var fill := Palette.PLUM
		if selected:
			fill = Palette.MINT if id == "spoon" else Palette.CORAL
		elif suggest:
			fill = Palette.GOLD
		if item.get_meta("fill", Color.TRANSPARENT) != fill:
			item.set_meta("fill", fill)
			Palette.button(item, fill, Palette.LIGHT if fill == Palette.PLUM else Palette.NIGHT)
	_fit_route()


func _fit_route() -> void:
	var item := _versions["spoon"]
	var split := tr("alarm.spoon")
	var full := split.replace("\n", " ")
	var font := item.get_theme_font("font")
	var font_size := item.get_theme_font_size("font_size")
	var width := font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	item.text = full if width + 12 <= size.x else split
