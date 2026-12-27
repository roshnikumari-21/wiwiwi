extends SceneTree
## Owners' "tougher" round (27 Dec 2026): squishing an enemy pops a coin (the total grows with it);
## a heart pickup gives back a lost heart (3 coins when hearts are full); healing never brings back
## the "no heart lost" challenge.
## Run: godot --headless --path . --script res://dev/m12_tough_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://tough_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	var gs = root.get_node("GameState")
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	var total: int = gs.coin_total
	var coins: int = gs.coins
	root.get_node("Events").enemy_stomped.emit()
	await create_timer(0.6).timeout
	_check("a squish pops a coin into the purse", gs.coins == coins + 1, [gs.coins, coins])
	_check("and the level's total grows with it", gs.coin_total == total + 1, [gs.coin_total, total])
	# heart pickup with a heart lost
	gs.lose_heart()
	_check("lost a heart", gs.hearts == 2 and gs.was_hurt, gs.hearts)
	var heart = load("res://scenes/objects/heart_pickup.tscn").instantiate()
	heart.global_position = level.player.global_position + Vector2(0, -40)
	level.get_node("Objects").add_child(heart)
	await create_timer(0.3).timeout
	_check("the heart pickup gives it back", gs.hearts == 3, gs.hearts)
	_check("…but the 'no heart lost' challenge stays lost", not "flawless" in gs.challenges_met(), gs.challenges_met())
	# heart pickup with full hearts: coins
	coins = gs.coins
	total = gs.coin_total
	heart = load("res://scenes/objects/heart_pickup.tscn").instantiate()
	heart.global_position = level.player.global_position + Vector2(0, -40)
	level.get_node("Objects").add_child(heart)
	await create_timer(0.3).timeout
	_check("full hearts: 3 coins instead", gs.hearts == 3 and gs.coins == coins + 3 and gs.coin_total == total + 3, [gs.hearts, gs.coins - coins])
	DirAccess.remove_absolute("user://tough_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
