class_name AirBubble
extends Node2D
## World 9: a big shiny AIR BUBBLE floating in the water, bobbing gently. Swim into it: a full helmet of
## air again (it pops, and floats back after a few seconds). Origin = its middle.

const ART := preload("res://assets/art/objects/air_bubble.png")
const CATCH := 70.0
const BACK := 5.0   ## s before it floats back

var _sprite: Sprite2D
var _t := 0.0
var _gone := 0.0

func _ready() -> void:
	add_to_group("air_bubbles")
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	add_child(_sprite)
	_t = fposmod(global_position.x * 0.01, TAU)

func _physics_process(delta: float) -> void:
	_t += delta
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			_sprite.visible = true
			_sprite.scale = Vector2.ONE * 0.3
			create_tween().tween_property(_sprite, "scale", Vector2.ONE, 0.4)
		return
	_sprite.position.y = sin(_t * 2.0) * 8.0
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and (cat.global_position + Vector2(0, -60)).distance_to(global_position) < CATCH:
		cat.refill_air()
		AudioManager.play_sfx("sfx_star", 1.4)
		Fx.spawn(get_parent(), &"stars", global_position, 0.5)
		_sprite.visible = false
		_gone = BACK
