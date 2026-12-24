extends SceneTree
## World 6 bats: asleep until the cat comes below, wake (warning), swoop in a curve, back to the perch;
## a swooping bat hurts her on the ground; landing on it from above bonks it; asleep it's harmless.
## Run: godot --headless --path . --script res://dev/m10_bat_test.gd

var _fails := 0
var _hurts := 0
var _stomps := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://bat_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	var events = root.get_node("Events")
	events.player_hurt.connect(func(): _hurts += 1)
	events.enemy_stomped.connect(func(): _stomps += 1)

	# Level 1-1's first stretch: flat ground at y 900 from x 0 to 1400.
	var level = await _open()
	var cat = level.player
	var bat = _bat(level, Vector2(700, 560))
	cat.global_position = Vector2(150, 895)
	await create_timer(0.6).timeout
	_check("far away: it stays asleep", bat.mode == bat.Mode.SLEEP, bat.mode)
	cat.global_position = Vector2(560, 895)   # below it, a little to the left
	await _physics(3)
	_check("the cat below: it wakes (the warning)", bat.mode == bat.Mode.WAKE, bat.mode)
	_check("waking: it swoops towards her (to the left)", bat._dir < 0.0, bat._dir)
	await create_timer(0.7).timeout
	_check("after the warning: it swoops", bat.mode == bat.Mode.SWOOP, bat.mode)
	cat.global_position = Vector2(700 - 280, 895)   # standing in the middle of its path
	_hurts = 0
	await create_timer(1.2).timeout
	_check("swooping through her: it hurts", _hurts >= 1, _hurts)
	await create_timer(2.0).timeout
	_check("after the swoop: back on its perch, asleep", bat.mode == bat.Mode.SLEEP and bat.position.distance_to(Vector2(700, 560)) < 1.0, [bat.mode, bat.position])

	# Asleep it's harmless, even if she's right there (it's out of reach anyway).
	_hurts = 0
	bat._rest = 99.0
	cat.global_position = Vector2(700, 640)
	await _physics(10)
	_check("asleep: never hurts", _hurts == 0, _hurts)

	# Stomp: she drops onto it from above while it swoops -> bonk, she bounces.
	level = await _open()
	cat = level.player
	bat = _bat(level, Vector2(700, 560))
	cat.global_position = Vector2(600, 895)
	await create_timer(0.9).timeout   # awake + swooping
	_check("swooping again", bat.mode == bat.Mode.SWOOP, bat.mode)
	_stomps = 0
	_hurts = 0
	for i in 60:   # keep her just above it, falling, until she lands on it
		if bat.mode == bat.Mode.BONKED:
			break
		cat.global_position = bat.global_position + Vector2(0, -60)   # her feet just on its back
		cat.velocity = Vector2(0, 300)
		await physics_frame
	_check("landing on it from above: bonk", _stomps == 1 and bat.mode == bat.Mode.BONKED, [_stomps, bat.mode])
	_check("the bonk doesn't hurt her", _hurts == 0, _hurts)
	_check("she bounces up", cat.velocity.y < 0.0, cat.velocity.y)
	await create_timer(1.2).timeout
	_check("the bonked bat is gone", not is_instance_valid(bat), "")

	DirAccess.remove_absolute("user://bat_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _open() -> Node:
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	return current_scene

func _bat(level: Node, at: Vector2) -> Node:
	var bat = load("res://scenes/actors/enemies/bat.tscn").instantiate()
	bat.position = at
	level.get_node("Objects").add_child(bat)
	return bat

func _physics(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
