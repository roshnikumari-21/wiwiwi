extends Node
## Which level is being played, the level catalog, and the running attempt (hearts, coins, yarn).

const CATALOG_PATH := "res://data/levels/level_catalog.tres"
const MAX_HEARTS := 3
const MAX_YARN_BALLS := 3   ## throwable yarn balls she can carry (owners, 27 Dec 2026)
const COINS_FOR_SECOND_STAR := 0.8   ## share of the level's coins needed for ★★

var catalog: LevelCatalog = preload(CATALOG_PATH)
var current_level_id: String = ""

## A level just finished for the first time: the level map shows the kitten walking on from it to
## the level it opened (and "World N unlocked!" after a world's last level). The map clears it.
var map_walk_from: String = ""
var map_auto_play := false   ## after that walk, start the next level (the player tapped Next)
var _first_clear := false

# The running attempt. Reset each time a level starts (or restarts).
var hearts: int = MAX_HEARTS
var coins: int = 0
var coin_total: int = 0
var was_hurt := false
var yarn_balls := 0   ## throwable yarn balls she carries this attempt   ## lost a heart this attempt (healing with a heart pickup doesn't undo it)
var has_yarn: bool = false
var revive_used := false
## Star challenges (owners, 23 Dec 2026): extra goals in every level. "coins" = every coin (boxes too),
## "flawless" = no heart lost and no revive ad, "time" = finished within the level's target time.
const CHALLENGES := ["coins", "flawless", "time"]
const CHALLENGE_COINS := 10   ## coins for each challenge the first time it's done (purse only)
var play_time := 0.0          ## s played in this attempt (not while paused or after the end)
var par_time := 0.0           ## s: the level's target time (Level._par_time)
var new_challenges: Array = []   ## challenges done for the first time at the last finish   ## "Watch an ad to continue" already used in this attempt (once per attempt)

func _ready() -> void:
	# Physics interpolation (project setting) draws things BETWEEN physics steps, so on 90/120 Hz phones
	# the cat doesn't shake (owners' video, 19 Nov 2026: physics moved her 60x a second while the screen
	# and the camera updated 120x). Off for everything by default; only what moves in physics turns it
	# on for itself (the cat, enemies, moving platforms), so tweens and menus stay as they were.
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Events.coin_collected.connect(func(): coins += 1)
	Events.yarn_collected.connect(func(): has_yarn = true)
	Events.level_completed.connect(func(_s, _c, _t, _y):
		if _first_clear:
			map_walk_from = current_level_id)

func current_level() -> LevelData:
	return catalog.get_level(current_level_id)

## Load a level by id with a fade (e.g. from the level map or "Next level").
func start_level(level_id: String) -> void:
	var level := catalog.get_level(level_id)
	if level == null:
		push_error("Unknown level id: %s" % level_id)
		return
	SceneTransition.change_scene(level.scene_path)

## The level the Play button should open: the first one not finished yet (or the last one).
func next_level_to_play() -> LevelData:
	for level in catalog.levels:
		if not SaveManager.is_done(level.id):
			return level
	return catalog.levels[-1]

## The world the map opens on: the one she played last (owners, 31 Dec 2026: "it should lead me to the
## world I'm playing"), also after closing the game. New players, and a last level that's locked again
## (progress reset): the world of the next level to play. A world just finished: on to the new one.
func map_world() -> int:
	var next := next_level_to_play()
	var last := catalog.get_level(SaveManager.get_setting("last_level"))
	if last == null or not SaveManager.is_unlocked(last.id):
		return next.world
	var after := catalog.next_after(last.id)
	if after and after.id == next.id:
		return next.world
	return last.world

## Called by the level when it loads.
func begin_attempt(level_id: String, coins_in_level: int) -> void:
	current_level_id = level_id
	SaveManager.set_setting("last_level", level_id)   # the map opens on its world
	_first_clear = not SaveManager.is_done(level_id)
	map_walk_from = ""
	hearts = MAX_HEARTS
	coins = 0
	coin_total = coins_in_level
	has_yarn = false
	revive_used = false
	was_hurt = false
	yarn_balls = MAX_YARN_BALLS   # owners, 28 Dec 2026: start every level with 3 yarn balls to throw
	Events.yarn_balls_changed.emit(yarn_balls)
	play_time = 0.0
	new_challenges = []
	Events.hearts_changed.emit(hearts)

## Returns true if the cat still has hearts left.
func lose_heart() -> bool:
	was_hurt = true
	hearts = max(hearts - 1, 0)
	Events.hearts_changed.emit(hearts)
	return hearts > 0

## The challenges this finish meets (call when the level is won).
func challenges_met() -> Array:
	var met := []
	if coin_total > 0 and coins >= coin_total:
		met.append("coins")
	if not was_hurt and not revive_used:   # (a heart picked up after a hit doesn't count)
		met.append("flawless")
	if par_time > 0.0 and play_time <= par_time:
		met.append("time")
	return met

## ★ reach the goal · ★★ at least 80 % of the coins · ★★★ the Golden Yarn.
func stars() -> int:
	var enough_coins := coin_total == 0 or coins >= ceili(coin_total * COINS_FOR_SECOND_STAR)
	return 1 + int(enough_coins) + int(has_yarn)
