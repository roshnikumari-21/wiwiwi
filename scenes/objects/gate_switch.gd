class_name GateSwitch
extends StaticBody2D
## A twist from World 6 on (owners, 27 Dec 2026): the SWITCH for a gate — a little crate with a round
## button. Land on it (or hit it with a yarn ball) and the button goes green: its gate (same `link`) opens
## for a while. When the gate shuts again the button pops back up. She can stand on it (it's solid).
## Origin = on the ground, under its middle.

signal pressed

@export var link: int = 0
@export_enum("crate", "books") var look: String = "crate"   ## World 10: a button on a stack of books

const OFF := preload("res://assets/art/objects/switch_off.png")
const ON := preload("res://assets/art/objects/switch_on.png")
const LOOKS := {
	"crate": [OFF, ON],
	"books": [preload("res://assets/art/objects/book_switch_off.png"), preload("res://assets/art/objects/book_switch_on.png")],
}
const TOP := 96.0   ## px: its lid, where she stands (the button pokes up above it)

var is_on := false
var _sprite: Sprite2D

func _ready() -> void:
	add_to_group("gate_switches")
	add_to_group("yarn_targets")
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(110, TOP)
	shape.shape = rect
	shape.position = Vector2(0, -TOP * 0.5)
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = LOOKS[look][0]
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() * 0.5)
	add_child(_sprite)

var _armed := true   ## after it pops back up, she has to step off and land on it again

func _physics_process(_delta: float) -> void:
	if is_on:
		return
	var cat := get_tree().get_first_node_in_group("player") as Player
	var on_it: bool = cat != null and cat.is_on_floor() and absf(cat.global_position.x - global_position.x) < 70.0 \
			and absf(cat.global_position.y - (global_position.y - TOP)) < 8.0
	if on_it and _armed:
		press()
	elif not on_it:
		_armed = true

func press() -> void:
	if is_on:
		return
	is_on = true
	_armed = false
	_sprite.texture = LOOKS[look][1]
	AudioManager.play_sfx("sfx_checkpoint", 1.3)
	pressed.emit()

func release() -> void:
	is_on = false
	_sprite.texture = LOOKS[look][0]

## A yarn ball hitting it presses it too.
func hit_by_yarn() -> bool:
	if is_on:
		return false
	press()
	return true

func yarn_target() -> Vector2:
	return global_position + Vector2(0, -TOP * 0.6)
