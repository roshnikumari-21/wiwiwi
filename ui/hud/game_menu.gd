class_name GameMenu
extends Control
## The popups, built from the UI kit: Paused, Level complete!, Try again? and Settings.
## A leafy cream panel with a wooden title sign, the kitten (cheering / sleepy) and pill buttons.
## Works while the game is paused. Emits what the player chose; the HUD/level act on it.

signal resume_pressed
signal restart_pressed
signal next_pressed
signal map_pressed
signal home_pressed
signal settings_closed
signal quit_pressed
signal revive_pressed   ## "Watch an ad to continue" on the Try again? card
signal tour_requested   ## Settings -> "How to play" on the home page
signal double_pressed   ## "Watch an ad: 2x coins" on the Level complete! card

## Which popup is showing: "", "pause", "settings", "complete", "fail", "quit", "notice", "shop", "unlocked".
var current := ""
var _settings_from_pause := false
var _shop_index := 0   ## which cat the shop is showing

const SIZES := {"S": 0.8, "M": 1.0, "L": 1.2}   ## touch-button size choices
const UI := "res://assets/art/ui/menu/"
const PANEL := preload(UI + "panel_leafy.png")
const SIGN := preload(UI + "sign_wood.png")
const STAR_FULL := preload(UI + "level_star_full.png")
const STAR_EMPTY := preload(UI + "level_star_empty.png")
const COIN := preload(UI + "icon_coin.png")
const YARN := preload("res://assets/art/objects/yarn.png")
const CAT := preload("res://assets/art/characters/cat/cat_frames.tres")
const BROWN := Color(0.36, 0.2, 0.1)
const BOLD := preload("res://assets/fonts/Fredoka-Bold.ttf")

var _panel: PanelContainer
var _box: VBoxContainer
var _stars: HBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # usable while the game is paused
	top_level = true                           # covers the whole screen, not just the HUD's safe area
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.12, 0.08, 0.16, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -40)   # stars tuck behind the panel's top
	center.add_child(column)
	_stars = HBoxContainer.new()
	_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	_stars.add_theme_constant_override("separation", -10)
	column.add_child(_stars)
	_panel = PanelContainer.new()
	var style := StyleBoxTexture.new()
	style.texture = PANEL
	style.texture_margin_left = 130
	style.texture_margin_right = 130
	style.texture_margin_top = 110
	style.texture_margin_bottom = 70
	style.content_margin_left = 70
	style.content_margin_right = 70
	style.content_margin_top = 30
	style.content_margin_bottom = 50
	_panel.add_theme_stylebox_override("panel", style)
	column.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 22)
	_panel.add_child(_box)

# --- The three popups ---------------------------------------------------------------------------

func show_pause() -> void:
	current = "pause"
	_clear()
	_title("PAUSE_TITLE")
	_box.add_child(_button("BTN_RESUME", "green", "play", resume_pressed, 860))
	_box.add_child(_button("BTN_RESTART", "yellow", "replay", restart_pressed, 860))
	_box.add_child(_row([_button("RESULT_MAP", "brown", "none", map_pressed, 180),
		_button("SETTINGS_TITLE", "brown", "settings", settings_closed, 300, show_settings.bind(true)),
		_button("BTN_HOME", "red", "home", home_pressed, 240)]))
	_open(0.0)

## Settings: music and sound on/off, touch-button size. Saved at once. `from_pause` puts a Back
## button that returns to the pause menu; otherwise it closes (home page).
func show_settings(from_pause := false) -> void:
	current = "settings"
	_settings_from_pause = from_pause
	_clear()
	_title("SETTINGS_TITLE")
	_box.add_child(_toggle("SET_MUSIC", "music_on", "music"))
	_box.add_child(_toggle("SET_SOUND", "sound_on", "sound"))
	var size_row := _row([_label("SET_BUTTONS", 270)])
	for key in SIZES:
		var b := _button(key, "yellow" if is_equal_approx(SaveManager.get_setting("controls_size"), SIZES[key]) else "brown",
			"none", settings_closed, 116, _set_controls_size.bind(SIZES[key]))
		size_row.add_child(b)
	_box.add_child(size_row)
	var owner_row := _row([_label("SET_OWNER", 270)])
	for who in ["girl", "boy"]:
		var b := _button("OWNER_" + who.to_upper(), "yellow" if SaveManager.chosen_owner() == who else "brown",
			"none", settings_closed, 190, _set_owner.bind(who))
		owner_row.add_child(b)
	_box.add_child(owner_row)
	var bottom := [_button("CREDITS_TITLE", "brown", "none", settings_closed, 240, show_credits)]
	if not from_pause:   # on the home page: the kitten's tour again (and her hints in 1-1 next time)
		bottom.append(_button("SET_HOW_TO_PLAY", "brown", "none", settings_closed, 330, func():
			SaveManager.set_setting("hints_done", false)
			SaveManager.set_setting("seen_hints", [])
			tour_requested.emit()))
	if Ads.privacy_choices_needed():   # players in Europe / UK / Switzerland: change their ad consent
		bottom.append(_button("SET_PRIVACY", "brown", "none", settings_closed, 330, Ads.show_privacy_choices))
	bottom.append(_button("BTN_BACK" if from_pause else "BTN_DONE", "green", "none", settings_closed, 300,
		show_pause if from_pause else close_settings))
	_box.add_child(_row(bottom))
	_open(0.0)

## Credits and the licence texts the game must ship (Godot MIT + its third-party parts, Fredoka OFL,
## the Play Games plugin MIT). Godot's own texts come from the engine, so they always match the
## version the game was built with. Scrolls with a finger; Back returns to Settings.
func show_credits() -> void:
	current = "credits"
	_clear()
	_title("CREDITS_TITLE")
	var scroll := ScrollContainer.new()
	scroll.name = "CreditsScroll"
	scroll.custom_minimum_size = Vector2(1100, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 14)
	scroll.add_child(text)
	_credit(text, "CREDITS_MADE_BY", "", 44)
	_credit(text, "", "CREDITS_THANKS", 30)
	_credit(text, "CREDITS_ART_AUDIO", "CREDITS_ART_AUDIO_TEXT", 30)
	_credit(text, "Godot Engine", Engine.get_license_text(), 22)
	_credit(text, "Fredoka", _read("res://assets/fonts/licenses/Fredoka-OFL.txt"), 22)
	_credit(text, "Godot Play Game Services", _read("res://addons/GodotPlayGameServices/LICENSE"), 22)
	_credit(text, "Godot AdMob Plugin", _read("res://addons/AdmobPlugin/LICENSE"), 22)
	var parts := ""
	for part in Engine.get_copyright_info():
		parts += "%s
" % part["name"]
		for c in part["parts"]:
			parts += "  © %s (%s)
" % [", ".join(c["copyright"]), c["license"]]
	_credit(text, "CREDITS_ENGINE_PARTS", parts, 20)
	var licenses := Engine.get_license_info()
	for name in licenses:
		_credit(text, name, licenses[name], 18)
	_box.add_child(scroll)
	_box.add_child(_button("BTN_BACK", "green", "none", settings_closed, 300, show_settings.bind(_settings_from_pause)))
	_open(0.0)

func _credit(into: VBoxContainer, heading: String, body: String, size: int) -> void:
	if heading != "":
		var h := Label.new()
		h.text = heading
		h.add_theme_font_override("font", BOLD)
		h.add_theme_font_size_override("font_size", maxi(size + 6, 30))
		h.add_theme_color_override("font_color", BROWN)
		into.add_child(h)
	if body != "":
		var b := Label.new()
		b.text = body
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(1040, 0)
		b.add_theme_font_size_override("font_size", size)
		b.add_theme_color_override("font_color", Color(0.4, 0.3, 0.24))
		into.add_child(b)

func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

func close_settings() -> void:
	close()
	settings_closed.emit()

func _toggle(key: String, setting: String, icon_name: String) -> Control:
	var on: bool = SaveManager.get_setting(setting)
	var icon := _icon(load(UI + "icon_%s_%s.png" % [icon_name, "on" if on else "off"]), 74, Color.WHITE)
	var button := _button("ON" if on else "OFF", "green" if on else "red", "none", settings_closed, 170,
		func():
			SaveManager.set_setting(setting, not SaveManager.get_setting(setting))
			_refresh_settings())
	button.name = key
	return _row([icon, _label(key, 300), button])

func _set_owner(who: String) -> void:
	SaveManager.choose_owner(who)
	_refresh_settings()

func _set_controls_size(value: float) -> void:
	SaveManager.set_setting("controls_size", value)
	_refresh_settings()

func _refresh_settings() -> void:
	show_settings(_settings_from_pause)


## With `can_double` (coins picked up and a rewarded ad ready) a green "2x coins" button sits under the score.
func show_complete(stars: int, coins: int, coin_total: int, has_yarn: bool, has_next: bool, can_double := false) -> void:
	current = "complete"
	_clear()
	for i in 3:
		var star := TextureRect.new()
		star.texture = STAR_FULL if i < stars else STAR_EMPTY
		star.custom_minimum_size = Vector2(150, 145) if i == 1 else Vector2(120, 116)
		star.size_flags_vertical = Control.SIZE_SHRINK_END if i != 1 else Control.SIZE_SHRINK_BEGIN
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.pivot_offset = star.custom_minimum_size * 0.5
		star.scale = Vector2.ZERO
		_stars.add_child(star)
		if i < stars:   # earned stars pop in one after another
			var pop := create_tween()
			pop.tween_interval(0.5 + i * 0.25)
			pop.tween_callback(AudioManager.play_sfx.bind("sfx_star", 1.0 + i * 0.12))   # each star a little higher
			pop.tween_property(star, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			star.scale = Vector2.ONE
	_stars.show()
	_title("RESULT_WIN")
	var score := _score(coins, coin_total, has_yarn)
	score.add_child(_challenge_row())
	var middle := _row([_kitten("cheer"), score])
	middle.add_theme_constant_override("separation", 50)
	_box.add_child(middle)
	if can_double:
		var double := _button("RESULT_DOUBLE", "green", "ad", double_pressed, 620)
		double.name = "Double"
		double.custom_minimum_size.y = 104
		_box.add_child(_row([double]))
	var buttons := [_button("RESULT_MAP", "brown", "none", map_pressed, 230),
		_button("RESULT_REPLAY", "yellow", "replay", restart_pressed, 260 if has_next else 380)]
	if has_next:
		buttons.append(_button("RESULT_NEXT", "green", "play", next_pressed, 260))
	# "I got 3 stars, can you?": a challenge for a friend, with the Play Store link.
	buttons.insert(0, _button("SHARE_BUTTON", "yellow", "share", settings_closed, 270, share_stars.bind(stars)))
	_box.add_child(_row(buttons))
	_open(0.6)

const LAST_WORLD := 10

## After the world's last level: total stars for the whole world, then home or map.
func show_world_complete(world: int, total_stars: int, max_stars: int) -> void:
	current = "complete"
	_clear()
	var the_end := world == LAST_WORLD   # the end of the whole game: a thank-you, and everything she found
	_title("THE_END" if the_end else "WORLD%d_DONE" % world)
	var tagline := _label("THANK_YOU" if the_end else "HOME_SWEET", 0)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(tagline)
	var star_row := _row([_kitten("cheer"), _icon(STAR_FULL, 110, Color.WHITE)])
	var count := Label.new()
	count.name = "WorldStars"
	var all_stars := SaveManager.total_stars()
	var yarns := SaveManager.total_yarns()
	count.text = "%d / %d" % ([all_stars.x, all_stars.y] if the_end else [total_stars, max_stars])
	count.add_theme_font_override("font", BOLD)
	count.add_theme_font_size_override("font_size", 72)
	count.add_theme_color_override("font_color", BROWN)
	star_row.add_child(count)
	if the_end:
		star_row.add_child(_icon(YARN, 100, Color.WHITE))
		var yarn_count: Label = count.duplicate()
		yarn_count.name = "GameYarns"
		yarn_count.text = "%d / %d" % [yarns.x, yarns.y]
		star_row.add_child(yarn_count)
	_box.add_child(star_row)
	if the_end:
		var more := _label("FIND_THE_REST" if all_stars.x < all_stars.y or yarns.x < yarns.y else "FOUND_ALL", 0)
		more.name = "More"
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(more)
	_box.add_child(_row([_button("RESULT_MAP", "brown", "none", map_pressed, 260),
		_button("BTN_HOME", "green", "home", home_pressed, 320)]))
	# A world finished = a happy moment: gently offer "Rate us" (until tapped once) and "Share".
	var extras := [_button("SHARE_BUTTON", "yellow", "none", settings_closed, 300, share_game)]
	if not SaveManager.get_setting("rated"):
		extras.push_front(_button("RATE_BUTTON", "yellow", "none", settings_closed, 340, rate_game))
	var extra_row := _row(extras)
	extra_row.name = "Extras"
	for b in extras:
		b.custom_minimum_size.y = 96
		b.add_theme_font_size_override("font_size", 40)
	_box.add_child(extra_row)
	_open(0.6)

const STORE_APP := "market://details?id=com.digicraft.wiwiwi"
const STORE_WEB := "https://play.google.com/store/apps/details?id=com.digicraft.wiwiwi"

## Opens wiwiwi's Play Store page (the app on a phone, the web page on a PC), where the player can
## leave stars and a review. Asked for only from the World complete card, and not again once tapped.
func rate_game() -> void:
	SaveManager.set_setting("rated", true)
	if OS.has_feature("android"):
		OS.shell_open(STORE_APP)
	else:
		OS.shell_open(STORE_WEB)
	var rate := _box.find_child("RATE_BUTTON", true, false)
	if rate:
		rate.queue_free()

## Share the game, from the World complete card.
func share_game() -> void:
	_share(tr("SHARE_TEXT") % STORE_WEB)

## Share a finished level as a challenge, from the Level complete card.
func share_stars(stars: int) -> void:
	_share(stars_message(stars))

## "I got 3 stars in Frozen Lake (level 4-3) in wiwiwi, the cozy cat game! Can you? <Play link>"
func stars_message(stars: int) -> String:
	var level: LevelData = GameState.current_level()
	return tr("SHARE_STARS_%d" % clampi(stars, 1, 3)) % [tr(level.title_key), level.world, level.index, STORE_WEB]

## The last message shared (also copied, to paste anywhere else); tests read it.
var last_shared := ""

## Opens Android's own share window (every app that takes a message); if that isn't there, WhatsApp.
func _share(text: String) -> void:
	last_shared = text
	if DisplayServer.get_name() == "headless":   # tests: don't open anything
		return
	DisplayServer.clipboard_set(text)
	if not _android_share(text):
		OS.shell_open("https://wa.me/?text=" + text.uri_encode())

func _android_share(text: String) -> bool:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var Intent = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or Intent == null:
		return false
	JavaClassWrapper.get_exception()   # forget any older error, so only ours counts below
	var message = Intent.Intent()
	message.setAction("android.intent.action.SEND")
	message.setType("text/plain")
	message.putExtra("android.intent.extra.TEXT", text)
	var chooser = Intent.createChooser(message, tr("SHARE_BUTTON"))
	if chooser == null or JavaClassWrapper.get_exception() != null:
		return false
	activity.startActivity(chooser)
	return JavaClassWrapper.get_exception() == null

## After a world's last level, on the map: "World 2 unlocked!", the world's name, the kitten cheering
## and "Let's go!" (emits next_pressed; the map then moves on to the new world).
func show_world_unlocked(world: int, name_key: String) -> void:
	current = "unlocked"
	_clear()
	_title(tr("WORLD_UNLOCKED") % world)
	var name_label := _label(name_key, 0)
	name_label.name = "WorldName"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", BOLD)
	name_label.add_theme_font_size_override("font_size", 56)
	_box.add_child(name_label)
	_box.add_child(_kitten("cheer"))
	_box.add_child(_row([_button("BTN_LETS_GO", "green", "play", next_pressed, 400)]))
	_open(0.2)

## Out of hearts. With `can_revive` (a rewarded ad is ready and not used yet in this attempt) a big
## green "Watch an ad to continue" button comes first; Retry and Map always stay (Retry is free).
func show_fail(can_revive := false) -> void:
	current = "fail"
	_clear()
	_title("RESULT_FAIL")
	_box.add_child(_kitten("sleepy"))
	if can_revive:
		var revive := _button("RESULT_REVIVE", "green", "ad", revive_pressed, 660)
		revive.name = "Revive"
		_box.add_child(_row([revive]))
	_box.add_child(_row([_button("RESULT_RETRY", "yellow", "replay", restart_pressed, 330),
		_button("RESULT_MAP", "red", "none", map_pressed, 300)]))
	_open(0.6)

## Android Back on the home page: ask before leaving the game.
func show_quit() -> void:
	current = "quit"
	_clear()
	_title("QUIT_TITLE")
	_box.add_child(_kitten("sleepy"))
	_box.add_child(_row([_button("BTN_STAY", "green", "none", settings_closed, 300, close),
		_button("BTN_LEAVE", "red", "none", quit_pressed, 300)]))
	_open(0.0)

## A short message with an OK button (e.g. "Play Games isn't available").
func show_notice(title_key: String, text_key: String) -> void:
	current = "notice"
	_clear()
	_title(title_key)
	_box.add_child(_kitten("idle"))
	var text := _label(text_key, 640)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(text)
	_box.add_child(_row([_button("BTN_OK", "green", "none", settings_closed, 300, close)]))
	_open(0.0)

## Cat Shop: one big cat at a time, arrows to look through them, and Buy / Choose below.
func show_cat_shop(index := -1) -> void:
	current = "shop"
	if index < 0:   # opening: start at the chosen cat
		index = CatSkins.ALL.find(CatSkins.find(SaveManager.chosen_cat()))
	_shop_index = posmod(index, CatSkins.ALL.size())
	var skin: Dictionary = CatSkins.ALL[_shop_index]
	_clear()
	_title("SHOP_TITLE")
	var purse := StatPill.new(COIN)
	purse.name = "Purse"
	purse.set_text(str(SaveManager.purse()))
	purse.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(purse)
	var cat := _kitten("cheer" if SaveManager.owns_cat(skin.id) else "idle")
	cat.custom_minimum_size = Vector2(400, 300)   # the star of this popup: bigger than usual
	var sprite: AnimatedSprite2D = cat.get_child(0)
	sprite.scale = Vector2(1.1, 1.1)
	sprite.position = Vector2(200, 295)
	CatSkins.apply(sprite, skin.id)
	var name_label := _label(skin.name, 0)
	name_label.name = "CatName"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", BOLD)
	var middle := VBoxContainer.new()
	middle.add_child(cat)
	middle.add_child(name_label)
	_box.add_child(_row([_arrow(-1), middle, _arrow(1)]))
	var main: PillButton
	if skin.id == SaveManager.chosen_cat():
		main = _button("BTN_CHOSEN", "green", "none", settings_closed, 330, func(): pass)
		main.disabled = true
	elif SaveManager.owns_cat(skin.id):
		main = _button("BTN_CHOOSE", "yellow", "none", settings_closed, 330, func():
			SaveManager.choose_cat(skin.id)
			show_cat_shop(_shop_index))
	elif not CatSkins.world_open(skin):   # locked: finish that world first
		main = _button(tr("SHOP_LOCKED") % skin.world, "brown", "none", settings_closed, 420, func(): pass)
		main.disabled = true
	elif SaveManager.purse() >= skin.price:
		main = _button(str(skin.price), "green", "coin", settings_closed, 330, func():
			SaveManager.buy_cat(skin.id)
			AudioManager.play_sfx("sfx_confetti")
			AudioManager.play_sfx("sfx_meow_happy")
			show_cat_shop(_shop_index))
	else:
		main = _button(tr("SHOP_NEED") % skin.price, "brown", "coin", settings_closed, 330, func(): pass)
		main.disabled = true
	main.name = "ShopMain"
	_box.add_child(_row([main, _button("BTN_DONE", "brown", "none", settings_closed, 260, close)]))
	_open(0.0)

func _arrow(step: int) -> TextureButton:
	var b := TextureButton.new()
	b.name = "Next" if step > 0 else "Previous"
	b.texture_normal = preload(UI + "round_brown_plain.png")
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(110, 110)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon := _icon(preload(UI + "icon_next.png"), 0, Color.WHITE)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 28; icon.offset_right = -28; icon.offset_top = 26; icon.offset_bottom = -30
	icon.flip_h = step < 0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	b.pressed.connect(func(): show_cat_shop(_shop_index + step))
	return b

## The 2x coins ad was watched: its button turns into "Coins doubled! 13 x 2 = 26" with a pop and coin sound.
## Not watched (`bonus` 0): the button just goes.
func show_doubled(bonus: int) -> void:
	var double := _box.find_child("Double", true, false)
	if double == null:
		return
	var row := double.get_parent()
	double.queue_free()
	if bonus > 0:
		var label := _label("", 620)
		label.name = "Bonus"
		label.text = tr("RESULT_DOUBLED") % [bonus, bonus * 2]   # "Coins doubled! 55 x 2 = 110"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 54)
		label.add_theme_color_override("font_color", Color(0.25, 0.55, 0.12))
		row.add_child(label)
		label.pivot_offset = Vector2(310, 35)
		label.scale = Vector2(0.6, 0.6)
		create_tween().tween_property(label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		AudioManager.play_sfx("sfx_coin", 1.2)
		var coins := _box.find_child("Coins", true, false)
		if coins:
			var pop := create_tween()
			pop.tween_property(coins, "scale", Vector2(1.25, 1.25), 0.12)
			pop.tween_property(coins, "scale", Vector2.ONE, 0.25)
	else:
		row.queue_free()
	_focus_first.call_deferred()

## The revive ad didn't play to the end: take its button away (Retry / Map stay).
func drop_revive() -> void:
	var revive := _box.find_child("Revive", true, false)
	if revive:
		revive.get_parent().queue_free()
	_focus_first.call_deferred()

func close() -> void:
	current = ""
	hide()

## Android Back while a popup is open. Returns false when nothing was open (the screen handles it).
func go_back() -> bool:
	match current:
		"pause": resume_pressed.emit()
		"settings":
			if _settings_from_pause:
				show_pause()
			else:
				close_settings()
		"quit", "notice", "shop": close()
		"unlocked": next_pressed.emit()
		"credits": show_settings(_settings_from_pause)
		"complete", "fail": map_pressed.emit()
		_: return false
	return true

# --- Pieces -------------------------------------------------------------------------------------

func _clear() -> void:
	for child in _box.get_children() + _stars.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	_stars.hide()

func _title(key: String) -> void:
	var sign := TextureRect.new()
	sign.texture = SIGN
	sign.custom_minimum_size = Vector2(620, 162)
	sign.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var label := Label.new()
	label.name = "Title"
	label.text = key
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", BOLD)
	label.add_theme_font_size_override("font_size", 64 if tr(key).length() <= 10 else 54)   # long titles fit the sign
	label.add_theme_color_override("font_color", Color(1, 0.95, 0.78))
	label.add_theme_color_override("font_outline_color", BROWN)
	label.add_theme_constant_override("outline_size", 18)
	sign.add_child(label)
	_box.add_child(sign)

## A pill button. It emits `pressed` when tapped, or calls `action` instead when one is given.
func _button(key: String, colour: String, symbol: String, pressed: Signal, width: float, action := Callable()) -> PillButton:
	var b := PillButton.new()
	b.name = key
	b.text = key
	b.colour = colour
	b.symbol = symbol
	b.custom_minimum_size = Vector2(width, 118)
	b.pressed.connect(action if action.is_valid() else pressed.emit)
	return b

func _label(key: String, width: float) -> Label:
	var label := Label.new()
	label.text = key
	label.custom_minimum_size = Vector2(width, 0)
	label.add_theme_font_size_override("font_size", 46)
	label.add_theme_color_override("font_color", BROWN)
	return label

func _row(items: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	for item in items:
		row.add_child(item)
	return row

## The game's own kitten, playing an animation, standing in a small space of its own.
func _kitten(animation: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(300, 220)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var cat := AnimatedSprite2D.new()
	cat.sprite_frames = CAT
	cat.play(animation)
	cat.scale = Vector2(0.78, 0.78)
	cat.offset = Vector2(0, -131)
	cat.position = Vector2(150, 215)
	CatSkins.apply(cat)
	holder.add_child(cat)
	return holder

func _score(coins: int, coin_total: int, has_yarn: bool) -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 14)
	coin_row.add_child(_icon(COIN, 82, Color.WHITE))
	var label := Label.new()
	label.name = "Coins"
	label.text = "%d / %d" % [coins, coin_total]
	label.add_theme_font_size_override("font_size", 64)
	label.add_theme_color_override("font_color", BROWN)
	coin_row.add_child(label)
	column.add_child(coin_row)
	var yarn_row := HBoxContainer.new()
	yarn_row.add_theme_constant_override("separation", 14)
	yarn_row.add_child(_icon(YARN, 82, Color.WHITE if has_yarn else Color(0.25, 0.22, 0.2, 0.35)))
	var yarn_label := Label.new()
	yarn_label.text = "YARN_FOUND" if has_yarn else "YARN_MISSED"
	yarn_label.add_theme_font_size_override("font_size", 40)
	yarn_label.add_theme_color_override("font_color", BROWN if has_yarn else Color(0.55, 0.45, 0.38))
	yarn_row.add_child(yarn_label)
	column.add_child(yarn_row)
	return column

const HEART := preload("res://assets/art/objects/heart_full.png")

## The star challenges of the level just finished: done (bright, with a tick) or not (pale), the new
## ones pop with "+10". The time badge shows this run's time and the target, e.g. "1:12 / 1:40".
func _challenge_row() -> Control:
	var row := HBoxContainer.new()
	row.name = "Challenges"
	row.add_theme_constant_override("separation", 18)
	var done := SaveManager.challenges(GameState.current_level_id)
	for c in GameState.CHALLENGES:
		var badge := VBoxContainer.new()
		badge.name = "Challenge_" + c
		badge.alignment = BoxContainer.ALIGNMENT_CENTER
		badge.add_theme_constant_override("separation", 0)
		var on: bool = c in done
		var pic: Control
		if c == "time":
			pic = Clock.new()
			pic.custom_minimum_size = Vector2(58, 58)
			pic.modulate = Color.WHITE if on else Color(1, 1, 1, 0.3)
		else:
			pic = _icon(COIN if c == "coins" else HEART, 58, Color.WHITE if on else Color(0.3, 0.27, 0.25, 0.35))
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.add_child(pic)
		var text := Label.new()
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 24)
		text.add_theme_color_override("font_color", BROWN if on else Color(0.55, 0.45, 0.38))
		if c == "time":
			text.text = "%s / %s" % [_clock(GameState.play_time), _clock(GameState.par_time)]
		else:
			text.text = "CHALLENGE_" + c.to_upper()
		if c in GameState.new_challenges:
			text.text = "+%d  " % GameState.CHALLENGE_COINS + tr(text.text)
			text.add_theme_color_override("font_color", Color(0.25, 0.55, 0.12))
			badge.pivot_offset = Vector2(60, 40)
			badge.scale = Vector2(0.5, 0.5)
			var pop := create_tween()
			pop.tween_interval(1.2)
			pop.tween_property(badge, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		badge.add_child(text)
		row.add_child(badge)
	return row

static func _clock(seconds: float) -> String:
	var s := int(ceilf(seconds))
	return "%d:%02d" % [s / 60, s % 60]

## A small drawn clock face for the time challenge (no extra art).
class Clock extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 3.0
		draw_circle(c, r, Color(0.36, 0.2, 0.1))
		draw_circle(c, r - 4.0, Color(1.0, 0.9, 0.55))
		draw_line(c, c + Vector2(0, -r * 0.6), Color(0.36, 0.2, 0.1), 4.0, true)
		draw_line(c, c + Vector2(r * 0.45, 0), Color(0.36, 0.2, 0.1), 4.0, true)
		draw_circle(c, 3.5, Color(0.36, 0.2, 0.1))

func _icon(texture: Texture2D, size: float, tint: Color) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(size, size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = tint
	return icon

func _open(delay: float) -> void:
	if visible and delay == 0.0:   # switching popups (pause <-> settings): no re-entrance animation
		_panel.scale = Vector2.ONE
		_focus_first.call_deferred()
		return
	modulate.a = 0.0
	show()
	_panel.pivot_offset = _panel.size * 0.5
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 1.0, 0.25).set_delay(delay)
	_panel.scale = Vector2(0.85, 0.85)
	t.tween_property(_panel, "scale", Vector2.ONE, 0.3).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_focus_first.call_deferred()

func _focus_first() -> void:
	var first := _box.find_children("*", "PillButton", true, false)
	if not first.is_empty():
		first[0].grab_focus()
