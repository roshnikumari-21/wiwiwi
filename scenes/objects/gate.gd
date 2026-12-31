class_name Gate
extends StaticBody2D
## A twist from World 6 on (owners, 27 Dec 2026): a GATE of bars in a stone arch, closed — a wall she can't
## pass or jump over. Its switch (same `link`) opens it for `open_time` s; in the last WARN s the bars
## flicker down and back (the warning); then it shuts — but never on her: if she's in the archway it waits.
## Origin = on the ground, under the middle of the arch.

@export var link: int = 0
@export var open_time: float = 5.0
@export_enum("gate", "bookcase") var look: String = "gate"   ## World 10: a secret door in a bookcase

const CLOSED := preload("res://assets/art/objects/gate_closed.png")
const OPEN := preload("res://assets/art/objects/gate_open.png")
const LOOKS := {
	"gate": [CLOSED, OPEN],
	"bookcase": [preload("res://assets/art/objects/bookcase_closed.png"), preload("res://assets/art/objects/bookcase_open.png")],
}
const WARN := 1.2
const WALL_HEIGHT := 900.0   ## the solid part reaches far above the arch: no jumping over

var is_open := false
var _left := 0.0
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _switch: Node

func _ready() -> void:
	add_to_group("gates")
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(90, WALL_HEIGHT)
	_shape.shape = rect
	_shape.position = Vector2(0, -WALL_HEIGHT * 0.5)
	add_child(_shape)
	_sprite = Sprite2D.new()
	_sprite.texture = LOOKS[look][0]
	_sprite.offset = Vector2(0, -CLOSED.get_height() * 0.5 + 4)
	z_index = 1
	add_child(_sprite)
	_find_switch.call_deferred()

func _find_switch() -> void:
	for s in get_tree().get_nodes_in_group("gate_switches"):
		if s.link == link:
			_switch = s
			s.pressed.connect(_open)

func _open() -> void:
	is_open = true
	_left = open_time
	_sprite.texture = LOOKS[look][1]
	_shape.set_deferred("disabled", true)
	AudioManager.play_sfx_at("sfx_land", global_position, 0.6)

func _physics_process(delta: float) -> void:
	if not is_open:
		return
	_left -= delta
	if _left < WARN and _left > 0.0:   # the warning: the bars flicker down and back
		_sprite.texture = LOOKS[look][int(_left * 8.0) % 2]
	if _left <= 0.0 and not _cat_in_archway():
		is_open = false
		_sprite.texture = LOOKS[look][0]
		_shape.set_deferred("disabled", false)
		AudioManager.play_sfx_at("sfx_stomp", global_position, 0.5)
		if _switch:
			_switch.release()

func _cat_in_archway() -> bool:
	var cat := get_tree().get_first_node_in_group("player") as Node2D
	return cat != null and absf(cat.global_position.x - global_position.x) < 80.0
