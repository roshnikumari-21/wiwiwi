extends SceneTree
## Star challenges: all coins / no hearts lost / within the target time, +10 coins the first time each,
## kept per level (never lost by a worse replay), merged by the cloud save, shown on the card and the map.
## Run: godot --headless --path . --script res://dev/m9_challenges_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	var state = root.get_node("GameState")
	var events = root.get_node("Events")
	save.save_path = "user://challenges_test.json"
	save.settings_path = "user://challenges_test.cfg"
	save.load_settings()
	save.set_setting("tour_done", true)
	save.set_setting("hints_done", true)
	save.reset_progress()

	# A perfect run of 1-1: every coin, no hurt, fast.
	var level = await _open("res://scenes/levels/w1/level_w1_01.tscn")
	_check("1-1 has a target time (35 s)", state.par_time == 35.0, state.par_time)
	state.coins = state.coin_total
	state.play_time = 20.0
	events.level_completed.emit(3, state.coins, state.coin_total, true)
	await _frames(3)
	_check("perfect run: all 3 challenges", save.challenges("w1_01").size() == 3, save.challenges("w1_01"))
	_check("perfect run: +30 coins on top of the 16 picked up", save.purse() == 16 + 30, save.purse())
	_check("best time kept (20 s)", save.best_time("w1_01") == 20.0, save.best_time("w1_01"))
	var hud = level.get_node("Hud/SafeArea/Hud")
	var row = hud.menu.find_child("Challenges", true, false)
	_check("the Level complete card shows the 3 challenges", row != null and row.get_child_count() == 3, "")
	_check("new ones say +10", row.get_child(0).get_child(1).text.begins_with("+10"), row.get_child(0).get_child(1).text)
	_check("time badge shows run / target", row.get_child(2).get_child(1).text.contains("0:20 / 0:35"), row.get_child(2).get_child(1).text)

	# A worse replay: hurt, slow, coins missed -> nothing lost, no new coins.
	level = await _open("res://scenes/levels/w1/level_w1_01.tscn")
	state.coins = 3
	state.hearts = 1
	state.was_hurt = true
	state.play_time = 80.0
	events.level_completed.emit(1, 3, state.coin_total, false)
	await _frames(3)
	_check("worse replay: the 3 challenges stay done", save.challenges("w1_01").size() == 3, save.challenges("w1_01"))
	_check("worse replay: only the 3 coins picked up", save.purse() == 46 + 3, save.purse())
	_check("worse replay: best time stays 20 s", save.best_time("w1_01") == 20.0, save.best_time("w1_01"))

	# One challenge at a time: 1-2 with all coins but slow and hurt.
	level = await _open("res://scenes/levels/w1/level_w1_02.tscn")
	state.coins = state.coin_total
	state.hearts = 2
	state.was_hurt = true
	state.play_time = state.par_time + 30.0
	events.level_completed.emit(2, state.coins, state.coin_total, false)
	await _frames(3)
	_check("1-2: only 'all coins'", save.challenges("w1_02") == ["coins"], save.challenges("w1_02"))
	level = await _open("res://scenes/levels/w1/level_w1_03.tscn")
	state.revive_used = true
	state.play_time = 5.0
	events.level_completed.emit(1, 0, state.coin_total, false)
	await _frames(3)
	_check("revived: no 'no hearts lost', but 'time' yes", save.challenges("w1_03") == ["time"], save.challenges("w1_03"))
	_check("the timer doesn't run while paused", _paused_time_ok(), "")

	# Totals and the cloud merge.
	var all: int = root.get_node("GameState").catalog.levels.size() * 3
	_check("total: 5 of every level × 3", save.total_challenges() == Vector2i(5, all), save.total_challenges())
	var other := {"version": 1, "levels": {"w1_02": {"done": true, "stars": 2, "challenges": ["time", "flawless"], "best_time": 41.0}}, "wallet": {"coins": 0}}
	save.merge_cloud(JSON.stringify(other).to_utf8_buffer())
	_check("cloud merge: challenges from both phones", save.challenges("w1_02").size() == 3, save.challenges("w1_02"))
	_check("cloud merge: the better time", save.best_time("w1_02") == 41.0, save.best_time("w1_02"))

	# The map: three dots per level, gold when done.
	change_scene_to_file("res://ui/screens/level_map.tscn")
	await _frames(10)
	var spot = current_scene.find_child("Level1", true, false)
	var dots: Array = spot.get_children().filter(func(n): return n.has_method("_draw") and n.get("on") != null)
	_check("map: 3 dots under 1-1, all gold", dots.size() == 3 and dots.all(func(d): return d.on), dots.map(func(d): return d.on))

	for f in ["user://challenges_test.json", "user://challenges_test.json.bak", "user://challenges_test.cfg"]:
		DirAccess.remove_absolute(f)
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

var _paused_ok := false
func _paused_time_ok() -> bool:
	return _paused_ok

func _open(path: String) -> Node:
	change_scene_to_file(path)
	await _frames(10)
	var state = root.get_node("GameState")
	# check the timer: it runs while playing and stops while paused
	var t0: float = state.play_time
	await _frames(5)
	var running: bool = state.play_time > t0
	paused = true
	var t1: float = state.play_time
	await _frames(5)
	_paused_ok = running and state.play_time == t1
	paused = false
	return current_scene

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
