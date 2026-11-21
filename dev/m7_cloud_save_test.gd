extends SceneTree
## Cloud save merging (SaveManager.merge_cloud), the part that decides what survives a reinstall or a
## new phone. The upload / download itself is Google's (Play Games Saved Games) and is checked on a phone.
## Run: godot --headless --path . --script res://dev/m7_cloud_save_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.save_path = "user://cloud_test.json"

	# The "cloud": a phone that finished 1-1 (3 stars) and 1-2 (2 stars, yarn), bought Snowy, chose
	# Snowy and the boy, has 140 coins (earned 440, spent 300), squished 7 slimes.
	save.reset_progress()
	save.add_coins(440)
	save.record_result("w1_01", 3, 20, false)
	save.record_result("w1_02", 2, 15, true)
	save.record_result("w1_10", 1, 10, false)   # World 1 done: Snowy can be bought
	save.buy_cat("snowy")
	save.choose_owner("boy")
	save._data["stats"]["slimes"] = 7
	save.save_game()
	var cloud: PackedByteArray = save.cloud_bytes()
	_check("cloud copy: 140 coins (440 earned, 300 spent)", save.purse() == 140, save.purse())

	# 1. Reinstall: a fresh save, then the cloud copy arrives -> everything is back.
	save.reset_progress()
	_check("fresh install starts at 0", save.purse() == 0 and not save.is_done("w1_01"), "")
	_check("merge reports a change", save.merge_cloud(cloud), "")
	_check("levels back (1-1 done, 3 stars)", save.is_done("w1_01") and save.stars("w1_01") == 3, save.stars("w1_01"))
	_check("yarn back (1-2)", save.has_yarn("w1_02"), "")
	_check("coins back: 140", save.purse() == 140, save.purse())
	_check("Snowy owned and chosen again", save.owns_cat("snowy") and save.chosen_cat() == "snowy", save.chosen_cat())
	_check("the boy chosen again", save.chosen_owner() == "boy", save.chosen_owner())
	_check("slimes stat back (7)", save.stat("slimes") == 7, save.stat("slimes"))
	_check("merging the same copy again changes nothing", not save.merge_cloud(cloud), "")
	save.load_game()
	_check("saved: still there after a reload", save.purse() == 140 and save.owns_cat("snowy"), save.purse())

	# 2. Both have progress: the best of each level, all cats, the higher totals.
	save.record_result("w1_01", 1, 5, false)       # a worse replay: stars stay 3
	save.record_result("w1_03", 3, 18, false)      # new here
	save.add_coins(60)                             # 200 now (earned 500)
	var phone_newer: PackedByteArray = save.cloud_bytes()
	save.reset_progress()
	save.merge_cloud(cloud)                        # another phone that only has the old cloud copy
	save.record_result("w1_04", 2, 12, false)      # ...and played 1-4 there
	save.merge_cloud(phone_newer)
	_check("both phones' levels kept (1-3 and 1-4)", save.is_done("w1_03") and save.is_done("w1_04"), "")
	_check("best stars kept (1-1 still 3)", save.stars("w1_01") == 3, save.stars("w1_01"))
	_check("coins: the higher earned (500) minus spent (300) = 200", save.purse() == 200, save.purse())

	# 3. Spending isn't undone by an older copy: buy Cocoa, then the older copy comes back.
	save.record_result("w2_10", 1, 0, false)
	save.add_coins(400)                            # 600
	save.buy_cat("cocoa")                          # 100 left, spent 800
	save.merge_cloud(cloud)                        # older copy: earned 440, spent 300
	_check("an older copy doesn't give spent coins back", save.purse() == 100, save.purse())
	_check("cats from both copies kept", save.owns_cat("snowy") and save.owns_cat("cocoa"), "")
	_check("the newer choice (Cocoa) stays chosen", save.chosen_cat() == "cocoa", save.chosen_cat())

	# 4. An old save from before the cloud save (no earned / spent) still merges sensibly.
	var old := {"version": 1, "levels": {"w1_05": {"done": true, "stars": 2}}, "wallet": {"coins": 90}}
	save.reset_progress()
	save.merge_cloud(JSON.stringify(old).to_utf8_buffer())
	_check("old cloud copy: its 90 coins count as earned", save.purse() == 90 and save.is_done("w1_05"), save.purse())
	_check("rubbish data is ignored", not save.merge_cloud("not json".to_utf8_buffer()), "")

	for f in ["", ".bak"]:
		DirAccess.remove_absolute(save.save_path + f)
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
