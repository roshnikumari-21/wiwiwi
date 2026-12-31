extends SceneTree
## The ending of the game (10-10): the ballroom waits in the dark, lights up when she walks in, stays only
## scenery; the thank-you card shows the whole game's stars and yarns; the map after it has no next world.
## Run (own save folder): --headless --fixed-fps 60 --path . --script res://dev/m21_ending_test.gd

var _fails := 0

func _initialize() -> void:
	_go.call_deferred()

func _check(what: String, ok: bool, got = "") -> void:
	print("%s  %s%s" % ["PASS" if ok else "FAIL", what, "" if ok else "  (%s)" % str(got)])
	_fails += int(not ok)

func _go() -> void:
	await process_frame
	var sm = root.get_node("SaveManager")
	sm.set_setting("tour_done", true)
	change_scene_to_file("res://scenes/levels/w10/level_w10_10.tscn")
	for i in 40:
		await physics_frame
	var room = current_scene.find_child("Ballroom1", true, false)
	var cat = get_first_node_in_group("player")
	_check("ballroom: dark at first, ten guests", not room.lit and room._guests.size() == 10, room.lit)
	_check("ballroom: nothing in it can be touched", room.find_children("*", "CollisionObject2D", true, false).is_empty())
	cat.global_position = room.global_position + Vector2(-1100, -5)
	for i in 30:
		await physics_frame
	_check("ballroom: still dark 1100 px before its middle", not room.lit)
	cat.global_position = room.global_position + Vector2(-900, -5)
	for i in 60:
		await physics_frame
	_check("ballroom: the lights go on when she walks in", room.lit and room.modulate.is_equal_approx(Color.WHITE), room.modulate)
	cat.global_position = room.global_position + Vector2(-90, -5)
	var card = current_scene.get_node("Hud/SafeArea/Hud").menu
	for i in 1200:
		if card.find_child("GameYarns", true, false):
			break
		await physics_frame
	var stars = card.find_child("WorldStars", true, false)
	var yarns = card.find_child("GameYarns", true, false)
	_check("thank-you card: stars of the whole game", stars != null and stars.text.ends_with("/ %d" % sm.total_stars().y) and sm.total_stars().y == 300, stars.text if stars else "none")
	_check("thank-you card: yarns of the whole game", yarns != null and yarns.text.ends_with("/ 100"), yarns.text if yarns else "none")
	_check("thank-you card: some still to find", card.find_child("More", true, false).text == "FIND_THE_REST")
	card.map_pressed.emit()
	for i in 240:
		await physics_frame
	var map = current_scene
	_check("then the map, on World 10", map != null and map.scene_file_path.ends_with("level_map.tscn"), map)
	var texts: Array = map.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and "11" in l.text).map(func(l): return l.text)
	_check("no World 11 card", texts.is_empty(), texts)
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
