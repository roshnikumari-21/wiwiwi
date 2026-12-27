class_name Conveyor
extends Node2D
## A twist from World 6 on (owners, 27 Dec 2026): CONVEYOR GROUND — a wooden belt with paw arrows set into
## the ground, `width` px long, moving `speed` px/s (+ = right, - = left; the arrows show which way). Standing
## or walking on it carries her along (walking against it is slow going; jumping off it keeps its push for a
## moment). Not solid itself: the ground under it is. Origin = the belt's left end, on the ground surface.

@export var width: float = 1200.0
@export var speed: float = 230.0

const LEFT := preload("res://assets/art/objects/conveyor_left.png")
const MID := preload("res://assets/art/objects/conveyor_mid.png")
const RIGHT := preload("res://assets/art/objects/conveyor_right.png")
const SINK := 6.0   ## px the belt's top sits below the ground line (set into the ground)

var _band: TextureRect
var _scroll := 0.0

func _ready() -> void:
	add_to_group("conveyors")
	var flip := speed < 0.0   # the art's arrows point right
	var left_tex := RIGHT if flip else LEFT
	var right_tex := LEFT if flip else RIGHT
	var l := Sprite2D.new()
	l.texture = left_tex
	l.flip_h = flip
	l.centered = false
	l.position = Vector2(0, -SINK - 8)
	add_child(l)
	var r := Sprite2D.new()
	r.texture = right_tex
	r.flip_h = flip
	r.centered = false
	r.position = Vector2(width - right_tex.get_width(), -SINK - 8)
	add_child(r)
	var frame := Control.new()   # the middle: a moving band, clipped between the two ends
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(left_tex.get_width() - 4, -SINK - 4)
	frame.size = Vector2(width - left_tex.get_width() - right_tex.get_width() + 8, MID.get_height())
	add_child(frame)
	frame.show_behind_parent = false
	_band = TextureRect.new()
	_band.texture = MID
	_band.stretch_mode = TextureRect.STRETCH_TILE
	_band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_band.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.flip_h = flip
	_band.size = Vector2(frame.size.x + MID.get_width() * 2, MID.get_height())
	frame.add_child(_band)
	move_child(frame, 0)

func _physics_process(delta: float) -> void:
	_scroll = fposmod(_scroll + speed * delta, float(MID.get_width()))
	_band.position.x = _scroll - MID.get_width()
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and cat.is_on_floor() and absf(cat.global_position.y - global_position.y) < 8.0 \
			and cat.global_position.x > global_position.x and cat.global_position.x < global_position.x + width:
		cat.blow(speed)
