class_name KittenGuide
extends CanvasLayer
## The kitten explains the game (owners, 23 Dec 2026: "an app tour and a first-time how to play, with
## the cute cat"). No new art: our own kitten frames (in the chosen Cat Shop colour), a cream speech
## bubble and the UI kit's yellow ring.
##
## Two uses:
##  - tour(steps): the home page tour. The screen dims, a pulsing ring circles the button the kitten
##    talks about, tap anywhere for the next step, "Skip" ends it. Await `finished`.
##  - hint(text): a small bubble at the top of the screen during play, gone after a few seconds.
##    It never blocks the game or touches (mouse_filter IGNORE).

signal finished

const CAT := preload("res://assets/art/characters/cat/cat_frames.tres")
const BOLD := preload("res://assets/fonts/Fredoka-Bold.ttf")
const BROWN := Color(0.36, 0.2, 0.1)
const CREAM := Color(1.0, 0.97, 0.88)
const HINT_TIME := 4.5   ## s a hint stays on screen
const HINT_BG_ALPHA := 0.62   ## how solid the hint bubble's cream is (1 = solid)
const TOUR_BG_ALPHA := 0.72   ## the home tour's bubble

var _steps: Array = []
var _step := -1
var _dim: ColorRect
var _ring: Ring
var _ring_tween: Tween
var _bubble: PanelContainer
var _text: Label
var _kitten: AnimatedSprite2D
var _kitten_holder: Control
var _skip: Button
var _hint_timer: Timer

func _ready() -> void:
	layer = 50   # over the HUD and popups
	process_mode = Node.PROCESS_MODE_ALWAYS

# --- Tour --------------------------------------------------------------------------------------

## Each step: {"text": translation key, "target": a Control to circle (or null), "pose": "idle"/"cheer"}.
func tour(steps: Array) -> void:
	_steps = steps
	_dim = ColorRect.new()
	_dim.color = Color(0.1, 0.06, 0.04, 0.55)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP   # the buttons below can't be tapped during the tour
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # after add_child: sized to the screen
	_ring = Ring.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	_make_bubble(true)
	_skip = Button.new()
	_skip.name = "Skip"
	_skip.text = "TOUR_SKIP"
	_skip.flat = true
	_skip.add_theme_font_override("font", BOLD)
	_skip.add_theme_font_size_override("font_size", 40)
	_skip.add_theme_color_override("font_color", CREAM)
	_skip.add_theme_color_override("font_outline_color", BROWN)
	_skip.add_theme_constant_override("outline_size", 10)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_skip.position = Vector2(40, 24)
	_skip.pressed.connect(_end)
	add_child(_skip)
	next_step()

func next_step() -> void:
	_step += 1
	if _step >= _steps.size():
		_end()
		return
	AudioManager.play_sfx("sfx_button")
	var step: Dictionary = _steps[_step]
	_text.text = tr(step.text)
	_kitten.play(step.get("pose", "idle"))
	var target: Control = step.get("target")
	_ring.visible = target != null and is_instance_valid(target)
	if not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	if _ring.visible:
		var r := target.get_global_rect().grow(28.0)
		var side := maxf(r.size.x, r.size.y)
		_ring.size = Vector2(side, side)
		_ring.position = r.get_center() - _ring.size * 0.5
		_ring.pivot_offset = _ring.size * 0.5
		if _ring_tween:
			_ring_tween.kill()
		_ring_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_ring_tween.tween_property(_ring, "scale", Vector2(1.12, 1.12), 0.5)
		_ring_tween.tween_property(_ring, "scale", Vector2.ONE, 0.5)
		# the bubble goes on the other half of the screen from the button
		var above := r.get_center().y > screen.y * 0.5
		_place_bubble(Vector2(screen.x * 0.5, screen.y * (0.3 if above else 0.68)))
	else:
		_place_bubble(screen * 0.5)

func _on_dim_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		next_step()

func _end() -> void:
	if _ring_tween:
		_ring_tween.kill()
	finished.emit()
	queue_free()

# --- Hints during play -------------------------------------------------------------------------

## A short bubble at the top of the screen; a new hint replaces the one showing.
func hint(text_key: String) -> void:
	if _bubble == null:
		_make_bubble(false)
		_hint_timer = Timer.new()
		_hint_timer.one_shot = true
		_hint_timer.timeout.connect(func(): _fade(false))
		add_child(_hint_timer)
	_text.text = tr(text_key)
	_kitten.play("cheer")
	var screen := get_viewport().get_visible_rect().size
	_place_bubble(Vector2(screen.x * 0.5, 230.0))
	_fade(true)
	_hint_timer.start(HINT_TIME)

func _fade(show: bool) -> void:
	var t := create_tween()
	t.tween_property(_bubble, "modulate:a", 1.0 if show else 0.0, 0.25)

# --- The bubble with the kitten ---------------------------------------------------------------

func _make_bubble(big: bool) -> void:
	_bubble = PanelContainer.new()
	_bubble.name = "Bubble"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	# see-through "frosted" bubbles (owners, 23 Dec 2026): the level / home page shows behind them.
	# The tour's is a little more solid, as the dimmed screen behind it is darker.
	box.bg_color = Color(CREAM, TOUR_BG_ALPHA if big else HINT_BG_ALPHA)
	box.border_color = Color(1.0, 0.99, 0.94, 0.95)   # a soft cream edge
	box.set_border_width_all(6)
	box.set_corner_radius_all(40)
	box.content_margin_left = 28
	box.content_margin_right = 40
	box.content_margin_top = 18
	box.content_margin_bottom = 18
	box.shadow_color = Color(0, 0, 0, 0.1)
	box.shadow_size = 10
	_bubble.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 22)
	_bubble.add_child(row)
	_kitten_holder = Control.new()
	_kitten_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kitten_holder.custom_minimum_size = Vector2(190, 170) if big else Vector2(130, 115)
	_kitten = AnimatedSprite2D.new()
	_kitten.sprite_frames = CAT
	_kitten.scale = Vector2(0.62, 0.62) if big else Vector2(0.42, 0.42)
	_kitten.offset = Vector2(0, -131)
	_kitten.position = Vector2(_kitten_holder.custom_minimum_size.x * 0.5, _kitten_holder.custom_minimum_size.y - 4)
	CatSkins.apply(_kitten)
	_kitten_holder.add_child(_kitten)
	row.add_child(_kitten_holder)
	_text = Label.new()
	_text.name = "Text"
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(760, 0) if big else Vector2(640, 0)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text.add_theme_font_override("font", BOLD)
	_text.add_theme_font_size_override("font_size", 44 if big else 36)
	_text.add_theme_color_override("font_color", BROWN)
	row.add_child(_text)
	if big:
		var tap := Label.new()
		tap.name = "TapHint"
		tap.text = "TOUR_TAP"
		tap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tap.add_theme_font_size_override("font_size", 26)
		tap.add_theme_color_override("font_color", Color(BROWN, 0.6))
		tap.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(tap)
	_bubble.modulate.a = 1.0 if big else 0.0
	add_child(_bubble)

func _place_bubble(centre: Vector2) -> void:
	_bubble.reset_size()
	await get_tree().process_frame   # its size is known after one frame
	if is_instance_valid(_bubble):
		_bubble.position = centre - _bubble.size * 0.5


## The pulsing circle around the button the kitten talks about: a thick yellow ring with a brown edge.
class Ring extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 8.0
		draw_arc(c, r, 0.0, TAU, 64, Color(0.36, 0.2, 0.1), 16.0, true)
		draw_arc(c, r, 0.0, TAU, 64, Color(1.0, 0.82, 0.2), 9.0, true)
