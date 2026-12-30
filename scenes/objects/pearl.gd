class_name Pearl
extends Node2D
## World 9 twist (9-7 Shipwreck): the PEARL that opens a clam gate (same `link`). Swim into it (or hit it
## with a yarn ball): it glows gold and its clam opens for a while; when the clam shuts, it goes dull
## again. Origin = the bottom of its stand.

signal pressed

@export var link: int = 0

const OFF := preload("res://assets/art/objects/pearl_off.png")
const ON := preload("res://assets/art/objects/pearl_on.png")
const TOUCH := 95.0

var is_on := false
var _t := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	add_to_group("pearls")
	add_to_group("yarn_targets")
	z_index = 3
	_sprite = Sprite2D.new()
	_sprite.texture = OFF
	_sprite.offset = Vector2(0, -OFF.get_height() * 0.5)
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	_t += delta
	if is_on:
		return
	var glint := 1.0 + 0.12 * maxf(sin(_t * 3.0), 0.0)   # a soft glint: "touch me"
	_sprite.modulate = Color(glint, glint, glint)
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and (cat.global_position + Vector2(0, -55)).distance_to(yarn_target()) < TOUCH:
		press()

func press() -> void:
	if is_on:
		return
	is_on = true
	_sprite.texture = ON
	_sprite.modulate = Color.WHITE
	AudioManager.play_sfx("sfx_checkpoint", 1.3)
	Fx.spawn(get_parent(), &"stars", yarn_target(), 0.6)
	pressed.emit()

func release() -> void:
	is_on = false
	_sprite.texture = OFF

func hit_by_yarn() -> bool:
	if is_on:
		return false
	press()
	return true

func yarn_target() -> Vector2:
	return global_position + Vector2(0, -90)
