extends SceneTree
## World 10 (Spooky Manor) pieces, in the look-test levels dev/garden_demo.tscn (outdoors) and
## dev/manor_demo.tscn (indoors), built by tools/levels/build_world10.py demo.
## The look: each has its own background, World 10's music, its own ground kit; green pumpkin soup in the
## pits (falling in costs a heart); the thorny vines hurt; nothing from World 6 (no bats, no dark).
## Run: godot --headless --path . --fixed-fps 60 --script res://dev/m18_manor_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://manor_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	var hurts := [0]
	var soups := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	root.get_node("Events").player_fell_in_water.connect(func(): soups[0] += 1)
	for look in [["garden", "GardenBackground"], ["manor", "ManorBackground"]]:
		var t: String = look[0]
		change_scene_to_file("res://dev/%s_demo.tscn" % t)
		for i in 10:
			await process_frame
		var level = current_scene
		var cat = level.player
		root.get_node("GameState").hearts = 9
		_check(t + ": its own theme", level.theme == t, level.theme)
		var bg: String = level.get_node("Background").get_child(1).texture.resource_path
		_check(t + ": its own background", bg.contains("/backgrounds/%s/" % t), bg)
		_check(t + ": World 10's music", level.THEMES[t].music == "mus_world10" and ResourceLoader.exists("res://assets/audio/music/mus_world10.ogg"), level.THEMES[t].music)
		var wrong: Array = level.get_node("Terrain").get_children().filter(func(b): return b.theme != t)
		_check(t + ": every ground piece in its look", wrong.is_empty(), wrong)
		_check(t + ": full milk at the start", cat.energy > 0.97, cat.energy)
		var soup
		var vines
		var other := []
		for o in level.get_node("Objects").get_children():
			var f: String = o.scene_file_path
			if f.ends_with("water.tscn") and soup == null:
				soup = o
			elif f.ends_with("spikes.tscn") and vines == null:
				vines = o
			elif f.ends_with("slime.tscn"):
				o.process_mode = Node.PROCESS_MODE_DISABLED
				o.position.y += 5000.0
			for no in ["bat", "dark_zone", "firefly", "moonbeam", "hedgehog"]:
				if f.get_file().begins_with(no):
					other.append(f)
		_check(t + ": nothing of World 6's", other.is_empty(), other)
		_check(t + ": the spikes are thorny vines", vines.look == "vines", vines.look)
		await create_timer(2.5).timeout   # (just after appearing she is protected)
		var h0: int = hurts[0]
		await _place(cat, vines.global_position + Vector2(0, -10))
		_check(t + ": the vines hurt", hurts[0] == h0 + 1, hurts[0] - h0)
		await create_timer(2.5).timeout
		var s0: int = soups[0]
		await _place(cat, soup.global_position + Vector2(soup.width * 0.5, 0))
		await _frames(30)
		_check(t + ": falling in the soup costs a heart", soups[0] == s0 + 1, soups[0] - s0)
		await create_timer(2.0).timeout
	DirAccess.remove_absolute("user://manor_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _place(cat, at: Vector2) -> void:
	cat.global_position = at
	cat.velocity = Vector2.ZERO
	cat.reset_physics_interpolation()
	await _frames(12)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(what: String, ok: bool, got) -> void:
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok else "  (got %s)" % str(got)))
	if not ok:
		_fails += 1
