class_name SaveWarning
extends VBoxContainer

signal retry
signal temporary
signal dismissed

const STATUS_TEXT := {
	Profile.Status.NEWER: "recovery.newer",
	Profile.Status.LOAD_FAILED: "recovery.failed",
	Profile.Status.TEMPORARY: "recovery.temporary",
	Profile.Status.RESTORED: "recovery.restored",
	Profile.Status.WRITE_FAILED: "recovery.write",
	Profile.Status.UNSAVED: "recovery.unsaved",
}

var _rate: Label
var _status := Label.new()
var _message := Label.new()
var _detail := Label.new()
var _retry: Button
var _temporary: Button
var _dismiss: Button


func setup(rate: Label) -> void:
	hide()
	_rate = rate
	_status.name = "ProfileStatus"
	_status.add_theme_color_override("font_color", Palette.GOLD)
	_status.add_theme_font_size_override("font_size", 15)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rate.add_child(_status)
	_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	name = "SaveWarning"
	alignment = BoxContainer.ALIGNMENT_CENTER
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Palette.box(Palette.SURFACE, 18, 16))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	_message.name = "SaveMessage"
	_message.theme_type_variation = "Title"
	_message.add_theme_color_override("font_color", Palette.GOLD)
	_detail.name = "SaveDetail"
	for label: Label in [_message, _detail]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
	_retry = Palette.action(column, "RetrySave", "", retry.emit, Palette.MINT)
	_temporary = Palette.action(
		column, "PlayTemporary", "recovery.play", temporary.emit, Palette.PLUM
	)
	_dismiss = Palette.action(column, "CloseWarning", "", dismissed.emit, Palette.PLUM)


func present(session: Profile, settings_error: String) -> void:
	_status.visible = (
		session.status
		in [Profile.Status.TEMPORARY, Profile.Status.RESTORED, Profile.Status.UNSAVED]
	)
	_status.text = tr(STATUS_TEXT[session.status]) if _status.visible else ""
	_rate.custom_minimum_size.x = _status.get_combined_minimum_size().x if _status.visible else 0
	_rate.size_flags_vertical = SIZE_FILL if _status.visible else SIZE_SHRINK_CENTER
	var writing := session.status == Profile.Status.WRITE_FAILED
	visible = session.blocked or writing or not settings_error.is_empty()
	if not visible:
		return
	_retry.visible = session.blocked or writing
	_temporary.visible = session.blocked
	_dismiss.visible = not session.blocked
	_message.text = tr(STATUS_TEXT[session.status] if _retry.visible else settings_error)
	_retry.text = tr("recovery.reload" if session.blocked else "recovery.retry")
	_dismiss.text = tr("recovery.continue" if writing else "game.close")
	_detail.text = tr("recovery.explain" if session.blocked else "recovery.in_memory")
	_detail.visible = _retry.visible
