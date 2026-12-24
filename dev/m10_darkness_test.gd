extends SceneTree
## World 6 darker stretches: the screen dims inside a DarkZone and brightens after it, never fully dark;
## the cat, lit lanterns, fireflies and hazards are lights; the night checkpoint is a lantern that lights
## up when she reaches it; the HUD stays above the dark.
## Run: godot --headless --path . --script res://dev/m10_darkness_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://dark_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	var packed: PackedScene = load("res://scenes/levels/w1/level_w1_03.tscn")
	var level = packed.instantiate()
	level.theme = "night"
	var zone = load("res://scenes/objects/dark_zone.tscn").instantiate()
	zone.position = Vector2(2000, 0)
	zone.width = 2000
	level.get_node("Objects").add_child(zone)
	var flies = load("res://scenes/objects/firefly_swarm.tscn").instantiate()
	flies.position = Vector2(2500, 600)
	level.get_node("Objects").add_child(flies)
	root.add_child(level)
	current_scene = level
	await _frames(10)
	var cat = level.player
	var flag: Node2D
	for n in level.get_node("Objects").get_children():
		if n.scene_file_path.ends_with("checkpoint.tscn"):
			flag = n
	_check("night: the checkpoint is a lantern", flag.look == "lantern", flag.look)
	_check("unlit lantern: a faint glow only", flag.light_radius > 0.0 and flag.light_radius < 200.0, flag.light_radius)
	_check("outside a dark stretch: not dark", not level.in_dark() and level._dark == 0.0, level._dark)
	cat.global_position = Vector2(2400, 500)
	await create_timer(1.2).timeout
	_check("inside: it gets dark", level.in_dark() and level._dark > 0.7, level._dark)
	_check("never fully dark", level._dark <= level.DARK_MAX and level.DARK_MAX < 0.9, level._dark)
	var mat = level._dark_rect.material
	_check("lights: the cat + things on screen", int(mat.get_shader_parameter("count")) >= 2, mat.get_shader_parameter("count"))
	_check("the HUD stays above the dark", level.get_node("Hud").layer > level.get_node("Darkness").layer, "")
	cat.global_position = Vector2(4600, 500)
	await create_timer(1.2).timeout
	_check("after the stretch: light again", not level.in_dark() and level._dark < 0.05, level._dark)
	# reaching the lantern lights it
	cat.global_position = flag.global_position + Vector2(-150, -40)
	cat.velocity = Vector2.ZERO
	await create_timer(0.3).timeout
	Input.action_press("move_right")
	await create_timer(0.6).timeout
	Input.action_release("move_right")
	_check("reached: the lantern lights up", flag._active and flag.light_radius >= 300.0 and flag.get_node("Sprite").texture == flag.LANTERN_ON, [flag._active, flag.light_radius])

	DirAccess.remove_absolute("user://dark_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
