class_name OnScreen
## A cheap "is this near the screen?" check, so things that draw themselves in code every frame only
## redraw while they can be seen (the phone slowed down when every black hole / ring redrew each frame).

static func near(node: Node2D, margin := 500.0) -> bool:
	var cam := node.get_viewport().get_camera_2d()
	if cam == null:
		return true
	var half := node.get_viewport_rect().size * 0.5 / cam.zoom
	var d := (node.global_position - cam.get_screen_center_position()).abs()
	return d.x < half.x + margin and d.y < half.y + margin
