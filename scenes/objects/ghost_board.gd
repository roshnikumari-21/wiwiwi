class_name GhostBoard
extends StaticBody2D
## World 10's ghost floorboards (owners' plan, 30 Dec 2026): pieces of mansion floor that come and go on a
## steady beat, in TWO TEAMS that take turns: when the purple team fades out, the green team is there.
##   solid -> FLICKERS (warn_time, still solid) -> gone: only its glowing outline, she falls through -> solid
## Fair play: the beat never changes; the outline always shows where a board will be; neighbours are of
## different teams and share a moment (both solid), so she can hop across.
## Origin = middle of its top. One-way: she can jump up through it.

@export var width: float = 240.0
@export var team: int = 0             ## 0 purple, 1 green: half a beat later
@export var on_time: float = 2.6      ## s solid (the flicker included)
@export var off_time: float = 1.4     ## s gone
@export var warn_time: float = 0.7    ## s it flickers before it goes

const LEFT := preload("res://assets/art/tiles/manor/thin_left.png")
const MID := preload("res://assets/art/tiles/manor/thin_mid.png")
const RIGHT := preload("res://assets/art/tiles/manor/thin_right.png")
const TINT := [Color(1.0, 0.86, 1.12), Color(0.68, 1.12, 0.85)]
const LINE := [Color(0.93, 0.68, 1.0), Color(0.62, 1.0, 0.72)]
const THICK := 30.0

var solid := true
var _time := 0.0
var _boards: Node2D
var _outline: Node2D
var _top: CollisionShape2D

func _ready() -> void:
	add_to_group("ghost_boards")
	_time = cycle() * 0.5 * (team % 2)
	_outline = Node2D.new()
	_outline.draw.connect(_draw_outline)
	add_child(_outline)
	_boards = Node2D.new()
	_boards.modulate = TINT[team % 2]
	_boards.draw.connect(_draw_boards)
	add_child(_boards)
	_top = CollisionShape2D.new()
	_top.one_way_collision = true
	var box := RectangleShape2D.new()
	box.size = Vector2(width, THICK)
	_top.shape = box
	_top.position = Vector2(0, THICK * 0.5)
	add_child(_top)
	_set_solid(_time < on_time)

func cycle() -> float:
	return on_time + off_time

## Seconds it stays solid from now (0 when it's gone).
func left() -> float:
	return on_time - _time if solid else 0.0

func _physics_process(delta: float) -> void:
	_time = fposmod(_time + delta, cycle())
	if (_time < on_time) != solid:
		_set_solid(not solid)
	# (only the see-throughness changes: nothing is redrawn, cheap on the phone)
	var a := 1.0
	if not solid:
		a = 0.0
	elif left() < warn_time:
		a = 0.35 + 0.65 * absf(cos((warn_time - left()) * 15.0))
	elif _time < 0.15:
		a = _time / 0.15
	_boards.modulate.a = a

func _set_solid(now: bool) -> void:
	solid = now
	_top.set_deferred("disabled", not now)

func _draw_boards() -> void:
	var x := -width * 0.5
	var l := LEFT.get_width()
	var r := RIGHT.get_width()
	_boards.draw_texture_rect(MID, Rect2(x + l - 1, 0, width - l - r + 2, MID.get_height()), true)
	_boards.draw_texture(LEFT, Vector2(x, 0))
	_boards.draw_texture(RIGHT, Vector2(x + width - r, 0))

func _draw_outline() -> void:
	var b := StyleBoxFlat.new()
	var c: Color = LINE[team % 2]
	b.bg_color = Color(c, 0.13)
	b.border_color = Color(c, 0.75)
	b.set_border_width_all(4)
	b.set_corner_radius_all(16)
	_outline.draw_style_box(b, Rect2(-width * 0.5, 2, width, 58))
