extends SceneTree
## World 8 (Starry Space) pieces, in the space look-test level (dev/space_demo.tscn, built by
## tools/levels/build_world8.py demo).
## Low gravity: the level's gravity 0.62 → a full jump ~484 px high (300 on Earth).
## Black holes: running under one at full speed is safe; standing under it is safe; standing at the edge
## of its reach she's pulled towards it; jumping close to it pulls her in and hurts.
## Run: godot --headless --path . --script res://dev/m15_space_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://space_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	change_scene_to_file("res://dev/space_demo.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	var cat = level.player
	_check("low gravity: a full jump goes ~484 px high", absf(cat.jump_peak() - 484.0) < 10.0, cat.jump_peak())
	var hole
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("black_hole.tscn") and hole == null:
			hole = o
		elif o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.process_mode = Node.PROCESS_MODE_DISABLED   # out of the way (freeing them upsets the level's hint list)
			o.position.y += 5000.0
	var hurts := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	var gx: float = hole.global_position.x
	var gy: float = hole.global_position.y + hole.above
	# running under it at full speed
	await _place(cat, Vector2(gx - 600, gy - 5))
	Input.action_press("move_right")
	for i in 200:
		await physics_frame
		if cat.global_position.x > gx + 500:
			break
	Input.action_release("move_right")
	_check("running under it at full speed: safe, and she gets past", hurts[0] == 0 and cat.global_position.x > gx + 450, [hurts[0], cat.global_position.x - gx])
	# standing right under it
	await _place(cat, Vector2(gx, gy - 5))
	await create_timer(2.5).timeout
	_check("standing right under it: safe", hurts[0] == 0 and absf(cat.global_position.x - gx) < 40.0, [hurts[0], cat.global_position.x - gx])
	# at the edge of its reach, standing still: pulled in sideways
	await _place(cat, Vector2(gx - 300, gy - 5))
	await create_timer(1.0).timeout
	_check("standing near it: pulled towards it", cat.global_position.x > gx - 260, cat.global_position.x - gx)
	# jumping right under it
	await _place(cat, Vector2(gx - 20, gy - 5))
	Input.action_press("jump")
	await create_timer(0.8).timeout
	Input.action_release("jump")
	_check("jumping close to it: pulled in, hurt", hurts[0] >= 1, hurts[0])
	DirAccess.remove_absolute("user://space_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _place(cat, at: Vector2) -> void:
	await create_timer(1.4).timeout   # (any hurt before: she's back on her feet)
	cat.global_position = at
	cat.velocity = Vector2.ZERO
	cat.reset_physics_interpolation()
	await _frames(10)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
