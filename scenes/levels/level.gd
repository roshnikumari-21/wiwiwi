class_name Level
extends Node2D
## Base script for every level. Puts the cat at the spawn point, fits the camera to the level's ground,
## and runs the level rules: hearts, checkpoints, the goal and stars.
## Each real level inherits level_base.tscn and only adds terrain and objects.

@export var level_id: String = ""            ## must match an id in the level catalog
@export var extra_sky: float = 700.0         ## how far the camera may look above the highest ground
@export var fall_margin: float = 400.0       ## falling this far below the lowest ground = fell in a pit
## The world's look and music. The ground blocks carry the same theme (they're built in the editor).
@export_enum("meadow", "town", "forest", "snow", "sand", "night", "volcano", "space", "ocean", "manor", "garden") var theme: String = "meadow"
## A special sky for one level: "aurora" = World 4's night with the northern lights and heavy snowfall;
## "sunset" = World 5's warm golden-pink evening; "sandstorm" = World 5's hazy orange storm, sand blowing;
## "cloudy" = World 6's cloudy night (the sky and background darker); "dawn" = World 6's finale, the night
## sky turning pink as the sun comes.
@export_enum("day", "aurora", "sunset", "sandstorm", "cloudy", "dawn") var sky: String = "day"

const THEMES := {
	"meadow": {"music": "mus_world1", "background": null},   # level_base.tscn already has the meadow
	"town": {"music": "mus_world2", "background": preload("res://scenes/levels/backgrounds/town_background.tscn")},
	"forest": {"music": "mus_world3", "background": preload("res://scenes/levels/backgrounds/forest_background.tscn")},
	"snow": {"music": "mus_world4", "background": preload("res://scenes/levels/backgrounds/snow_background.tscn")},
	"sand": {"music": "mus_world5", "background": preload("res://scenes/levels/backgrounds/sand_background.tscn")},
	# World 6 Moonlight Night: the meadow / town / forest ground under a night sky (no new ground art)
	"night": {"music": "mus_world6", "background": preload("res://scenes/levels/backgrounds/night_background.tscn")},
	"volcano": {"music": "mus_world7", "background": preload("res://scenes/levels/backgrounds/volcano_background.tscn")},
	"space": {"music": "mus_world8", "background": preload("res://scenes/levels/backgrounds/space_background.tscn")},
	"ocean": {"music": "mus_world9", "background": preload("res://scenes/levels/backgrounds/ocean_background.tscn")},
	# World 10 Spooky Manor: the pumpkin garden (10-1, 10-2), then inside the mansion
	"garden": {"music": "mus_world10", "background": preload("res://scenes/levels/backgrounds/garden_background.tscn")},
	"manor": {"music": "mus_world10", "background": preload("res://scenes/levels/backgrounds/manor_background.tscn")},
}
## World 6 at night: the ground deep moonlit blue, the things in the level (coins, hazards, enemies,
## water) a little less dark so they stay easy to see, and the cat left as she is, so she stands out.
const NIGHT_GROUND := Color(0.46, 0.52, 0.82)
const NIGHT_OBJECTS := Color(0.72, 0.77, 0.98)
const NIGHT_GLOW := Color(1.45, 1.4, 1.55)   ## on top of NIGHT_OBJECTS: brighter than day, a soft glow

## World 8 space: LOW GRAVITY (1 = normal; ~0.62 = a full jump ~480 px, floaty). Set by the builder.
@export_range(0.3, 1.0) var gravity: float = 1.0
## How long her energy lasts, × (World 8: 1.35 — its levels are long and floaty; owners, 28 Dec 2026:
## "she got tired too early").
@export_range(0.5, 2.0) var stamina: float = 1.0

@onready var player: Player = $Player
@onready var camera: Camera2D = $Player/Camera
@onready var spawn: Marker2D = $PlayerSpawn
@onready var terrain: Node2D = $Terrain
@onready var hud: Hud = $Hud/SafeArea/Hud
@onready var touch_controls: Control = $Hud/SafeArea/TouchControls

var bounds: Rect2
var _fall_line: float
var _respawn_point: Vector2
var _over := false   ## true once the level is won or lost
const HURT_PAUSE := 0.7  ## seconds of the hurt pose before she reappears at the flag
const SINK_PAUSE := 0.8  ## seconds of sinking after a splash before she reappears at the flag

func _ready() -> void:
	_hide_edge_walls()
	bounds = _terrain_bounds()
	camera.limit_left = int(bounds.position.x)
	camera.limit_right = int(bounds.end.x)
	camera.limit_top = int(bounds.position.y - extra_sky)
	camera.limit_bottom = int(bounds.end.y)
	_fall_line = bounds.end.y + fall_margin

	Events.checkpoint_reached.connect(func(point: Vector2): _respawn_point = point)
	if level_id == "w1_01" and not SaveManager.get_setting("hints_done"):
		_start_hints()
	_find_firsts()
	_setup_darkness()
	Events.player_hurt.connect(_on_hurt)
	Events.player_fell_in_water.connect(_on_fell_in_water)
	Events.enemy_stomped.connect(_stomp_coin)
	for goal in get_tree().get_nodes_in_group("goal"):
		goal.reached.connect(_on_goal_reached.bind(goal))
	hud.restart_pressed.connect(restart)
	hud.next_pressed.connect(_go_next)
	hud.map_pressed.connect(func(): SceneTransition.change_scene("res://ui/screens/level_map.tscn"))
	hud.home_pressed.connect(func(): SceneTransition.change_scene("res://ui/screens/main_menu.tscn"))
	hud.revived.connect(_revive)

	var look: Dictionary = THEMES[theme]
	if look.background:
		var old := $Background
		remove_child(old)
		old.queue_free()
		var background: Node = look.background.instantiate()
		background.name = "Background"
		if sky == "aurora":
			_aurora_night(background)
		elif sky == "sunset":
			_sunset(background)
		elif sky == "cloudy":
			_cloudy(background)
		elif sky == "dawn":
			_dawn(background)
		elif sky == "sandstorm":
			_sandstorm(background)
		add_child(background)
	AudioManager.play_music(look.music)
	if theme == "night":
		# World 6's own ground is painted at night; older ground dressed as night gets the moonlit tint
		if not terrain.get_children().any(func(b): return b is GroundBlock and b.theme == "night"):
			terrain.modulate = NIGHT_GROUND
		var objects := get_node_or_null("Objects")
		if objects:
			objects.modulate = NIGHT_OBJECTS
			for node in objects.find_children("*", "", true, false):
				if node.scene_file_path.ends_with("water.tscn"):
					node.theme = "night"   # a dark pond with silver moon glints
				elif node.scene_file_path.ends_with("checkpoint.tscn"):
					node.look = "lantern"   # the night checkpoint: a paper lantern that lights up
				elif node is Slime or node is Bat or node.scene_file_path.ends_with("mushroom.tscn") or node.scene_file_path.ends_with("moonbeam.tscn"):
					node.modulate = NIGHT_GLOW   # slimes and mushrooms glow softly at night
	var coin_total := get_tree().get_nodes_in_group("coins").size()
	for crate in get_tree().get_nodes_in_group("coin_crates"):   # coins hidden in bump crates count too
		coin_total += crate.coins
	GameState.begin_attempt(level_id, coin_total)
	GameState.par_time = _par_time()
	_respawn_point = spawn.global_position
	if gravity < 1.0:
		player.set_low_gravity(gravity)
	player.energy_seconds *= stamina
	player.energy = 1.0   # always a full bowl at the start (owners, 30 Dec 2026)
	Events.energy_changed.emit(player.energy)
	_respawn()

func _physics_process(_delta: float) -> void:
	if not _over and not player.frozen and player.global_position.y > _fall_line:
		_on_fell()

## Fell in a pit: lose a heart. Back to the last flag if any hearts are left, otherwise the level is lost.
func _on_fell() -> void:
	AudioManager.play_sfx("sfx_hurt")
	if GameState.lose_heart():
		_respawn()
	else:
		_fail()

## Water in a pit: a splash, she sinks out of sight, then the same rule as a pit fall.
func _on_fell_in_water() -> void:
	if _over:
		return
	player.sink()
	await get_tree().create_timer(SINK_PAUSE).timeout
	if not _over:
		_on_fell()

## Spikes or an enemy: lose a heart, a short hurt pose, then back to the last flag (or the level is lost).
func _on_hurt() -> void:
	if _over or not player.can_be_hurt():
		return
	player.knock_back()
	AudioManager.play_sfx("sfx_hurt")
	Fx.spawn(player, &"heart", player.global_position + Vector2(0, -170), 0.55)
	if GameState.lose_heart():
		await get_tree().create_timer(HURT_PAUSE).timeout
		if not _over:
			_respawn()
	else:
		_fail()

func _fail() -> void:
	_over = true
	touch_controls.hide()
	player.give_up()
	Events.level_failed.emit()

## The revive ad was watched: one heart back, the level music again, and she reappears at the last flag.
func _revive() -> void:
	_over = false
	GameState.hearts = 1
	Events.hearts_changed.emit(GameState.hearts)
	touch_controls.show()
	AudioManager.play_music(THEMES[theme].music)
	_respawn()

func _on_goal_reached(goal: Node) -> void:
	if _over:
		return
	_over = true
	touch_controls.hide()
	var level_data := GameState.current_level()
	await goal.play_reunion(player, level_data != null and level_data.is_reunion)
	Events.level_completed.emit(GameState.stars(), GameState.coins, GameState.coin_total, GameState.has_yarn)

# --- How to play: the kitten's hints in level 1-1 (first time only) ------------------------------
## (x the cat passes, text). Positions follow level 1-1: coins 500, spikes 950, first pond 1400,
## milk 2250, flag 3000, floating steps 3750, slime 4200, the yarn high up 4440, the plank 4945.
const HINTS := [
	[120.0, "HINT_MOVE"],
	[380.0, "HINT_JUMP"],
	[760.0, "HINT_SPIKES"],
	[1200.0, "HINT_WATER"],
	[2050.0, "HINT_MILK"],
	[2800.0, "HINT_FLAG"],
	[3650.0, "HINT_YARN"],
	[4020.0, "HINT_SLIME"],
	[4750.0, "HINT_PLANK"],
	[5250.0, "HINT_GOAL"],
]
var _guide: KittenGuide
var _next_hint := 0

func _start_hints() -> void:
	_guide = KittenGuide.new()
	_guide.name = "Hints"
	add_child(_guide)
	var hurt_hint := func():
		if _guide and not _over:
			_guide.hint("HINT_HEARTS")
	Events.player_hurt.connect(hurt_hint, CONNECT_ONE_SHOT)
	Events.level_completed.connect(func(_s, _c, _t, _y): SaveManager.set_setting("hints_done", true), CONNECT_ONE_SHOT)

## The first time each new thing comes on screen in any level, the kitten says what it is
## (owners, 23 Dec 2026: "how to play" for the later worlds too). Seen ones are remembered.
const FIRST_AHEAD := 900.0   ## px in front of the cat a thing counts as "coming"
const FIRST_GAP := 6.0       ## s at least between two of these hints
var _firsts: Array = []      ## [node, hint key] still to explain in this level
var _last_first := -100.0

## What each object is, for its hint (or "" for nothing new).
func _first_key(node: Node) -> String:
	var scene := node.scene_file_path.get_file().get_basename()
	match scene:
		"mushroom": return "FIRST_CUSHION" if node.get("look") == "cushion" else "FIRST_MUSHROOM"
		"crumble_tile": return "FIRST_CRUMBLE"
		"gate_switch": return "FIRST_BOOKCASE" if node.get("look") == "books" else ""
		"crusher": return "FIRST_CLOCK" if node.get("look") == "clock" else ""
		"falling_platform": return "FIRST_BOOKS" if node.get("books") else ""
		"hopper_slime": return "FIRST_HOPPER"
		"bump_crate": return "FIRST_CRATE"
		"hedgehog": return "FIRST_HEDGEHOG"
		"crystal_alien": return "FIRST_CRYSTAL"
		"penguin": return "FIRST_PENGUIN"
		"mole": return "FIRST_MOLE"
		"bat": return "FIRST_BAT"
		"moonbeam": return "FIRST_MOONBEAM"
		"dark_zone": return "FIRST_DARK"
		"fire_vent": return "FIRST_VENT"
		"pumpkin_slime": return "FIRST_PUMPKIN"
		"spider": return "FIRST_SPIDER"
		"chandelier": return "FIRST_CHANDELIER"
		"shy_ghost": return "FIRST_GHOST"
		"haunted_book": return "FIRST_BOOK"
		"magic_mirror": return "FIRST_MIRROR"
		"ghost_board": return "FIRST_BOARD"
		"giant_ghost": return "FIRST_CHASE"
		"ember_hopper": return "FIRST_EMBER"
		"black_hole": return "FIRST_BLACK_HOLE"
		"saucer": return "FIRST_SAUCER"
		"boost_ring": return "FIRST_RING"
		"swim_zone": return "FIRST_SWIM"
		"air_bubble": return "FIRST_AIR"
		"jellyfish": return "FIRST_JELLY"
		"pufferfish": return "FIRST_PUFFER"
		"bubble_stream": return "FIRST_STREAM"
		"water_current": return "FIRST_RIDE" if node.get("ride") else "FIRST_CURRENT"
		"urchin": return "FIRST_URCHIN"
		"trench": return "FIRST_TRENCH"
		"guardian": return {"pearl": "FIRST_PEARL_SLIME", "king": "FIRST_KING"}.get(node.get("look"), "")
		"sea_anchor": return "FIRST_ANCHOR"
		"pearl": return "FIRST_PEARL"
		"driftwood": return "FIRST_RAFT"
		"yarn_ball_pickup": return "FIRST_YARN_BALL"
		"pinecone": return "FIRST_FALL_" + String(node.get("look")).to_upper()   # cone / icicle / coconut
		"ground_block":
			var ground: String = node.get("theme")
			if ground == "ice":
				return "FIRST_ICE"
			if ground == "quicksand":
				return "FIRST_QUICKSAND"
	return ""

func _find_firsts() -> void:
	var seen: Array = SaveManager.get_setting("seen_hints")
	var keys := {}
	for node in find_children("*", "", true, false):
		if node.scene_file_path == "" or node == player:
			continue
		var key := _first_key(node)
		if key != "" and key not in seen and not keys.has(key):
			keys[key] = true
			_firsts.append([node, key])

func _check_firsts() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_first < FIRST_GAP:
		return
	var x := player.global_position.x
	for i in _firsts.size():
		if not is_instance_valid(_firsts[i][0]):   # (already gone: a crate broken, a pickup taken)
			continue
		var node: Node2D = _firsts[i][0]
		var dx := node.global_position.x - x
		if dx > -200.0 and dx < FIRST_AHEAD:
			var key: String = _firsts[i][1]
			_firsts.remove_at(i)
			if _guide == null:
				_guide = KittenGuide.new()
				_guide.name = "Hints"
				add_child(_guide)
			_guide.hint(key)
			_last_first = now
			var seen: Array = SaveManager.get_setting("seen_hints").duplicate()
			seen.append(key)
			SaveManager.set_setting("seen_hints", seen)
			return

## The level's target time for the "time" challenge: the run along the level at full speed, times
## PAR_FACTOR for jumps, planks and waiting on enemies, rounded up to 5 s. (Owners can tune it.)
const PAR_FACTOR := 2.4

func _par_time() -> float:
	var run := bounds.size.x / maxf(player.run_speed, 1.0)
	return ceilf(run * PAR_FACTOR / 5.0) * 5.0

# --- World 6: darker stretches ------------------------------------------------------------------
## Inside a DarkZone the screen dims to night blue, but never fully: a soft glow around the cat, lit
## lanterns and firefly swarms light the way, and every hazard, enemy and coin keeps a small glow of
## its own, so a player can always see what's dangerous (fair-play, §3; checked on the M11).
const DARK_MAX := 0.82       ## how dark at most (1 = black)
const DARK_FADE := 1.0       ## per second: how fast it dims / brightens at a stretch's edges
const CAT_LIGHT := 340.0     ## px of light around the cat
const SMALL_GLOW := 120.0    ## px of glow around each hazard / enemy / coin
const MAX_LIGHTS := 32
const PLATFORM_GLOW := 190.0   ## px of glow around a moonbeam, plank or crumbling tile (where she lands)
const GLOWS := ["fire_vent", "ember_hopper", "black_hole", "saucer", "boost_ring", "spikes", "pinecone", "hedgehog", "crystal_alien", "mushroom", "moonbeam", "moving_platform", "crumble_tile", "bump_crate", "milk_bowl"]
const PLATFORMS := ["moonbeam", "moving_platform", "crumble_tile"]
var _dark_zones: Array = []
var _glow_nodes: Array = []   ## [node, glow radius]: what keeps a glow in the dark, in priority order
var _dark_rect: ColorRect
var _dark := 0.0

func _setup_darkness() -> void:
	_dark_zones = get_tree().get_nodes_in_group("dark_zone")
	if _dark_zones.is_empty():
		return
	var dangers := []
	var shiny := []   # the yarn, then coins
	for node in $Objects.find_children("*", "", true, false):
		var kind: String = node.scene_file_path.get_file().get_basename()
		if kind == "golden_yarn":
			shiny.push_front([node, SMALL_GLOW])
		elif node.is_in_group("coins"):
			shiny.append([node, SMALL_GLOW])
		elif node is Slime or node is Bat or kind in GLOWS:
			dangers.append([node, PLATFORM_GLOW if kind in PLATFORMS else SMALL_GLOW])
	_glow_nodes = dangers + shiny
	var layer := CanvasLayer.new()
	layer.name = "Darkness"
	layer.layer = 1
	add_child(layer)
	$Hud.layer = maxi($Hud.layer, 2)   # the HUD stays on top of the dark
	_dark_rect = ColorRect.new()
	_dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/levels/backgrounds/darkness.gdshader")
	if theme == "volcano":   # inside the mountain: a warm, smoky dark, not night blue
		mat.set_shader_parameter("night", Vector3(0.09, 0.03, 0.05))
	elif theme == "space":   # inside the space station: a deep violet dark
		mat.set_shader_parameter("night", Vector3(0.06, 0.03, 0.12))
	_dark_rect.material = mat
	_dark_rect.visible = false
	layer.add_child(_dark_rect)

## True while the cat is in a darker stretch.
func in_dark() -> bool:
	var x := player.global_position.x
	for zone in _dark_zones:
		if is_instance_valid(zone) and zone.contains_x(x):
			return true
	return false

func _update_darkness(delta: float) -> void:
	_dark = move_toward(_dark, DARK_MAX if in_dark() else 0.0, delta * DARK_FADE)
	_dark_rect.visible = _dark > 0.001
	if not _dark_rect.visible:
		return
	var screen := get_viewport().get_visible_rect().size
	_dark_rect.size = screen
	var view := Rect2(Vector2.ZERO, screen)
	var lights: Array[Vector4] = []
	var cat := player.get_global_transform_with_canvas().origin + Vector2(0, -60)
	lights.append(Vector4(cat.x, cat.y, CAT_LIGHT, 1.0))
	for node in get_tree().get_nodes_in_group("night_light"):
		var r: float = node.get("light_radius")
		if r > 0.0:
			_add_light(lights, node, r, 1.0, view)
	# dangers and what she stands on first (they must always show), then the yarn, then coins
	for entry in _glow_nodes:
		if lights.size() >= MAX_LIGHTS:
			break
		if is_instance_valid(entry[0]):
			_add_light(lights, entry[0], entry[1], 0.75, view)
	var mat := _dark_rect.material as ShaderMaterial
	var packed := PackedVector4Array(lights.slice(0, MAX_LIGHTS))
	mat.set_shader_parameter("lights", packed)
	mat.set_shader_parameter("count", packed.size())
	mat.set_shader_parameter("dark", _dark)
	mat.set_shader_parameter("screen", screen)

func _add_light(lights: Array[Vector4], node: Node, radius: float, strength: float, view: Rect2) -> void:
	if lights.size() >= MAX_LIGHTS or not node is CanvasItem or not node.is_visible_in_tree():
		return
	var at: Vector2 = (node as CanvasItem).get_global_transform_with_canvas().origin
	if node.scene_file_path.ends_with("checkpoint.tscn"):
		at += Vector2(0, -110)   # the lantern hangs up on its post
	if view.grow(radius).has_point(at):
		lights.append(Vector4(at.x, at.y, radius, strength))

func _process(delta: float) -> void:
	if _dark_rect:
		_update_darkness(delta)
	if not _over and not get_tree().paused:
		GameState.play_time += delta
	if _guide:   # a hint never sits on top of a card or the pause menu
		_guide.visible = not hud.menu.visible
	if not _firsts.is_empty() and not _over and not hud.menu.visible and Engine.get_process_frames() % 6 == 0:
		_check_firsts()
	if _guide == null or _next_hint >= HINTS.size() or _over or level_id != "w1_01" or SaveManager.get_setting("hints_done"):
		return
	if player.global_position.x >= HINTS[_next_hint][0]:
		var key: String = HINTS[_next_hint][1]
		if key == "HINT_MOVE" and not OS.has_feature("mobile"):
			key = "HINT_MOVE_KEYS"   # on the PC: arrow keys and Space
		_guide.hint(key)
		_next_hint += 1

func _exit_tree() -> void:
	AudioManager.stop_purr()

func _respawn() -> void:
	player.respawn_at(_respawn_point)
	camera.reset_smoothing()
	camera.reset_physics_interpolation()

func _go_next() -> void:
	if GameState.map_walk_from == level_id:   # first time through: the map shows her walking on, then plays it
		GameState.map_auto_play = true
		SceneTransition.change_scene("res://ui/screens/level_map.tscn")
		return
	var next := GameState.catalog.next_after(level_id)
	if next:
		GameState.start_level(next.id)

## Squishing an enemy pops a coin out of it (owners, 27 Dec 2026): it hops up over the cat and into
## the purse. The level's total grows with it, so the "all coins" challenge never gets harder.
func _stomp_coin() -> void:
	if _over:
		return
	GameState.coin_total += 1
	var coin: Node2D = preload("res://scenes/objects/coin.tscn").instantiate()
	coin.position = player.global_position + Vector2(0, -150)
	coin.set_deferred("monitoring", false)   # it's hers already: no touching needed
	$Objects.add_child(coin)
	var t := coin.create_tween()
	t.tween_property(coin, "position:y", coin.position.y - 90.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func():
		if is_instance_valid(coin):
			Events.coin_collected.emit()
			AudioManager.play_coin()
			Fx.spawn(coin, &"coin", coin.global_position, 0.5)
			coin.queue_free())

## Play the level again from the start (fresh hearts, coins and flags).
func restart() -> void:
	SceneTransition.change_scene(scene_file_path)

## The level's two edge walls stay solid (she can't walk off the level) but aren't drawn: the
## camera stops at the ground's own ends instead (owners, 12 Nov 2026: the tall brown walls looked
## odd, and past them the next background showed).
func _hide_edge_walls() -> void:
	for wall_name in ["LeftWall", "RightWall"]:
		var wall := terrain.get_node_or_null(wall_name)
		if wall:
			wall.get_node("Art").hide()

## The rectangle covering all ground pieces (not the edge walls), so the camera never shows past
## the level's ends.
func _terrain_bounds() -> Rect2:
	var rect := Rect2()
	var first := true
	for piece in terrain.get_children():
		if piece is GroundBlock and not String(piece.name) in ["LeftWall", "RightWall"]:
			var r := Rect2(piece.global_position, piece.size)
			rect = r if first else rect.merge(r)
			first = false
	return rect

## The aurora night (set up before the background enters the tree): the far layer becomes the painted
## night picture (moon, northern lights behind the peaks; tools/art_pipeline/make_aurora_night.py) with
## its aurora gently rippling, the trees and the sky colour in moonlit blue, heavy snowfall, and the
## level itself a little bluer so it sits in the night (the cat and HUD stay easy to read).
func _aurora_night(background: Node) -> void:
	var far := background.get_node_or_null("Far")
	if far:
		far.texture = preload("res://assets/art/backgrounds/snow/bg_far_night.png")
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scenes/levels/backgrounds/aurora_night.gdshader")
		far.material = mat
	var mid := background.get_node_or_null("Mid")
	if mid:
		mid.modulate = Color(0.48, 0.53, 0.8)
	var sky_rect := background.get_node_or_null("Sky")
	if sky_rect:
		sky_rect.color = Color(0.1, 0.12, 0.26)
	var flakes := background.get_node_or_null("Snowfall/Flakes")
	if flakes:
		flakes.heavy = true
	var tint := CanvasModulate.new()
	tint.name = "NightTint"
	tint.color = Color(0.8, 0.84, 1.0)
	add_child(tint)

## The sunset (World 5's evening levels): the far picture's sky is repainted as a sunset gradient
## (sunset.gdshader) and its dunes warmed, the palms glow warm orange, and the level itself gets a soft golden light (the cat and HUD stay easy to read).
## World 6's finale "Dawn Home": the first light: a soft pink-violet sky, the moonlit hills and trees
## warmed with rose, a gentle warm tint over the level.
func _dawn(background: Node) -> void:
	var sky_rect := background.get_node_or_null("Sky")
	if sky_rect:
		sky_rect.color = Color(0.55, 0.42, 0.66)
	var far := background.get_node_or_null("Far")
	if far:
		far.modulate = Color(1.15, 0.86, 0.95)
	var mid := background.get_node_or_null("Mid")
	if mid:
		mid.modulate = Color(1.1, 0.88, 0.98)
	var tint := CanvasModulate.new()
	tint.name = "DawnTint"
	tint.color = Color(1.0, 0.95, 0.96)
	add_child(tint)

## World 6 "Cloudy Night": clouds over the moon: the sky, the far hills and the trees a shade darker
## and greyer (the ground and everything she meets keep their colours).
func _cloudy(background: Node) -> void:
	var sky_rect := background.get_node_or_null("Sky")
	if sky_rect:
		sky_rect.color = sky_rect.color.darkened(0.35)
	var far := background.get_node_or_null("Far")
	if far:
		far.modulate = Color(0.55, 0.57, 0.68)
	var mid := background.get_node_or_null("Mid")
	if mid:
		mid.modulate = Color(0.66, 0.68, 0.78)

func _sunset(background: Node) -> void:
	var sky_rect := background.get_node_or_null("Sky")
	if sky_rect:
		sky_rect.color = Color(0.86, 0.56, 0.72)   # the gradient's top, above the far picture
	var far := background.get_node_or_null("Far")
	if far:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scenes/levels/backgrounds/sunset.gdshader")
		far.material = mat
	var mid := background.get_node_or_null("Mid")
	if mid:
		mid.modulate = Color(1.0, 0.84, 0.72)
	var tint := CanvasModulate.new()
	tint.name = "SunsetTint"
	tint.color = Color(1.0, 0.93, 0.86)
	add_child(tint)

## The sandstorm (5-9): a dusty orange sky, the dunes and palms half lost in the haze, golden sand
## blowing sideways behind the level and a few faint fast gusts in front; the level a little dusty.
func _sandstorm(background: Node) -> void:
	var sky_rect := background.get_node_or_null("Sky")
	if sky_rect:
		sky_rect.color = Color(0.93, 0.7, 0.45)
	var far := background.get_node_or_null("Far")
	if far:
		far.modulate = Color(1.0, 0.72, 0.45, 0.55)   # the far dunes fade into the dust
	var mid := background.get_node_or_null("Mid")
	if mid:
		mid.modulate = Color(1.0, 0.8, 0.6, 0.85)
	var behind := CanvasLayer.new()   # between the background and the level (like the snowfall)
	behind.layer = -1
	var sand := CPUParticles2D.new()
	sand.set_script(preload("res://scenes/levels/backgrounds/sandstorm.gd"))
	behind.add_child(sand)
	background.add_child(behind)
	var front := CanvasLayer.new()   # faint gusts over the level, under the HUD
	front.layer = 1
	$Hud.layer = 2
	var gusts := CPUParticles2D.new()
	gusts.set_script(preload("res://scenes/levels/backgrounds/sandstorm.gd"))
	gusts.gust = true
	front.add_child(gusts)
	background.add_child(front)
	var tint := CanvasModulate.new()
	tint.name = "DustTint"
	tint.color = Color(1.0, 0.92, 0.82)
	add_child(tint)
