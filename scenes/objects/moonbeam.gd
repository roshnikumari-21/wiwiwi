@tool
extends StaticBody2D
## World 6's new hazard: a MOONBEAM platform, a slab of solid moonlight (owners' plan, 24 Dec 2026).
## It's solid only while the moon shines on it. Every few seconds a cloud drifts over the moon:
##   SOLID (on_time) -> WARNING: it flickers and dims (warn_time, still solid) -> GONE: faint and
##   see-through, the cat falls through (off_time) -> SOLID again.
## Fair-play (§3): the warning always comes first, and the timing never changes, so it can be learnt.
## `offset` shifts this platform's cycle, so a row of moonbeams can come and go one after another.
## Drawn in code (no picture): a pale silver slab with a soft glow and a few twinkling sparkles.
## Origin = the middle of its top surface. One-way: she can jump up through it from below.

enum State { SOLID, WARNING, GONE }

@export var width: float = 260.0:
	set(value):
		width = value
		_shape()
		queue_redraw()
@export var on_time: float = 5.0      ## s solid in full moonlight
@export var warn_time: float = 1.2    ## s flickering (still solid): the cloud is coming
@export var off_time: float = 1.2     ## s gone (the cat falls through)
@export var offset: float = 0.0       ## s: where in its cycle this one starts
@export var always_on: bool = false   ## a moonbeam that never fades (to teach them gently)

const THICK := 42.0
const SILVER := Color(0.86, 0.9, 1.0)
const DEEP := Color(0.55, 0.62, 0.92)
const GLOW := Color(0.75, 0.82, 1.0)

var state := State.SOLID
var _time := 0.0
var _flicker := 1.0
var _shape_node: CollisionShape2D

func _ready() -> void:
	_shape()
	_time = fposmod(offset, cycle())
	if not Engine.is_editor_hint():
		_apply(_state_at(_time))

func cycle() -> float:
	return on_time + warn_time + off_time

func _state_at(t: float) -> State:
	if always_on or t < on_time:
		return State.SOLID
	if t < on_time + warn_time:
		return State.WARNING
	return State.GONE

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time = fposmod(_time + delta, cycle())
	var now := _state_at(_time)
	if now != state:
		_apply(now)
	if state == State.WARNING:   # flicker faster as the cloud comes
		var k := (_time - on_time) / warn_time
		_flicker = 0.45 + 0.55 * absf(sin(_time * lerpf(9.0, 22.0, k)))
		queue_redraw()
	elif Engine.get_physics_frames() % 6 == 0:
		queue_redraw()   # the sparkles twinkle

func _apply(now: State) -> void:
	state = now
	_flicker = 1.0
	if _shape_node:
		_shape_node.set_deferred("disabled", now == State.GONE)
	queue_redraw()

func _shape() -> void:
	if _shape_node == null:
		_shape_node = get_node_or_null("Top")
	if _shape_node == null:
		_shape_node = CollisionShape2D.new()
		_shape_node.name = "Top"
		_shape_node.one_way_collision = true
		_shape_node.shape = RectangleShape2D.new()
		add_child(_shape_node)
	(_shape_node.shape as RectangleShape2D).size = Vector2(width, THICK)
	_shape_node.position = Vector2(0, THICK * 0.5)

func _draw() -> void:
	var a := 1.0
	match state:
		State.WARNING: a = _flicker
		State.GONE: a = 0.16
	var r := Rect2(-width * 0.5, 0, width, THICK)
	# soft glow around it (a few wider, fainter rounded slabs)
	for i in 4:
		var g := r.grow(6.0 + i * 7.0)
		draw_style_box(_box(Color(GLOW, 0.09 * a * (4 - i)), 22.0 + i * 7.0), g)
	# the slab: deep silver-blue below, pale silver on top, a bright edge line
	draw_style_box(_box(Color(DEEP, 0.95 * a), 16.0), r)
	draw_style_box(_box(Color(SILVER, 0.95 * a), 14.0), Rect2(r.position, Vector2(width, THICK * 0.55)))
	draw_line(Vector2(-width * 0.5 + 14, 3), Vector2(width * 0.5 - 14, 3), Color(1, 1, 1, 0.9 * a), 3.0, true)
	# a few sparkles that twinkle
	var t := Time.get_ticks_msec() / 1000.0
	var n := int(width / 70.0)
	for i in n:
		var x := -width * 0.5 + (i + 0.5) * width / n
		var tw := 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)
		var c := Color(1, 1, 1, 0.85 * a * tw)
		var p := Vector2(x, THICK * 0.45)
		draw_line(p - Vector2(5, 0), p + Vector2(5, 0), c, 2.0, true)
		draw_line(p - Vector2(0, 5), p + Vector2(0, 5), c, 2.0, true)

func _box(colour: Color, radius: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colour
	b.set_corner_radius_all(int(radius))
	b.anti_aliasing = true
	return b
