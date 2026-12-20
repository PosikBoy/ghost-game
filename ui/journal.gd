class_name Journal
extends VBoxContainer

signal closed
signal case_changed
signal read_letter(room: String)

const INK := Palette.PLUM
const STAMP := Color("#913c54")

var player := AlbumAudio.new()
var call_marker_key := ""
var _state: GameState
var _room := ""
var _scroll := ScrollContainer.new()
var _index := VBoxContainer.new()
var _page := PanelContainer.new()
var _author := Label.new()
var _stamp := Label.new()
var _body := Label.new()
var _clues := VBoxContainer.new()
var _window := Label.new()
var _tape := Label.new()
var _empty := Label.new()
var _nina: ActionButton
var _semyon: ActionButton
var _contents: ActionButton
var _back: ActionButton
var _replay: ActionButton
var _bells: ActionButton
var _alarm: ActionButton
var _reduced := false
var _album: ActionButton
var _rewire := false
var _request: ActionButton
var _board: ActionButton
var _activity: VBoxContainer
var _update_activity: Callable
var _heading := HBoxContainer.new()


func _init() -> void:
	name = "JournalView"
	hide()


func _ready() -> void:
	add_child(player)
	visibility_changed.connect(_silence)
	size_flags_vertical = SIZE_EXPAND_FILL
	var heading := _heading
	add_child(heading)
	var title := Label.new()
	title.text = "journal.title"
	title.theme_type_variation = "Title"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(title)
	var address := Label.new()
	address.text = "game.address"
	address.add_theme_color_override("font_color", Palette.LILAC)
	heading.add_child(address)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(_scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(pages)
	pages.add_child(_index)
	_nina = _post("NinaLetter", "kitchen")
	_semyon = _post("SemyonLetter", "workshop")
	_replay = Palette.action(_index, "TeaReplay", "tea.replay", _try_route, Palette.MINT)
	_bells = Palette.action(_index, "Bells", "bells.title", _open_bells, Palette.GOLD)
	_alarm = Palette.action(_index, "Alarm", "alarm.title", _open_alarm, Palette.GOLD)
	_request = Palette.action(_index, "Rewire", "rewire.join", _open_rewire, Palette.GOLD)
	_board = Palette.action(_index, "Switchboard", "journal.switch", _open_board, Palette.MINT)
	_album = Palette.action(_index, "Album", "album.title", _open_album, Palette.MINT)
	for other: ActionButton in [_bells, _alarm, _board, _album]:
		_request.exclude_simultaneous_presses_with(other)
	_album.exclude_simultaneous_presses_with(_board)
	_album.exclude_simultaneous_presses_with(_alarm)
	_album.exclude_simultaneous_presses_with(_bells)
	_bells.exclude_simultaneous_presses_with(_alarm)
	_board.exclude_simultaneous_presses_with(_alarm)
	_board.exclude_simultaneous_presses_with(_bells)
	var logbook := PanelContainer.new()
	_index.add_child(logbook)
	_paper(logbook, _clues)
	_text(_clues, _empty, "EmptyLog", INK)
	_text(_clues, _window, "WindowClue", INK)
	_text(_clues, _tape, "RadioClue", INK)
	pages.add_child(_page)
	var note := VBoxContainer.new()
	_paper(_page, note)
	_text(note, _author, "LetterAuthor", STAMP)
	_author.theme_type_variation = "Title"
	_text(note, _stamp, "LetterStamp", INK)
	_text(note, _body, "LetterBody", Palette.NIGHT)
	_body.add_theme_constant_override("line_spacing", 4)
	_contents = Palette.action(self, "JournalIndex", "journal.index", index_page)
	_back = Palette.action(self, "JournalBack", "", closed.emit, Palette.GOLD)
	index_page()


func _paper(panel: PanelContainer, column: VBoxContainer) -> void:
	panel.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, 8, 16))
	panel.add_child(column)
	var seam := Control.new()
	seam.custom_minimum_size.y = 5
	seam.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(seam)
	seam.draw.connect(_perforate.bind(seam))


func _perforate(seam: Control) -> void:
	for x in range(0, floori(seam.size.x) - 5, 12):
		seam.draw_rect(Rect2(x, 0, 5, 5), Color("#ce9376"))


func _text(parent: Container, label: Label, id: String, ink: Color) -> void:
	label.name = id
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)


func _post(id: String, room: String) -> ActionButton:
	var item := Palette.action(_index, id, "", open_letter.bind(room))
	item.custom_minimum_size.y = 68
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.draw.connect(_envelope.bind(item))
	return item


func _envelope(item: Button) -> void:
	var pos := Vector2(12, floorf(item.size.y * 0.5) - 11)
	item.draw_rect(Rect2(pos, Vector2(34, 24)), Palette.NIGHT)
	item.draw_rect(Rect2(pos + Vector2(2, 2), Vector2(30, 20)), Palette.PAPER)
	for i in 7:
		item.draw_rect(Rect2(pos + Vector2(3 + 2 * i, 3 + i), Vector2(2, 3)), INK)
		item.draw_rect(Rect2(pos + Vector2(29 - 2 * i, 3 + i), Vector2(2, 3)), INK)
	if not item.disabled:
		item.draw_rect(Rect2(pos + Vector2(13, 10), Vector2(8, 8)), STAMP)
		item.draw_rect(Rect2(pos + Vector2(14, 11), Vector2(6, 4)), Palette.CORAL)


func open_book(state: GameState, target: String, reduced: bool) -> void:
	index_page()
	present(state, reduced)
	if not target.is_empty():
		open_letter(target)


func _silence() -> void:
	if not is_visible_in_tree():
		player.stop()


func present(state: GameState, reduced := false) -> void:
	_reduced = reduced
	_album.visible = state.radio_solved
	_state = state
	_replay.visible = not state.tea.destination.is_empty()
	if _replay.visible:
		_replay.text = tr("tea.place." + state.tea.destination) + "\n" + tr("tea.replay")
	_bells.visible = _replay.visible
	_alarm.visible = _replay.visible
	_board.visible = _replay.visible
	_request.visible = _rewire and _replay.visible and state.board.can_rewire()
	_bells.text = tr("bells.title" if state.doors.first.is_empty() else "bells.switch")
	_alarm.text = ("✓  " if state.alarm.solved else "") + tr("alarm.title")
	if _activity:
		if _activity is AlbumPanel:
			_activity.reduced = reduced
		_update_activity.call()
	_present_post(_nina, "journal.nina", state.letter, state.letter_read, state.letter_at_ms)
	_present_post(
		_semyon,
		"journal.semyon",
		state.radio_letter,
		state.radio_letter_read,
		state.radio_letter_at_ms
	)
	_window.visible = state.solved
	_tape.visible = state.radio_solved
	_empty.visible = not state.solved
	_empty.text = tr("journal.empty")
	_window.text = tr("knock.stamp") + "\n" + tr("knock.clue")
	_tape.text = tr("radio.stamp") + "\n" + tr("radio.clue")
	_back.text = tr("game.close")
	if state.answering:
		_back.text = tr("journal.back_nina" if state.room == "kitchen" else "journal.back_semyon")
	if _room != "":
		var nina := _room == "kitchen"
		_author.text = tr("game.nina" if nina else "game.semyon")
		_stamp.text = _when(state.letter_at_ms if nina else state.radio_letter_at_ms)
		_body.text = tr("game.letter_line" if nina else "journal.radio_letter")


func _when(ms: int) -> String:
	var seconds := floori(ms / 1000.0)
	var time := (
		"%02d:%02d:%02d" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]
	)
	return tr("journal.echo") % time


func _present_post(
	item: ActionButton, sender: String, delivered: bool, read: bool, ms: int
) -> void:
	item.disabled = not delivered
	var summary := tr("journal.read" if read else "journal.new")
	item.text = (
		tr(sender) + " · " + summary + "\n" + _when(ms)
		if delivered
		else tr(sender) + "\n" + tr("journal.wait")
	)
	var unread := delivered and not read
	if item.get_meta("unread", -1) == int(unread):
		return
	item.set_meta("unread", int(unread))
	Palette.button(
		item, Palette.MINT if unread else Palette.PLUM, Palette.NIGHT if unread else Palette.PAPER
	)
	for style in ["normal", "hover", "pressed", "disabled"]:
		item.get_theme_stylebox(style).content_margin_left = 56


func open_letter(room: String) -> void:
	_end_activity()
	if not _state:
		return
	var nina := room == "kitchen"
	if not ((nina and _state.letter) or (room == "workshop" and _state.radio_letter)):
		return
	_room = room
	_index.hide()
	_page.show()
	_contents.show()
	_scroll.scroll_vertical = 0
	if not (_state.letter_read if nina else _state.radio_letter_read):
		read_letter.emit(room)
	present(_state, _reduced)


func index_page() -> void:
	_end_activity()
	_room = ""
	_page.hide()
	_contents.hide()
	_index.show()
	_scroll.scroll_vertical = 0


func _try_route() -> void:
	if not _available():
		return
	var trial := TeaPanel.new()
	trial.route = _state.tea.replay()
	trial.closed.connect(_end_activity)
	trial.changed.connect(trial.present.bind(false))
	_show_activity(trial, trial.present.bind(false))


func _open_album() -> void:
	if _activity or not _index.is_visible_in_tree() or not _state.radio_solved:
		return
	var panel := AlbumPanel.new()
	panel.album = _state.album
	panel.destination = _state.tea.destination
	panel.available = _state.recording_scenes
	panel.reduced = _reduced
	panel.closed.connect(_end_activity)
	panel.changed.connect(case_changed.emit)
	panel.listen.connect(player.listen)
	_show_activity(panel, panel.present)


func set_rewire(state: GameState, enabled: bool) -> void:
	_rewire = enabled
	if _activity is SwitchboardPanel:
		_activity.allow_rewire = enabled
	if not enabled and state.board.current == Switchboard.REWIRE:
		state.board.original()
		case_changed.emit()


func _open_rewire() -> void:
	if not _available() or not _rewire or not _state.board.can_rewire():
		return
	_state.board.rewire()
	case_changed.emit()
	_open_board()


func _open_board() -> void:
	if not _available():
		return
	var panel := SwitchboardPanel.new()
	panel.board = _state.board
	panel.allow_rewire = _rewire
	panel.home.connect(closed.emit)
	panel.closed.connect(_end_activity)
	panel.changed.connect(case_changed.emit)
	_show_activity(panel, panel.present)


func _open_bells() -> void:
	if not _available():
		return
	var panel := DoorPanel.new()
	panel.pair = _state.doors
	panel.active_marker_key = call_marker_key
	panel.closed.connect(_end_activity)
	panel.changed.connect(case_changed.emit)
	_show_activity(panel, panel.present)


func _open_alarm() -> void:
	if not _available():
		return
	var panel := AlarmPanel.new()
	panel.puzzle = _state.alarm
	panel.closed.connect(_end_activity)
	panel.changed.connect(case_changed.emit)
	_show_activity(panel, panel.present)


func _available() -> bool:
	return not _activity and _index.is_visible_in_tree() and not _state.tea.destination.is_empty()


func _show_activity(panel: VBoxContainer, update: Callable) -> void:
	_activity = panel
	_update_activity = update
	_heading.hide()
	_scroll.hide()
	_back.hide()
	add_child(panel)
	update.call()


func _end_activity() -> void:
	if _activity:
		player.stop()
		_activity.hide()
		_activity.queue_free()
		_activity = null
		_update_activity = Callable()
		_heading.show()
		_scroll.show()
		_back.show()
