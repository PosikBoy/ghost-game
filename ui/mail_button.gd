class_name MailButton
extends ActionButton

var target := ""


func _init() -> void:
	name = "Journal"
	custom_minimum_size = Vector2(48, 48)
	size_flags_horizontal = SIZE_SHRINK_END


func present(state: GameState, large: bool) -> void:
	var nina := state.letter and not state.letter_read
	var semyon := state.radio_letter and not state.radio_letter_read
	var previous_target := target
	target = ""
	if nina and semyon:
		text = tr("return.both")
	elif nina or semyon:
		target = "kitchen" if nina else "workshop"
		text = tr("journal.nina" if nina else "journal.semyon").replace(" ", "\n")
	else:
		text = tr("journal.title")
	if target != previous_target:
		cancel()
	add_theme_font_size_override("font_size", 15 if large else 14)
	var unread := nina or semyon
	if not has_meta("unread") or bool(get_meta("unread")) != unread:
		set_meta("unread", unread)
		Palette.button(
			self,
			Palette.GOLD if unread else Palette.PLUM,
			Palette.NIGHT if unread else Palette.LIGHT
		)
