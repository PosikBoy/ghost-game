extends Workshop


# In the trial the tape names its owner instead of displaying the numeric clue.
func _print_tag(_message: String, x: int, y: int, span: int) -> void:
	super._print_tag(tr("game.semyon"), x, y, span)
