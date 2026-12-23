extends SceneTree
## The kitten's home tour and her how-to-play hints in level 1-1.
## Run: godot --headless --path . --script res://dev/m8_guide_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.save_path = "user://guide_test.json"
	save.settings_path = "user://guide_test.cfg"
	save.load_settings()
	save.reset_progress()

	# First launch: the tour starts by itself.
	change_scene_to_file("res://ui/screens/main_menu.tscn")
	await _frames(10)
	var tour = current_scene.get_node_or_null("Tour")
	_check("first launch: the tour starts", tour != null, "")
	_check("tour: Skip button and the bubble", tour.find_child("Skip", true, false) != null and tour.find_child("Bubble", true, false) != null, "")
	_check("tour: the screen behind can't be tapped (dimmed)", tour.get_child(0).mouse_filter == Control.MOUSE_FILTER_STOP, "")
	for i in 7:
		tour.next_step()
		await _frames(2)
	await _frames(2)
	_check("after the last step: tour closed and remembered", current_scene.get_node_or_null("Tour") == null and save.get_setting("tour_done"), "")

	# Second launch: no tour.
	change_scene_to_file("res://ui/screens/main_menu.tscn")
	await _frames(10)
	_check("second launch: no tour", current_scene.get_node_or_null("Tour") == null, "")

	# Settings -> How to play: the tour again; Skip closes it.
	current_scene.menu.show_settings()
	await _frames(2)
	var how = current_scene.menu.find_child("SET_HOW_TO_PLAY", true, false)
	_check("Settings has 'How to play' on the home page", how != null, "")
	how.pressed.emit()
	await _frames(5)
	tour = current_scene.get_node_or_null("Tour")
	_check("How to play: the tour starts again, settings closed", tour != null and not current_scene.menu.visible, "")
	_check("How to play: the 1-1 hints will show again", not save.get_setting("hints_done"), "")
	tour.find_child("Skip", true, false).pressed.emit()
	await _frames(3)
	_check("Skip ends the tour", current_scene.get_node_or_null("Tour") == null, "")

	# Level 1-1: hints at the right spots, never blocking.
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	await _frames(10)
	var level = current_scene
	var hints = level.get_node_or_null("Hints")
	_check("1-1: the kitten's hints are on", hints != null, "")
	await _frames(5)
	var text = hints.find_child("Text", true, false)
	_check("1-1 start: 'walk' hint", text != null and text.text.contains("alk"), text.text if text else "none")
	_check("hints never block touches", hints.find_child("Bubble", true, false).mouse_filter == Control.MOUSE_FILTER_IGNORE, "")
	level.player.global_position.x = 2100
	await _frames(5)
	_check("near the milk: 'milk' hint", text.text.to_lower().contains("milk"), text.text)
	root.get_node("Events").level_completed.emit(3, 16, 16, true)
	await _frames(3)
	_check("finishing 1-1 remembers the hints", save.get_setting("hints_done"), "")
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	await _frames(10)
	_check("1-1 again: no hints", current_scene.get_node_or_null("Hints") == null, "")
	save.set_setting("hints_done", false)
	change_scene_to_file("res://scenes/levels/w1/level_w1_02.tscn")
	await _frames(10)
	_check("1-2: no hints (only 1-1 has them)", current_scene.get_node_or_null("Hints") == null, "")

	# Later worlds: the first time each new thing comes on screen, the kitten names it (once ever).
	save.set_setting("seen_hints", [])
	change_scene_to_file("res://scenes/levels/w4/level_w4_01.tscn")
	await _frames(10)
	level = current_scene
	var keys: Array = level._firsts.map(func(f): return f[1])
	_check("4-1 knows its new things (ice; the gift box at the start was already explained)", "FIRST_ICE" in keys and "FIRST_CRATE" in save.get_setting("seen_hints"), [keys, save.get_setting("seen_hints")])
	var ice_node: Node2D
	for f in level._firsts:
		if f[1] == "FIRST_ICE":
			ice_node = f[0]
	level._last_first = -100.0   # the 6 s wait after the box hint has passed
	level.player.global_position = Vector2(ice_node.global_position.x - 500, level.player.global_position.y)
	await create_timer(0.4).timeout
	var hint_text = level.get_node("Hints").find_child("Text", true, false)
	_check("near the first ice: the 'ice is slippery' hint", hint_text.text.to_lower().contains("slippery"), hint_text.text)
	_check("ice remembered as seen", "FIRST_ICE" in save.get_setting("seen_hints"), save.get_setting("seen_hints"))
	_check("never two hints at once (the next waits a few seconds)", level._last_first > 0.0, "")
	change_scene_to_file("res://scenes/levels/w4/level_w4_02.tscn")
	await _frames(10)
	keys = current_scene._firsts.map(func(f): return f[1])
	_check("next level: ice isn't explained again", "FIRST_ICE" not in keys, keys)
	change_scene_to_file("res://scenes/levels/w5/level_w5_01.tscn")
	await _frames(10)
	keys = current_scene._firsts.map(func(f): return f[1])
	_check("5-1: quicksand / mole / coconut are new there", keys.any(func(k): return k in ["FIRST_QUICKSAND", "FIRST_MOLE", "FIRST_FALL_COCONUT"]), keys)
	change_scene_to_file("res://ui/screens/main_menu.tscn")
	await _frames(10)
	if current_scene.has_node("Tour"):
		current_scene.get_node("Tour")._end()
		await _frames(2)
	current_scene.menu.show_settings()
	await _frames(2)
	current_scene.menu.find_child("SET_HOW_TO_PLAY", true, false).pressed.emit()
	await _frames(3)
	_check("How to play clears the seen list too", save.get_setting("seen_hints").is_empty(), save.get_setting("seen_hints"))

	for f in ["user://guide_test.json", "user://guide_test.json.bak", "user://guide_test.cfg"]:
		DirAccess.remove_absolute(f)
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
