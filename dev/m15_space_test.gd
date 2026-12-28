extends SceneTree
## World 8 (Starry Space) pieces, in the space look-test level (dev/space_demo.tscn, built by
## tools/levels/build_world8.py demo).
## Low gravity: the level's gravity 0.62 → a full jump ~484 px high (300 on Earth).
## Black holes: running under one at full speed is safe; standing under it is safe; standing at the edge
## of its reach she's pulled towards it; jumping close to it pulls her in and hurts.
## Saucer aliens: a glow first; the blob hurts under it, not a step aside; a stomp or yarn bonks it.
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
	# saucer aliens: it glows (the warning, no blob yet), then drops a blob: under it = hurt, a step
	# aside = safe; landing on its bubble bonks it (+1 stomp), a yarn ball too; touching its side hurts
	var U = load("res://scenes/actors/enemies/saucer.gd")
	var saucers := []
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("saucer.tscn"):
			saucers.append(o)
	var sc = saucers[0]
	sc.patrol_range = 0.0   # (held still, so the test knows where it is)
	var sx: float = sc.global_position.x
	var sy: float = sc.global_position.y + sc.above
	await _place(cat, Vector2(sx, sy - 5))
	var h1: int = hurts[0]
	sc.mode = U.Mode.FLY
	sc._until_drop = 0.05
	await _frames(10)
	_check("it glows first: the warning, no blob yet", sc.mode == U.Mode.GLOW and sc._blobs.is_empty(), [sc.mode, sc._blobs.size()])
	await create_timer(1.6).timeout
	_check("standing where the light showed: the blob hurts", hurts[0] > h1, hurts[0])
	await _place(cat, Vector2(sx + 160, sy - 5))
	var h2: int = hurts[0]
	sc.mode = U.Mode.FLY
	sc._until_drop = 0.05
	await create_timer(2.2).timeout
	_check("a step aside: safe", hurts[0] == h2, hurts[0])
	var stomps := [0]
	root.get_node("Events").enemy_stomped.connect(func(): stomps[0] += 1)
	await _place(cat, Vector2(sx, sc.global_position.y - 160))
	await _frames(30)
	_check("landing on its bubble: bonked", sc.mode == U.Mode.BONKED and stomps[0] == 1, [sc.mode, stomps[0]])
	if saucers.size() > 1:
		var sc2 = saucers[1]
		_check("a yarn ball bonks it too", sc2.hit_by_yarn() and sc2.mode == U.Mode.BONKED, sc2.mode)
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
