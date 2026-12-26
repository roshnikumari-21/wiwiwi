extends Node2D
## World 7's Crystal Cave: a cluster of glowing crystals on the ground (the crystals decoration, bigger),
## softly pulsing. In a darker stretch it lights the way (group "night_light"), like World 6's fireflies.
## Origin = on the ground, under the cluster's middle.

const ART := preload("res://assets/art/tiles/volcano/deco_crystals.png")
@export var light_radius: float = 300.0

var _sprite: Sprite2D
var _t := 0.0

func _ready() -> void:
	add_to_group("night_light")
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	_sprite.scale = Vector2(1.5, 1.5)
	_sprite.offset = Vector2(0, -ART.get_height() * 0.5 + 3)
	add_child(_sprite)
	_t = fposmod(global_position.x * 0.013, TAU)   # neighbours pulse out of step

func _process(delta: float) -> void:
	_t += delta
	var k := 0.5 + 0.5 * sin(_t * 1.6)
	_sprite.modulate = Color(1.0 + 0.35 * k, 1.0 + 0.2 * k, 1.0, 1.0)
