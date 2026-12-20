extends RefCounted

const Model := preload("res://tests/playtests/route_model.gd")


func test_three_choices_at_each_boundary(_tree: SceneTree) -> bool:
	for i in 3:
		var model := Model.new(i == 2)
		model.toggle()
		var state := model.state
		if i == 1:
			state.assign_echo("kitchen")
		if state.fear != 0 or state.kitchen_base() != 5 or state.workshop_base() != 4:
			return false
		var previous := 0
		for sec: int in [19, 20, 30, 49, 50, 60]:
			model.clock.pause(previous * 1000)
			model.resume(sec * 1000)
			previous = sec
			var rate := 11.0 if i == 0 else 11.5
			var expected := rate * sec - (minf(sec, 20) * 0.5 if i == 2 else 0.0)
			var nina := i == 1 or (i == 2 and sec >= 20)
			if (
				state.fear != expected
				or state.income() != (11.5 if nina else 11.0)
				or state.echo != ("kitchen" if nina else "workshop")
				or state.radio_letter != (i != 1 and sec >= 20)
				or state.letter != ((i == 1 and sec >= 30) or (i == 2 and sec >= 50))
				or model.pending != (i == 2 and sec < 20)
			):
				return false
	return true


func test_return_once_or_many_times(_tree: SceneTree) -> bool:
	var once := Model.new(true)
	once.language = "ru"
	once.toggle()
	once.clock.pause(100)
	var split := Model.new(true)
	if not split.restore(once.snapshot(200)):
		return false
	once.resume(60100)
	for ms: int in [19000, 19999, 20000, 49000, 49999, 50000, 60000]:
		split.resume(100 + ms)
		split.clock.pause(100 + ms)
		var checkpoint := split.snapshot(0)
		if not split.restore(checkpoint):
			return false
	split.resume(100)
	split.clock.pause(100)
	split.resume(60100)
	split.resume(90100)
	split.toggle()
	return (
		not split.pending
		and once.state.fear == 680
		and once.state.radio_letter_at_ms == 1770000
		and once.state.letter_at_ms == 1800000
		and once.state.snapshot() == split.state.snapshot()
	)


func test_isolated_variant_and_invalid_save(_tree: SceneTree) -> bool:
	var trial := Model.new(true)
	trial.language = "en"
	trial.toggle()
	var data := trial.snapshot(1000)
	var other := Model.new(false)
	if other.restore(data) or trial.restore(null):
		return false
	data.state.echo = "kitchen"
	if trial.restore(data):
		return false
	trial.clock.pause(1000)
	trial.resume(1000 + 10 * 3600000)
	return trial.state.fear == 331190 and not trial.pending
