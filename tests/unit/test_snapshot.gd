extends RefCounted

const Snapshot := preload("res://tests/screenshots/snapshot.gd")


func test_equal_frames(_tree: SceneTree) -> bool:
	return Snapshot.matches(_frame(3, 2), _frame(3, 2))


func test_different_dimensions_same_bytes(_tree: SceneTree) -> bool:
	return not Snapshot.matches(_frame(3, 2), _frame(2, 3))


func test_single_changed_pixel(_tree: SceneTree) -> bool:
	var expected := _frame(2, 2)
	var actual := _frame(2, 2)
	actual.set_pixel(1, 0, Color(0, 0, 0, 0))
	var mask := Snapshot.difference(expected, actual)
	return (
		not Snapshot.matches(expected, actual)
		and mask.get_pixel(1, 0) == Color.MAGENTA
		and mask.get_pixel(0, 0) == Color.BLACK
	)


func _frame(width: int, height: int) -> Image:
	var frame := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	frame.fill(Color.BLACK)
	return frame
