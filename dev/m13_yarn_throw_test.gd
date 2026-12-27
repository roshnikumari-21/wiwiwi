extends SceneTree
## Throwing yarn balls (owners, 27 Dec 2026): picked up (max 3, then a coin); the throw button flings one
## forward; it squishes a slime, a hedgehog and a flying bat (a coin pops for each); fire burns it (an
## ember hopper is unharmed); no ball, no throw.
## Run: godot --headless --path . --script res://dev/m13_yarn_throw_test.gd

var _fails := 0
var _stomps := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://throw_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	var gs = root.get_node("GameState")
	root.get_node("Events").enemy_stomped.connect(func(): _stomps += 1)
	var level = await _open()
	var cat = level.player
	# pickups
	for i in 4:
		var p = load("res://scenes/objects/yarn_ball_pickup.tscn").instantiate()
		p.global_position = cat.global_position + Vector2(0, -40)
		level.get_node("Objects").add_child(p)
		await _frames(6)
	_check("picked up: carries 3 at most", gs.yarn_balls == 3, gs.yarn_balls)
	# a slime ahead
	var slime = load("res://scenes/actors/enemies/slime.tscn").instantiate()
	slime.global_position = cat.global_position + Vector2(380, 5)
	slime.patrol_distance = 0.0
	level.get_node("Objects").add_child(slime)
	await _frames(5)
	_stomps = 0
	var coins: int = gs.coins
	await _throw()
	await create_timer(0.8).timeout
	_check("a throw squishes the slime", _stomps == 1 and (not is_instance_valid(slime) or slime._squashed), [_stomps])
	_check("…and a coin pops for it", gs.coins == coins + 1, gs.coins - coins)
	_check("one ball used", gs.yarn_balls == 2, gs.yarn_balls)
	# a hedgehog (can't be stomped, but yarn works)
	var hog = load("res://scenes/actors/enemies/hedgehog.tscn").instantiate()
	hog.global_position = cat.global_position + Vector2(380, 5)
	hog.patrol_distance = 0.0
	level.get_node("Objects").add_child(hog)
	await _frames(5)
	_stomps = 0
	await _throw()
	await create_timer(0.8).timeout
	_check("yarn squishes a hedgehog too", _stomps == 1 and (not is_instance_valid(hog) or hog._squashed), _stomps)
	# an ember hopper: the ball burns
	var hop = load("res://scenes/actors/enemies/ember_hopper.tscn").instantiate()
	hop.global_position = cat.global_position + Vector2(320, 40)
	level.get_node("Objects").add_child(hop)
	await _frames(2)
	hop._time = hop.rest_time + hop.warn_time + hop.leap_time * 0.3   # leaping, low
	_stomps = 0
	await _throw()
	await create_timer(0.8).timeout
	_check("fire burns the ball: the hopper is unharmed", _stomps == 0 and is_instance_valid(hop), _stomps)
	_check("no balls left", gs.yarn_balls == 0, gs.yarn_balls)
	var before := level.get_node("Objects").get_child_count()
	await _throw()
	_check("no ball, no throw", level.get_node("Objects").get_child_count() == before and gs.yarn_balls == 0, "")
	# a flying bat
	level = await _open()
	cat = level.player
	gs.yarn_balls = 1
	var bat = load("res://scenes/actors/enemies/bat.tscn").instantiate()
	bat.patrol_range = 1.0
	bat.global_position = cat.global_position + Vector2(260, -120)
	level.get_node("Objects").add_child(bat)
	await _frames(5)
	_stomps = 0
	await _throw()
	await create_timer(0.8).timeout
	_check("a throw bonks a flying bat", _stomps == 1, _stomps)
	DirAccess.remove_absolute("user://throw_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _open() -> Node:
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	level.player.global_position = Vector2(300, 895)
	await _frames(80)
	return level

func _throw() -> void:
	Input.action_press("throw")
	await _frames(2)
	Input.action_release("throw")
	await _frames(25)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
