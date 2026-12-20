class_name SafeArea
extends RefCounted


static func apply(root: MarginContainer) -> void:
	var insets := Vector4i(0, 0, 0, 0)
	if OS.has_feature("mobile") and root.is_inside_tree():
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		var scale_factor := root.size / Vector2(screen)
		insets = Vector4i(
			ceili(safe.position.x * scale_factor.x),
			ceili(safe.position.y * scale_factor.y),
			ceili((screen.x - safe.end.x) * scale_factor.x),
			ceili((screen.y - safe.end.y) * scale_factor.y)
		)
	for i in 4:
		root.add_theme_constant_override(
			"margin_" + ["left", "top", "right", "bottom"][i], insets[i] + (16 if i == 3 else 10)
		)
