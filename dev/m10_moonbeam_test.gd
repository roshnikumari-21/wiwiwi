extends SceneTree
## World 6 moonbeam platforms: solid -> flicker warning (still solid) -> gone (the cat falls through)
## -> solid again; offsets shift the cycle; "always on" never fades; she can jump up through one.
## Run: godot --headless --path . --script res://dev/m10_moonbeam_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://moonbeam_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	await _frames(10)
	var level = current_scene
	var player = level.player
	var beam = load("res://scenes/objects/moonbeam.tscn").instantiate()
	beam.on_time = 2.0
	beam.warn_time = 1.0
	beam.off_time = 1.0
	beam.position = Vector2(2600, 500)   # high in the air above level 1-1
	level.get_node("Objects").add_child(beam)
	await _frames(2)
	_check("starts solid", beam.state == beam.State.SOLID, beam.state)
	player.global_position = Vector2(2600, 480)
	player.velocity = Vector2.ZERO
	await create_timer(1.0).timeout
	_check("solid: the cat stands on it", player.is_on_floor() and absf(player.global_position.y - 500) < 12, player.global_position.y)
	await create_timer(1.4).timeout   # 2.4 s: flickering
	_check("after on_time: the warning flicker", beam.state == beam.State.WARNING, beam.state)
	_check("warning: still solid, she's still on it", player.is_on_floor() and absf(player.global_position.y - 500) < 12, player.global_position.y)
	await create_timer(0.9).timeout   # 3.3 s: gone
	_check("after the warning: gone", beam.state == beam.State.GONE, beam.state)
	await create_timer(0.25).timeout
	_check("gone: she falls through", player.global_position.y > 540, player.global_position.y)
	await create_timer(1.0).timeout   # 4.5 s: solid again (cycle 4 s)
	_check("then solid again", beam.state == beam.State.SOLID, beam.state)

	# Jump up through it from below (one-way), and land on top.
	beam.position = Vector2(2600, 560)   # 200 px above the ground there (760)
	beam._time = 0.0
	beam._apply(beam.State.SOLID)
	player.global_position = Vector2(2600, 755)
	player.velocity = Vector2.ZERO
	await create_timer(0.5).timeout
	Input.action_press("jump")
	await create_timer(0.35).timeout
	Input.action_release("jump")
	await create_timer(1.0).timeout
	_check("one-way: she jumps up through it from below and lands on top", absf(player.global_position.y - 560) < 12, player.global_position.y)

	# Offsets and always-on.
	var b2 = load("res://scenes/objects/moonbeam.tscn").instantiate()
	b2.on_time = 2.0; b2.warn_time = 1.0; b2.off_time = 1.0; b2.offset = 3.2
	level.get_node("Objects").add_child(b2)
	await _frames(2)
	_check("offset 3.2 s: starts in its 'gone' part", b2.state == b2.State.GONE, b2.state)
	var b3 = load("res://scenes/objects/moonbeam.tscn").instantiate()
	b3.always_on = true; b3.on_time = 0.5; b3.warn_time = 0.2; b3.off_time = 0.2
	level.get_node("Objects").add_child(b3)
	await create_timer(1.5).timeout
	_check("always on: never fades", b3.state == b3.State.SOLID, b3.state)

	DirAccess.remove_absolute("user://moonbeam_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
