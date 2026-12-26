extends SceneTree
## World 7 steam vents (in the volcano look-test level, dev/volcano_demo.tscn): walking into the steam
## lifts her slowly; she bobs near its top; steering right puts her on the tall cliff; out of the steam
## she falls normally; the steam never hurts.
## Run: godot --headless --path . --script res://dev/m11_steam_test.gd

var _fails := 0
var _hurts := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://steam_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	root.get_node("Events").player_hurt.connect(func(): _hurts += 1)
	var level = load("res://dev/volcano_demo.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await _frames(90)
	var cat = level.player
	var st = level.get_node("Objects/Steam1")
	var cliff_y: float = st.global_position.y - (st.height - 120.0)
	_hurts = 0
	cat.global_position = st.global_position + Vector2(-150, -5)
	cat.velocity = Vector2.ZERO
	await _frames(5)
	Input.action_press("move_right")
	for i in 40:
		await physics_frame
		if cat.global_position.x >= st.global_position.x - 10.0:
			break
	Input.action_release("move_right")
	await _frames(10)
	_check("in the steam: she rises", cat.velocity.y < -100.0 and not cat.is_on_floor(), cat.velocity)
	_check("slowly (no faster than the lift)", cat.velocity.y >= -st.lift_speed - 1.0, cat.velocity.y)
	var top := INF
	for i in 300:
		await physics_frame
		top = minf(top, cat.global_position.y)
	_check("she floats up above the cliff's top", top < cliff_y - 20.0, [top, cliff_y])
	_check("and stays in the steam, bobbing (not flying off)", top > st.global_position.y - st.height - 60.0, [top, st.global_position.y - st.height])
	Input.action_press("move_right")
	for i in 200:
		await physics_frame
		if cat.is_on_floor() and cat.global_position.x > st.global_position.x + 220.0:
			break
	Input.action_release("move_right")
	_check("steered right: on the cliff", cat.is_on_floor() and absf(cat.global_position.y - cliff_y) < 4.0, cat.global_position)
	_check("the steam never hurt", _hurts == 0, _hurts)
	# out of the steam she falls like always
	cat.global_position = st.global_position + Vector2(-300, -300)
	cat.velocity = Vector2.ZERO
	await _frames(10)
	_check("beside the steam: she falls", cat.velocity.y > 100.0, cat.velocity.y)

	DirAccess.remove_absolute("user://steam_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
