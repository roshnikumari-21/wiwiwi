extends SceneTree
## World 9's Shipwreck pieces, in level 9-7: the falling anchor (shakes, then drops; a full-speed cat is
## past it, one waiting under it is hurt; lying down it's harmless), the clam gate (solid while shut, its
## pearl opens it, it shuts again but never on her), the driftwood raft (holds her, then sinks, comes back).
## Run: godot --headless --fixed-fps 60 --path . --script res://dev/m17_shipwreck_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://wreck_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	change_scene_to_file("res://scenes/levels/w9/level_w9_07.tscn")
	await _frames(10)
	var level = current_scene
	var cat = level.player
	var hurts := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	root.get_node("GameState").hearts = 9
	var an = get_nodes_in_group("sea_anchors")[0]
	# dash past at full speed
	await _place(cat, an.global_position + Vector2(-700, -330))
	Input.action_press("move_right")
	var shook := false
	for i in 200:
		await physics_frame
		shook = shook or an.state == 1
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 4:
			Input.action_release("jump")
	Input.action_release("move_right")
	Input.action_release("jump")
	_check("the anchor shakes as she comes near", shook, an.state)
	_check("a dash at full speed: past it unhurt", hurts[0] == 0 and cat.global_position.x > an.global_position.x + 150.0, [hurts[0], cat.global_position.x - an.global_position.x])
	await _frames(300)
	# waiting right under it
	await _place(cat, an.global_position + Vector2(0, -150))
	await _frames(120)
	_check("staying under it: it drops on her", hurts[0] == 1, hurts[0])
	await _frames(300)
	# lying on the floor it's harmless
	await _place(cat, an.global_position + Vector2(180, -100))
	for i in 200:
		await physics_frame
		if an.state == 3:
			break
	var h: int = hurts[0]
	cat.global_position = an.global_position + Vector2(20, -100)
	await _frames(40)
	_check("once it's down she swims past it safely", an.state == 3 and hurts[0] == h, [an.state, hurts[0]])
	# the clam gate
	for g in get_nodes_in_group("clam_gates"):
		var pearl
		for p in get_nodes_in_group("pearls"):
			if p.link == g.link:
				pearl = p
		cat.air = 1.0
		await _place(cat, g.global_position + Vector2(-220, -60))
		Input.action_press("move_right")
		await _frames(60)
		_check("clam %d shut: it stops her" % g.link, cat.global_position.x < g.global_position.x - 80.0 and not g.is_open, cat.global_position.x - g.global_position.x)
		Input.action_release("move_right")
		cat.global_position = pearl.global_position + Vector2(0, -40)
		await _frames(5)
		_check("its pearl opens it", g.is_open and pearl.is_on, g.is_open)
		var tired_run: float = (g.global_position.x + 150.0 - pearl.global_position.x) / (380.0 * cat.tired_speed)
		_check("open long enough for a tired cat", g.open_time > tired_run + 0.5, [g.open_time, tired_run])
		cat.global_position = g.global_position + Vector2(0, -10)
		cat.velocity = Vector2.ZERO
		await _frames(int(g.open_time * 60.0) + 30)
		_check("it never shuts on her", g.is_open, g.is_open)
		cat.air = 1.0
		cat.global_position = g.global_position + Vector2(400, -60)
		await _frames(10)
		_check("then it shuts, the pearl dull again", not g.is_open and not pearl.is_on, [g.is_open, pearl.is_on])
	# the raft: leap out onto it
	var rf = get_nodes_in_group("driftwood")[0]
	cat.air = 1.0
	await _place(cat, rf.global_position + Vector2(-60, 140))
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	var stood := false
	var sank := false
	for i in 200:
		await physics_frame
		stood = stood or (cat.is_on_floor() and absf(cat.global_position.y - rf.global_position.y) < 20.0)
		sank = sank or rf.state == 2
	_check("a leap from the water lands her on the raft", stood, cat.global_position - rf.global_position)
	_check("then it sinks under her", sank and cat.swimming, [rf.state, cat.swimming])
	await _frames(200)
	_check("and floats back up", rf.state == 0, rf.state)
	DirAccess.remove_absolute("user://wreck_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _place(cat, at: Vector2) -> void:
	await _frames(100)
	cat.global_position = at
	cat.velocity = Vector2.ZERO
	cat.reset_physics_interpolation()
	await _frames(2)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
