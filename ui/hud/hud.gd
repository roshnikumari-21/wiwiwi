class_name Hud
extends Control
## In-level HUD: hearts, coins and the Golden Yarn top-left, energy below, pause button top-right.
## Owns the popups (Paused / Level complete! / Try again?) and pausing the game.

signal restart_pressed
signal next_pressed
signal map_pressed
signal home_pressed
signal revived   ## the revive ad was watched to the end: the level gives her a heart back

const HEART_FULL := preload("res://assets/art/objects/heart_full.png")
const HEART_EMPTY := preload("res://assets/art/objects/heart_empty.png")
const YARN_MISSING_TINT := Color(0.2, 0.2, 0.25, 0.45)
const ENERGY_LOW := 0.25                         ## below this the bar turns orange as a warning
const ENERGY_LOW_TINT := Color(1.0, 0.62, 0.35)

@onready var _hearts: Array[Node] = $Top/Hearts.get_children()
@onready var _coin_label: Label = $Top/CoinLabel
@onready var _yarn: TextureRect = $Top/Yarn
@onready var _energy_bar: ProgressBar = $Energy/Bar
@onready var _pause_button: TextureButton = $Pause
var menu: GameMenu
var _fps: Label   ## test builds only: frames per second, for the performance check
var _over := false
var _leaving := false   ## the between-levels ad is playing: ignore more taps
var _level_coins := 0   ## coins picked up in the level just finished (what "2x coins" doubles)

## Throwable yarn balls she carries: a pink ball and "x2" after the Golden Yarn slot, shown when she has any.
var _balls: HBoxContainer
var _balls_label: Label

func _make_yarn_balls() -> void:
	_balls = HBoxContainer.new()
	_balls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/art/objects/yarn_ball.png")
	icon.custom_minimum_size = Vector2(62, 50)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balls.add_child(icon)
	_balls_label = _coin_label.duplicate()
	_balls_label.custom_minimum_size = Vector2(70, 0)
	_balls.add_child(_balls_label)
	$Top.add_child(_balls)
	_show_yarn_balls(GameState.yarn_balls)

func _show_yarn_balls(count: int) -> void:
	_balls.visible = count > 0
	_balls_label.text = "x%d" % count

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the pause button and popups work while paused
	_yarn.modulate = YARN_MISSING_TINT
	Events.hearts_changed.connect(_show_hearts)
	Events.coin_collected.connect(_show_coins)  # GameState connected first, so it has already counted it
	Events.yarn_collected.connect(_on_yarn)
	_make_yarn_balls()
	Events.yarn_balls_changed.connect(_show_yarn_balls)
	Events.energy_changed.connect(_show_energy)
	_make_air_row()
	Events.air_changed.connect(_show_air)
	Events.milk_drunk.connect(_on_milk)
	Events.level_completed.connect(_on_completed)
	Events.level_failed.connect(_on_failed)
	_show_hearts(GameState.hearts)
	_show_coins.call_deferred()  # the level counts its coins right after the HUD is ready

	menu = GameMenu.new()
	menu.name = "Menu"
	add_child(menu)
	menu.resume_pressed.connect(resume)
	menu.restart_pressed.connect(_leave.bind(restart_pressed))
	menu.next_pressed.connect(_leave.bind(next_pressed))
	menu.map_pressed.connect(_leave.bind(map_pressed))
	menu.home_pressed.connect(_leave.bind(home_pressed))
	menu.revive_pressed.connect(_on_revive_pressed)
	menu.double_pressed.connect(_on_double_pressed)
	_pause_button.pressed.connect(pause)

	if OS.is_debug_build():
		_fps = Label.new()
		_fps.add_theme_font_size_override("font_size", 28)
		_fps.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 0.7))
		_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_fps.position += Vector2(-290, 10)
		add_child(_fps)

func _process(_delta: float) -> void:
	if _fps:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()

## Android Back: pause; inside a popup, step back (pause -> resume, settings -> pause, result -> map).
func _on_back() -> void:
	if menu.visible:
		menu.go_back()
	else:
		pause()

## Phone call, home button, notification shade: the game pauses itself.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()

func pause() -> void:
	if _over or get_tree().paused:
		return
	for action in ["move_left", "move_right", "jump"]:
		Input.action_release(action)   # a finger held on a button mustn't keep the cat running
	get_tree().paused = true
	AudioManager.set_music_lowered(true)
	_pause_button.hide()
	menu.show_pause()

func resume() -> void:
	menu.close()
	AudioManager.set_music_lowered(false)
	_pause_button.show()
	get_tree().paused = false

func is_paused() -> bool:
	return get_tree().paused

## Leaving the level (restart / next / map / home): unpause first so the scene change can run.
## From the Level complete! card, every 3rd finish first plays the between-levels ad (Ads decides).
func _leave(choice: Signal) -> void:
	if _leaving:
		return
	get_tree().paused = false
	if menu.current == "complete" and Ads.interstitial_due():
		_leaving = true
		Ads.show_interstitial()
		await Ads.interstitial_finished
		_leaving = false
	choice.emit()

func _show_hearts(hearts: int) -> void:
	for i in _hearts.size():
		_hearts[i].texture = HEART_FULL if i < hearts else HEART_EMPTY

func _show_coins() -> void:
	_coin_label.text = "%d / %d" % [GameState.coins, GameState.coin_total]

## World 9: her bubble helmet's AIR, under the energy: shown while she's in the water (or refilling).
var _air_row: HBoxContainer
var _air_bar: ProgressBar
func _make_air_row() -> void:
	_air_row = $Energy.duplicate()
	_air_row.name = "Air"
	_air_row.position.y += 66.0
	add_child(_air_row)
	var icon: TextureRect = _air_row.get_node("MilkIcon")
	icon.texture = preload("res://assets/art/objects/air_bubble.png")
	_air_bar = _air_row.get_node("Bar")
	var fill: StyleBoxFlat = (_air_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	fill.bg_color = Color(0.45, 0.82, 1.0)
	_air_bar.add_theme_stylebox_override("fill", fill)
	_air_bar.value = 1.0
	_air_row.visible = false

func _show_air(air: float, in_water: bool) -> void:
	_air_bar.value = air
	_air_bar.modulate = Color(1.0, 0.55, 0.55) if air < 0.3 else Color.WHITE
	_air_row.visible = in_water or air < 0.999

func _show_energy(energy: float) -> void:
	_energy_bar.value = energy
	_energy_bar.modulate = ENERGY_LOW_TINT if energy < ENERGY_LOW else Color.WHITE

func _on_milk() -> void:
	var icon: Control = $Energy/MilkIcon
	icon.pivot_offset = icon.size * 0.5
	var pop := create_tween()
	pop.tween_property(icon, "scale", Vector2(1.35, 1.35), 0.12)
	pop.tween_property(icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)

func _on_yarn() -> void:
	_yarn.modulate = Color.WHITE
	var pop := create_tween()
	pop.tween_property(_yarn, "scale", Vector2(1.4, 1.4), 0.12)
	pop.tween_property(_yarn, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)

func _on_completed(stars: int, coins: int, coin_total: int, has_yarn: bool) -> void:
	_end("mus_level_complete")
	Ads.count_finished_level(GameState.current_level_id)
	var level := GameState.current_level()
	if level != null and level.is_reunion:   # the world's last level: the save has already counted it
		var total := 0
		var levels := GameState.catalog.in_world(level.world)
		for l in levels:
			total += SaveManager.stars(l.id)
		menu.show_world_complete(level.world, total, levels.size() * 3)
	else:
		_level_coins = coins
		menu.show_complete(stars, coins, coin_total, has_yarn, GameState.catalog.next_after(GameState.current_level_id) != null,
			coins > 0 and Ads.has_rewarded("coins"))

func _on_failed() -> void:
	_end("mus_try_again")
	menu.show_fail(not GameState.revive_used and Ads.has_rewarded("revive"))

## "Watch an ad: 2x coins": watched to the end, the level's coins go into the purse a second time.
## Only the purse: the lifetime count (leaderboard, Piggy Bank) keeps the coins she really picked up
## (owners' choice, 19 Nov 2026), so watching ads can't climb the leaderboard.
func _on_double_pressed() -> void:
	Ads.show_rewarded("coins")
	var result: Array = await Ads.rewarded_finished
	if result[1]:
		SaveManager.add_coins(_level_coins)
		menu.show_doubled(_level_coins)
	else:
		menu.show_doubled(0)

## "Watch an ad to continue": play the rewarded ad; only if it's watched to the end does she come back.
func _on_revive_pressed() -> void:
	GameState.revive_used = true
	Ads.show_rewarded("revive")
	var result: Array = await Ads.rewarded_finished
	if result[1]:
		menu.close()
		_over = false
		_pause_button.show()
		revived.emit()
	else:
		menu.drop_revive()

func _end(jingle: String) -> void:
	AudioManager.play_jingle(jingle)
	_over = true
	_pause_button.hide()
