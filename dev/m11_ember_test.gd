extends SceneTree
## World 7 ember hoppers: hidden -> bubbles -> leap (up and back down) -> splash -> hidden; touching it
## while it leaps hurts, even from above (no stomping); a cat that jumps the pit right after the splash
## is safe; one that jumps into its leap is hurt.
## Run: godot --headless --path . --script res://dev/m11_ember_test.gd

var _fails := 0
var _hurts := 0
var _stomps := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://ember_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	root.get_node("Events").player_hurt.connect(func(): _hurts += 1)
	root.get_node("Events").enemy_stomped.connect(func(): _stomps += 1)
	var E = load("res://scenes/actors/enemies/ember_hopper.gd")
	var level = await _open()
	var hop = _hopper(level, 0.0)
	await _frames(2)
	_check("starts hidden", hop.mode == E.Mode.HIDDEN and not hop.get_node("Sprite").visible, hop.mode)
	await create_timer(2.0).timeout
	_check("then bubbles (the warning)", hop.mode == E.Mode.BUBBLES, hop.mode)
	await create_timer(0.8).timeout
	_check("then it leaps", hop.mode == E.Mode.LEAP and hop.get_node("Sprite").visible, hop.mode)
	await create_timer(0.55).timeout
	_check("near the top: high above the lava (>300 px)", -hop._body.y > 300.0, hop._body)
	await create_timer(0.6).timeout   # 3.95 s
	_check("then the splash", hop.mode == E.Mode.SPLASH, hop.mode)
	await create_timer(0.3).timeout
	_check("hidden again (cycle 4.1 s)", hop.mode == E.Mode.HIDDEN, hop.mode)
	var probe := Node2D.new()
	level.add_child(probe)
	hop.mode = E.Mode.LEAP
	hop._body = Vector2(0, -200)
	probe.global_position = hop.global_position + Vector2(0, -200 - 30)   # landing on top of it
	_check("from above: it still burns (no stomping)", hop.burns(probe), "")
	probe.global_position = hop.global_position + Vector2(200, -100)
	_check("beside it: safe", not hop.burns(probe), "")

	# jump the pit right after the splash: safe
	level = await _open()
	var cat = level.player
	hop = _hopper(level, 0.0)
	await _frames(80)
	await _place(cat, Vector2(hop.global_position.x - 100.0 - 150.0, 895))
	for i in 400:
		if hop.mode == E.Mode.HIDDEN and hop._time < 0.1:
			break
		await physics_frame
	_hurts = 0
	await _hop(cat)
	_check("jumped the pit right after the splash: safe, across", _hurts == 0 and cat.global_position.x > hop.global_position.x + 120.0 and cat.is_on_floor(), [_hurts, cat.global_position])

	# jump into its leap: hurt
	level = await _open()
	cat = level.player
	hop = _hopper(level, 0.0)
	await _frames(80)
	await _place(cat, Vector2(hop.global_position.x - 100.0 - 150.0, 895))
	for i in 400:
		if hop.mode == E.Mode.LEAP and hop._time > hop.rest_time + hop.warn_time + 0.05:
			break
		await physics_frame
	_hurts = 0
	await _hop(cat)
	_check("jumped into its leap: hurt", _hurts >= 1, _hurts)

	DirAccess.remove_absolute("user://ember_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

## Level 1-1 with a 240 px lava pit dug at x 1400-1640 (its ground cut there) and a hopper in it.
func _open() -> Node:
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	return current_scene

func _hopper(level: Node, offset: float) -> Node:
	# find a real pond in 1-1 and put the hopper in its middle
	var water: Node2D
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("water.tscn") and o.width <= 260.0:
			water = o
			break
	var hop = load("res://scenes/actors/enemies/ember_hopper.tscn").instantiate()
	hop.position = water.position + Vector2(water.width * 0.5, 0)
	hop.offset = offset
	level.get_node("Objects").add_child(hop)
	for o in level.get_node("Objects").get_children():   # 1-1's own hazards out of the way
		if o.scene_file_path.ends_with("spikes.tscn") or o.scene_file_path.ends_with("slime.tscn"):
			o.free()
	return hop

func _hop(player) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(25)
	Input.action_release("jump")
	for i in 90:
		await physics_frame
		if player.is_on_floor():
			break
	Input.action_release("move_right")
	await _frames(10)

func _place(player, at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	await _frames(4)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
