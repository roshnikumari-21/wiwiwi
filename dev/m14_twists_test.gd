extends SceneTree
## The per-level twists (owners, 27 Dec 2026), one section per mechanic as they're built.
## Falling platforms: still until she lands, then wobble (the warning, still solid), drop away with her,
## and grow back after a while. Wind gusts: calm, a warning (streaks, no push), a gust that pushes her, calm.
## Crushers: hang calm, angry when she's under, slam, hurt only if she's under it while it falls.
## Run: godot --headless --path . --script res://dev/m14_twists_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://twists_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	var cat = level.player
	var F = load("res://scenes/objects/falling_platform.gd")
	var fp = load("res://scenes/objects/falling_platform.tscn").instantiate()
	fp.position = Vector2(700, 600)
	level.get_node("Objects").add_child(fp)
	await _frames(30)
	_check("waits while nobody's on it", fp.state == F.State.IDLE, fp.state)
	cat.global_position = Vector2(700, 590)
	cat.velocity = Vector2.ZERO
	await _frames(20)
	_check("she lands: it wobbles", fp.state == F.State.WOBBLE and cat.is_on_floor(), [fp.state, cat.is_on_floor()])
	await create_timer(0.6).timeout
	_check("then it drops", fp.state == F.State.FALL or fp.state == F.State.GONE, fp.state)
	await create_timer(0.5).timeout
	_check("…and she falls with it", cat.global_position.y > 620.0, cat.global_position.y)
	await create_timer(3.0).timeout
	_check("it grows back", fp.state == F.State.IDLE and fp._block.visible, fp.state)
	# --- wind gusts ---------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var W = load("res://scenes/objects/wind_zone.gd")
	var wz = load("res://scenes/objects/wind_zone.tscn").instantiate()
	wz.position = Vector2(0, 900)
	wz.width = 3000.0
	wz.strength = 260.0
	level.get_node("Objects").add_child(wz)
	cat.global_position = Vector2(600, 895)
	cat.velocity = Vector2.ZERO
	await _frames(10)
	var x0: float = cat.global_position.x
	await create_timer(2.0).timeout
	_check("calm: she stays put", absf(cat.global_position.x - x0) < 5.0 and wz.state == W.State.CALM, [cat.global_position.x - x0, wz.state])
	await create_timer(1.0).timeout   # 3.0 s: the warning
	_check("the warning: streaks, but no push yet", wz.state == W.State.WARNING and absf(cat.global_position.x - x0) < 5.0, [wz.state, cat.global_position.x - x0])
	await create_timer(1.5).timeout   # 4.5 s: gusting
	_check("the gust pushes her along", wz.state == W.State.GUST and cat.global_position.x - x0 > 150.0, [wz.state, cat.global_position.x - x0])
	var x1: float = cat.global_position.x
	await create_timer(1.5).timeout   # 6.0 s: calm again
	await create_timer(0.5).timeout
	var x2: float = cat.global_position.x
	await create_timer(0.5).timeout
	_check("calm again: she stops", wz.state == W.State.CALM and absf(cat.global_position.x - x2) < 5.0, [wz.state])
	# --- crushers ------------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var C = load("res://scenes/objects/crusher.gd")
	var cr = load("res://scenes/objects/crusher.tscn").instantiate()
	cr.position = Vector2(900, 900)
	level.get_node("Objects").add_child(cr)
	cat.global_position = Vector2(300, 895)
	await _frames(80)
	_check("far away: it hangs, calm", cr.state == C.State.WAIT, cr.state)
	var hurts := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	cat.global_position = Vector2(900, 895)   # right under it
	await _frames(3)
	_check("under it: it gets angry (the warning)", cr.state == C.State.ANGRY, cr.state)
	cat.global_position = Vector2(1200, 895)   # step out from under it
	await create_timer(1.15).timeout
	_check("it slams down", cr.state == C.State.SLAM, cr.state)
	_check("out from under it: not hurt", hurts[0] == 0, hurts[0])
	for i in 600:   # back up at the top and calm again
		if cr.state == C.State.WAIT and cr._rest <= 0.0:
			break
		await physics_frame
	cat.global_position = Vector2(900, 895)
	await create_timer(1.3).timeout
	_check("back up: under it while it falls = hurt", hurts[0] >= 1, hurts[0])
	DirAccess.remove_absolute("user://twists_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
