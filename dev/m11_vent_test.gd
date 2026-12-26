extends SceneTree
## World 7 fire vents: rest -> smoke warning -> fire -> rest; the fire hurts only while it burns and only
## in its column; over it (a full jump) is safe; the offset shifts the cycle; a cat that waits for the
## fire to end and then runs past is never hurt.
## Run: godot --headless --path . --script res://dev/m11_vent_test.gd

var _fails := 0
var _hurts := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://vent_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	root.get_node("Events").player_hurt.connect(func(): _hurts += 1)
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	var cat = level.player
	var V = load("res://scenes/objects/fire_vent.gd")
	var vent = load("res://scenes/objects/fire_vent.tscn").instantiate()
	vent.position = Vector2(800, 900)
	level.get_node("Objects").add_child(vent)
	await _frames(2)
	_check("starts resting", vent.state == V.State.REST, vent.state)
	cat.global_position = Vector2(800, 895)   # standing on it
	_hurts = 0
	await create_timer(1.8).timeout
	_check("resting: harmless", _hurts == 0, _hurts)
	await create_timer(0.5).timeout   # 2.3 s
	_check("then the smoke warning", vent.state == V.State.WARNING, vent.state)
	_check("smoke: still harmless", _hurts == 0, _hurts)
	await create_timer(1.0).timeout   # 3.3 s
	_check("then fire", vent.state == V.State.FIRE, vent.state)
	_check("fire: it hurts", _hurts >= 1, _hurts)
	await create_timer(1.5).timeout   # 4.8 s
	_check("back to resting (cycle 4.5 s)", vent.state == V.State.REST, vent.state)
	var probe := Node2D.new()
	level.add_child(probe)
	vent.state = V.State.FIRE
	probe.global_position = Vector2(800, 900 - 200)   # feet 200 px up: above the 185 px fire
	_check("above the fire (a jump over it): safe", not vent.burns(probe), "")
	probe.global_position = Vector2(950, 900)          # beside it
	_check("beside the column: safe", not vent.burns(probe), "")
	probe.global_position = Vector2(800, 900)
	_check("in the column: burns", vent.burns(probe), "")
	vent.state = V.State.REST
	var v2 = load("res://scenes/objects/fire_vent.tscn").instantiate()
	v2.offset = 2.5
	v2.position = Vector2(2000, 900)
	level.get_node("Objects").add_child(v2)
	await _frames(2)
	_check("offset 2.5 s: already in the smoke", v2.state == V.State.WARNING, v2.state)

	# a player who waits at a safe distance for the fire to end, then runs past
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():   # 1-1's own spikes and slimes out of the way
		if o.scene_file_path.ends_with("spikes.tscn") or o.scene_file_path.ends_with("slime.tscn"):
			o.free()
	vent = load("res://scenes/objects/fire_vent.tscn").instantiate()
	vent.position = Vector2(900, 900)
	vent.offset = 2.2   # smoke soon
	level.get_node("Objects").add_child(vent)
	cat.global_position = Vector2(600, 895)
	await _frames(80)   # the start-of-level safe time runs out
	_hurts = 0
	var waited := false
	var going := false
	for i in 600:
		if not going and (vent.state != V.State.REST or vent.rest_time - vent._time < 1.4):
			waited = true   # wait at a safe distance until the fire has just ended
			await physics_frame
			continue
		going = true      # then go, and keep going
		Input.action_press("move_right")
		await physics_frame
		if cat.global_position.x > 1100.0:
			break
	Input.action_release("move_right")
	_check("waited for the fire, ran past: never hurt", _hurts == 0 and cat.global_position.x > 1100.0 and waited, [_hurts, cat.global_position.x, waited])

	DirAccess.remove_absolute("user://vent_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
