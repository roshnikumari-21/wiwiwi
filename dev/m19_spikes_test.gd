extends SceneTree
## Headless check of the spike patches (all three looks): a full jump clears the SHORT ones, fresh and with no
## milk left (tired: 65 % speed), from a fair range of take-off points; walking into them still hurts; the
## LONG ones need a fresh cat (printed: from where).
## Run: godot --headless --fixed-fps 60 --path . --script res://dev/m19_spikes_test.gd

const AT := Vector2(1500, 900)

var _fails := 0
var _hurts := 0
var _cat
var _spikes

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("SaveManager").settings_path = "user://spikes_test.cfg"
	change_scene_to_file("res://dev/manor_demo.tscn")
	await _frames(10)
	var level = current_scene
	level.set("_firsts", [])
	_cat = level.player
	for o in level.get_node("Objects").get_children():
		o.queue_free()
	for b in level.get_node("Terrain").get_children():
		b.queue_free()
	var floor_block = load("res://scenes/objects/ground_block.tscn").instantiate()
	floor_block.position = Vector2(0, 900)
	floor_block.size = Vector2(4000, 400)
	level.get_node("Terrain").add_child(floor_block)
	_spikes = load("res://scenes/objects/spikes.tscn").instantiate()
	_spikes.position = AT
	level.get_node("Objects").add_child(_spikes)
	await _frames(80)
	root.get_node("Events").player_hurt.connect(func(): _hurts += 1)
	for look in ["spikes", "cactus", "vines"]:
		_spikes.look = look
		_spikes.long = false
		await _frames(2)
		_check("%s, short: walking into them hurts" % look, not await _try(0.0, false), "")
		var fresh := await _window(false, 90, 300)
		var tired := await _window(true, 90, 200)
		_check("%s, short: a fresh cat clears them from %s" % [look, fresh], fresh[1] - fresh[0] >= 100, fresh)
		_check("%s, short: with no milk left too, from %s" % [look, tired], tired[1] - tired[0] >= 25, tired)
	_spikes.look = "spikes"
	_spikes.long = true
	await _frames(2)
	print("info  long: a fresh cat clears them from %s" % [await _window(false, 180, 260)])
	DirAccess.remove_absolute("user://spikes_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

## The take-off points (px before the middle of the patch) from which a full jump clears it: [nearest, farthest].
func _window(tired: bool, from: int, to: int) -> Array:
	var near := 0
	var far := 0
	for d in range(from, to, 6):
		if await _try(float(d), tired):
			near = d if near == 0 else near
			far = d
	return [near, far]

## Run at the spikes and jump `d` px before their middle (0 = don't jump): true = not hurt.
func _try(d: float, tired: bool) -> bool:
	root.get_node("GameState").hearts = 3
	_cat.respawn_at(AT + Vector2(-d - (90.0 if tired else 130.0) - (200.0 if d == 0.0 else 0.0), -3))
	await _frames(4)
	_cat.energy = 0.0 if tired else 1.0
	_cat._safe_left = 0.0
	var h := _hurts
	var jumped := -1
	Input.action_press("move_right")
	for i in 150:
		await physics_frame
		if jumped < 0 and d > 0.0 and AT.x - _cat.global_position.x <= d:
			Input.action_press("jump")
			jumped = i
		if jumped >= 0 and i == jumped + 25:
			Input.action_release("jump")
		if _hurts > h or _cat.global_position.x > AT.x + 230.0:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	await _frames(50 if _hurts > h else 6)   # (the hurt pause: she's put back)
	return _hurts == h

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else "  (got %s)" % [got]])
