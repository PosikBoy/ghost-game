extends RefCounted


func test_wrong_input_undo_clear_and_no_item_reuse(_tree: SceneTree) -> bool:
	var route := TeaRoute.new()
	if route.choose("relay") or route.choose("spoon") or route.submit():
		return false
	if route.rejected != "spoon" or route.signal_id() != "light" or route.hint() != "":
		return false
	route.choose("spoon")
	if route.hint() != "photo" or not route.choose("photo") or route.choose("photo"):
		return false
	if route.hint() != "spoon" or not route.choose("spoon") or not route.can_submit():
		return false
	route.undo()
	if route.signal_id() != "radio" or route.can_submit():
		return false
	route.clear()
	return route.draft.is_empty() and route.signal_id() == "light" and route.stage == 0


func test_quiet_route_blocks_knocking_even_with_radio_output(_tree: SceneTree) -> bool:
	var route := TeaRoute.new()
	route.reveal()
	if not route.submit() or route.submit() or route.stage != 1:
		return false
	for attempt in 2:
		if not route.choose("relay") or not route.noisy() or not route.choose("mic"):
			return false
		if route.signal_id() != "radio" or route.can_submit() or route.submit():
			return false
		if route.stage != 1 or route.hint() != ("clear" if attempt else ""):
			return false
		route.clear()
	return (
		route.hint() == "photo"
		and route.choose("photo")
		and route.signal_id() == "radio"
		and not route.noisy()
		and route.submit()
		and route.stage == 2
	)


func test_preview_and_replay_leave_first_destination_unchanged(_tree: SceneTree) -> bool:
	for place in ["kitchen", "workshop"]:
		var route := TeaRoute.new()
		for step in 2:
			route.reveal()
			if not route.destination.is_empty() or not route.submit():
				return false
		if not _visit(route, place):
			return false
		var original := route.snapshot()
		var alternate := route.replay()
		if not _visit(alternate, "workshop" if place == "kitchen" else "kitchen"):
			return false
		route.reveal()
		if not alternate.rehearsal or route.snapshot() != original or route.submit():
			return false
	return true


func _visit(route: TeaRoute, place: String) -> bool:
	if not route.preview().is_empty() or route.stage != 2:
		return false
	if place == "kitchen":
		route.choose("photo")
		route.choose("spoon")
	else:
		route.choose("relay")
	return (
		route.preview() == place
		and route.destination.is_empty()
		and route.submit()
		and route.destination == place
		and route.stage == 3
	)


func test_json_drafts_resume_on_each_step(_tree: SceneTree) -> bool:
	var route := TeaRoute.new()
	for id in ["photo", "relay", "photo"]:
		if not route.choose(id):
			return false
		route = _reload(route)
		if route == null:
			return false
		route.reveal()
		if not route.submit():
			return false
	return _reload(route) != null and route.destination == "workshop"


func _reload(route: TeaRoute) -> TeaRoute:
	var data: Variant = JSON.parse_string(JSON.stringify(route.snapshot()))
	var restored := TeaRoute.new()
	if not restored.valid_snapshot(data, true) or restored.valid_snapshot(data, false):
		return null
	restored.apply_snapshot(data)
	return restored if restored.snapshot() == route.snapshot() else null


func test_intro_survives_reload_and_accepts_older_drafts(_tree: SceneTree) -> bool:
	var route := TeaRoute.new()
	if (
		not route.begin_call()
		or route.begin_call()
		or route.valid_snapshot(route.snapshot(), false)
	):
		return false
	var restored := _reload(route)
	if restored == null or restored.begin_call():
		return false
	var old := route.snapshot()
	old.erase("introduced")
	old.draft = ["photo"]
	if not route.valid_snapshot(old, true):
		return false
	route.apply_snapshot(old)
	return not route.begin_call() and route.signal_id() == "radio"


func test_reject_inconsistent_routes_and_locked_progress(_tree: SceneTree) -> bool:
	var route := TeaRoute.new()
	if not route.valid_snapshot({}, false) or not route.valid_snapshot(route.snapshot(), false):
		return false
	for bad: Variant in [
		[],
		{"introduced": 1},
		{"stage": -1},
		{"stage": 1.5},
		{"stage": 4},
		{"stage": 3},
		{"stage": 3, "destination": "attic"},
		{"stage": 2, "destination": "kitchen"},
		{"stage": 3, "destination": "workshop", "draft": ["photo"]},
		{"draft": ["photo", "photo"]},
		{"draft": ["spoon"]},
		{"draft": ["relay"]},
		{"draft": [null]},
		{"draft": "photo"},
		{"mistakes": true},
		{"rejected": "photo", "mistakes": 1},
	]:
		if route.valid_snapshot(bad, true):
			printerr("Unexpected tea save accepted ", bad)
			return false
	route.choose("spoon")
	return not route.valid_snapshot(route.snapshot(), false) and _reload(route) != null
