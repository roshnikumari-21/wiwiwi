extends Node
## Local save, no server: progress in user://save.json (versioned) and device settings in
## user://settings.cfg. Writes are safe: a temp file is written first and swapped in, and the
## previous save is kept as a .bak, so a crash or a flat battery mid-save can't lose progress.

signal progress_changed
signal settings_changed(key: String, value)

const VERSION := 1
const DEFAULT_SETTINGS := {
	"last_level": "",   ## the level she played last (the map opens on its world)
	"music_on": true,
	"sound_on": true,
	"controls_size": 1.0,   ## touch-button size, 0.6..1.4
	"tour_done": false,     ## the kitten's home page tour was shown (or skipped)
	"hints_done": false,    ## the kitten's how-to-play hints in level 1-1 were shown
	"seen_hints": [],       ## the kitten's "first time" hints already shown (mushroom, ice, mole...)
	"rated": false,         ## tapped "Rate us" once: the button isn't offered again
}

var save_path := "user://save.json"        ## tests point these somewhere else
var settings_path := "user://settings.cfg"

var _data: Dictionary
var _settings := ConfigFile.new()

func _ready() -> void:
	load_game()
	load_settings()
	Events.level_completed.connect(_on_level_completed)
	Events.enemy_stomped.connect(func(): _add_stat("slimes", 1))

# --- Progress -------------------------------------------------------------------------------

func load_game() -> void:
	var loaded = _read_json(save_path)
	if loaded == null:
		loaded = _read_json(save_path + ".bak")   # the main file was damaged: use the backup
	_data = _migrate(loaded) if loaded is Dictionary else _fresh()

func is_done(level_id: String) -> bool:
	return _level(level_id).get("done", false)

func stars(level_id: String) -> int:
	return _level(level_id).get("stars", 0)

## Star challenges done in a level ("coins", "flawless", "time").
func challenges(level_id: String) -> Array:
	return _level(level_id).get("challenges", [])

func best_time(level_id: String) -> float:
	return float(_level(level_id).get("best_time", 0.0))

## Challenges done over all levels, and how many there are (3 per level).
func total_challenges() -> Vector2i:
	var got := 0
	for level in GameState.catalog.levels:
		got += challenges(level.id).size()
	return Vector2i(got, GameState.catalog.levels.size() * GameState.CHALLENGES.size())

func has_yarn(level_id: String) -> bool:
	return _level(level_id).get("yarn", false)

## The first level is always open; every other level opens when the one before it is done.
## Play-testing (owners, 14 Nov 2026): in a TEST build on a phone (the debug APK) every level is open,
## so the co-founder can jump straight into World 4. Play Store builds are release builds: never open.
## Turn off by setting TEST_OPEN_ALL to false. On the computer the same happens only when the game is
## started with  -- --open-all  (e.g. godot --path . -- --open-all), for trying levels on the PC.
const TEST_OPEN_ALL := true

func is_unlocked(level_id: String) -> bool:
	if TEST_OPEN_ALL and OS.is_debug_build() and (OS.has_feature("mobile") or "--open-all" in OS.get_cmdline_user_args()):
		return true
	var levels: Array = GameState.catalog.levels
	for i in levels.size():
		if levels[i].id == level_id:
			return i == 0 or is_done(levels[i - 1].id)
	return false

## Keeps the best result: stars and coins never go down, a found Golden Yarn stays found.
func record_result(level_id: String, star_count: int, coins: int, yarn: bool, challenges := [], time := 0.0) -> void:
	var old := _level(level_id)
	var done: Array = old.get("challenges", []).duplicate()
	for c in challenges:
		if c not in done:
			done.append(c)
	var best := float(old.get("best_time", 0.0))
	if time > 0.0 and (best <= 0.0 or time < best):
		best = time
	_data["levels"][level_id] = {
		"done": true,
		"stars": maxi(old.get("stars", 0), star_count),
		"best_coins": maxi(old.get("best_coins", 0), coins),
		"yarn": old.get("yarn", false) or yarn,
		"challenges": done,
		"best_time": snappedf(best, 0.1),
	}
	save_game()
	progress_changed.emit()

# --- Cat Shop -------------------------------------------------------------------------------
# "cosmetics" lists the cats bought; the ginger kitten is everyone's from the start.

func owns_cat(id: String) -> bool:
	return id == CatSkins.DEFAULT or id in _data["cosmetics"]

## Who waits for the kitten at the end of each level: "girl" (default) or "boy" (owners, 20 Nov 2026).
func chosen_owner() -> String:
	return _data.get("owner", "girl")

func choose_owner(who: String) -> void:
	if who not in ["girl", "boy"]:
		return
	_data["owner"] = who
	_mark_chosen("owner")
	save_game()
	progress_changed.emit()

func _mark_chosen(key: String) -> void:
	if not _data.has("chosen_at"):
		_data["chosen_at"] = {}
	_data["chosen_at"][key] = int(Time.get_unix_time_from_system())

func chosen_cat() -> String:
	return _data.get("cat", CatSkins.DEFAULT)

## Pays and adds the cat, then chooses it. False (nothing changes) if the purse is too light.
func buy_cat(id: String) -> bool:
	if owns_cat(id):
		return true
	if not CatSkins.world_open(CatSkins.find(id)):   # still locked behind a world
		return false
	if not spend_coins(CatSkins.find(id).price):
		return false
	_data["cosmetics"].append(id)
	choose_cat(id)
	return true

func choose_cat(id: String) -> void:
	if not owns_cat(id):
		return
	_data["cat"] = id
	_mark_chosen("cat")
	save_game()
	progress_changed.emit()

func save_game() -> void:
	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Can't write save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	DirAccess.rename_absolute(tmp, save_path)

## Start over (used by tests; a "reset progress" option could use it later).
func reset_progress() -> void:
	_data = _fresh()
	save_game()
	progress_changed.emit()

func _on_level_completed(star_count: int, coins: int, _coin_total: int, yarn: bool) -> void:
	_change_purse(coins)   # record_result below saves it
	_data["stats"]["coins_ever"] = stat("coins_ever") + coins
	if GameState.hearts == GameState.MAX_HEARTS:
		_data["stats"]["flawless"] = 1   # finished a level without losing a heart
	var met := GameState.challenges_met()
	var before := challenges(GameState.current_level_id)
	GameState.new_challenges = met.filter(func(c): return c not in before)
	if not GameState.new_challenges.is_empty():   # a little reward, the first time each is done
		_change_purse(GameState.new_challenges.size() * GameState.CHALLENGE_COINS)
	record_result(GameState.current_level_id, star_count, coins, yarn, met, GameState.play_time)

## Stars won over all levels, and how many there are to win (3 per level).
func total_stars() -> Vector2i:
	var levels: Array = GameState.catalog.levels
	var got := 0
	for level in levels:
		got += stars(level.id)
	return Vector2i(got, levels.size() * 3)

## Golden Yarns found, and how many there are (1 per level).
func total_yarns() -> Vector2i:
	var levels: Array = GameState.catalog.levels
	var got := 0
	for level in levels:
		got += int(has_yarn(level.id))
	return Vector2i(got, levels.size())

# --- Lifetime stats (for Play Games achievements and leaderboards) ---------------------------
# coins_ever = every coin picked up in finished levels (never goes down, unlike the purse),
# slimes = slimes squished, flawless = 1 once a level was finished with all hearts.

func stat(key: String) -> int:
	return int(_data["stats"].get(key, 0))

func _add_stat(key: String, amount: int) -> void:
	_data["stats"][key] = stat(key) + amount
	save_game()
	progress_changed.emit()

# --- Free coins on the home page (owners, 20 Nov 2026) -------------------------------------------
# "Watch an ad: +25 coins", up to 5 times a day (counted per calendar day on the phone). The coins go
# into the purse only, like the 2x coins bonus: the lifetime count (leaderboard, Piggy Bank) is for
# coins picked up in levels.

const BONUS_AD_COINS := 25
const BONUS_ADS_PER_DAY := 5

func bonus_ads_left() -> int:
	var daily: Dictionary = _data.get("daily", {})
	if daily.get("date", "") != _today():
		return BONUS_ADS_PER_DAY
	return maxi(BONUS_ADS_PER_DAY - int(daily.get("bonus_ads", 0)), 0)

## A home-page ad was watched to the end: +25 coins, one fewer left today.
func claim_bonus_ad() -> void:
	var used := BONUS_ADS_PER_DAY - bonus_ads_left()
	_data["daily"] = {"date": _today(), "bonus_ads": used + 1}
	add_coins(BONUS_AD_COINS)   # saves and tells everyone

func _today() -> String:
	return Time.get_date_string_from_system()

# --- Coin purse -----------------------------------------------------------------------------
# Every coin picked up in a finished level goes in the purse (replays earn more), to spend in the
# Cat Shop. Coins from a level that wasn't finished are not kept.

func purse() -> int:
	return int(_data["wallet"].get("coins", 0))

func add_coins(amount: int) -> void:
	_change_purse(amount)
	save_game()
	progress_changed.emit()

## Takes the coins if there are enough; returns false (and takes nothing) if not.
func spend_coins(amount: int) -> bool:
	if amount > purse():
		return false
	_change_purse(-amount)
	save_game()
	progress_changed.emit()
	return true

## The purse also keeps two running totals, `earned` and `spent`, that only ever grow: the cloud save
## merges them (the higher of each), so coins are never doubled or lost between phones / reinstalls.
func _change_purse(amount: int) -> void:
	var wallet: Dictionary = _data["wallet"]
	wallet["coins"] = purse() + amount
	if amount > 0:
		wallet["earned"] = int(wallet.get("earned", 0)) + amount
	else:
		wallet["spent"] = int(wallet.get("spent", 0)) - amount

# --- Cloud save (Google Play Games "Saved Games", owners 22 Nov 2026) --------------------------
# PlayServices loads the cloud copy when the player is signed in and hands it to merge_cloud(); after
# that it uploads cloud_bytes() whenever progress changes. Merging keeps the best of both copies, so a
# reinstall, a new phone or playing offline never loses progress.

## The save as bytes for the cloud.
func cloud_bytes() -> PackedByteArray:
	return JSON.stringify(_data).to_utf8_buffer()

## A short line for Google's saved-games list, e.g. "12 levels, 30 stars".
func cloud_description() -> String:
	var done := 0
	for id in _data["levels"]:
		done += int(_data["levels"][id].get("done", false))
	return "%d levels, %d stars" % [done, total_stars().x]

## Merges the cloud copy into this save: levels (done / best stars / best coins / yarn) and cats bought
## are combined; lifetime stats and the purse's earned / spent take the higher number; the chosen cat
## and owner come from the copy where they were chosen most recently; the daily ad count from the later
## day. Saves and returns true if anything changed.
func merge_cloud(cloud_bytes_in: PackedByteArray) -> bool:
	var parsed = JSON.parse_string(cloud_bytes_in.get_string_from_utf8())
	if not parsed is Dictionary:
		return false
	var cloud := _migrate(parsed)
	var before := JSON.stringify(_data)
	var mine: Dictionary = _data
	for id in cloud["levels"]:
		var a: Dictionary = mine["levels"].get(id, {})
		var b: Dictionary = cloud["levels"][id]
		mine["levels"][id] = {
			"done": a.get("done", false) or b.get("done", false),
			"stars": maxi(int(a.get("stars", 0)), int(b.get("stars", 0))),
			"best_coins": maxi(int(a.get("best_coins", 0)), int(b.get("best_coins", 0))),
			"yarn": a.get("yarn", false) or b.get("yarn", false),
			"challenges": _union(a.get("challenges", []), b.get("challenges", [])),
			"best_time": _best_time(float(a.get("best_time", 0.0)), float(b.get("best_time", 0.0))),
		}
	for cat in cloud["cosmetics"]:
		if cat not in mine["cosmetics"] and CatSkins.find(cat).id == cat:
			mine["cosmetics"].append(cat)
	for key in cloud["stats"]:
		mine["stats"][key] = maxi(int(mine["stats"].get(key, 0)), int(cloud["stats"][key]))
	var wa: Dictionary = mine["wallet"]
	var wb: Dictionary = cloud["wallet"]
	var earned := maxi(int(wa.get("earned", 0)), int(wb.get("earned", 0)))
	var spent := maxi(int(wa.get("spent", 0)), int(wb.get("spent", 0)))
	mine["wallet"] = {"coins": maxi(earned - spent, 0), "earned": earned, "spent": spent}
	for key in ["cat", "owner"]:   # the most recent explicit choice wins
		var when_a := int(mine.get("chosen_at", {}).get(key, 0))
		var when_b := int(cloud.get("chosen_at", {}).get(key, 0))
		if cloud.has(key) and when_b > when_a:
			mine[key] = cloud[key]
			if not mine.has("chosen_at"):
				mine["chosen_at"] = {}
			mine["chosen_at"][key] = when_b
	if not owns_cat(chosen_cat()):
		mine["cat"] = CatSkins.DEFAULT
	var da: Dictionary = mine.get("daily", {})
	var db: Dictionary = cloud.get("daily", {})
	if str(db.get("date", "")) > str(da.get("date", "")):
		mine["daily"] = db
	elif db.get("date", "") == da.get("date", "") and da.has("date"):
		da["bonus_ads"] = maxi(int(da.get("bonus_ads", 0)), int(db.get("bonus_ads", 0)))
	if JSON.stringify(_data) == before:
		return false
	save_game()
	progress_changed.emit()
	return true

func _union(a: Array, b: Array) -> Array:
	var out := a.duplicate()
	for x in b:
		if x not in out:
			out.append(x)
	return out

func _best_time(a: float, b: float) -> float:
	if a <= 0.0:
		return b
	if b <= 0.0:
		return a
	return minf(a, b)

func _level(level_id: String) -> Dictionary:
	return _data["levels"].get(level_id, {})

func _fresh() -> Dictionary:
	# New keys added later (wallet, cosmetics, cat, stats) are filled in by _migrate for old saves.
	return {"version": VERSION, "levels": {}, "wallet": {"coins": 0}, "cosmetics": [], "cat": "ginger",
		"stats": {"coins_ever": 0, "slimes": 0, "flawless": 0}, "daily": {}}

## Bring an older save up to the current version, step by step.
func _migrate(data: Dictionary) -> Dictionary:
	var fresh := _fresh()
	if not data.has("stats") and data.has("wallet"):   # saves from before the stats: count the purse as earned
		fresh["stats"]["coins_ever"] = int(data["wallet"].get("coins", 0))
	for key in fresh:
		if not data.has(key):
			data[key] = fresh[key]
	if not data["wallet"].has("earned"):   # saves from before the cloud save: the purse so far counts as earned
		data["wallet"]["earned"] = int(data["wallet"].get("coins", 0))
		data["wallet"]["spent"] = 0
	data["version"] = VERSION
	return data

func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else null

# --- Settings -------------------------------------------------------------------------------

func load_settings() -> void:
	_settings = ConfigFile.new()
	_settings.load(settings_path)   # a missing file just means defaults

func get_setting(key: String):
	return _settings.get_value("settings", key, DEFAULT_SETTINGS.get(key))

func set_setting(key: String, value) -> void:
	_settings.set_value("settings", key, value)
	_settings.save(settings_path)
	settings_changed.emit(key, value)
