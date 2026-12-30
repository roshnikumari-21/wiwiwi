class_name Kelp
extends Sprite2D
## World 9's Kelp Forest: a TALL KELP plant, only for the look — it sways gently behind her, leaning the
## way the water flows. Origin = its foot on the sea floor; `tall` px high.

@export var tall: float = 420.0
@export var lean: float = 0.0   ## leans this much (a current beside it)

const ART := preload("res://assets/art/objects/kelp_tall.png")

var _t := 0.0

func _ready() -> void:
	texture = ART
	centered = false
	offset = Vector2(-ART.get_width() * 0.5, -ART.get_height() + 8.0)
	scale = Vector2.ONE * tall / ART.get_height()
	flip_h = int(global_position.x) % 2 == 1
	z_index = -1
	_t = global_position.x * 0.004

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):
		skew = lean + sin(_t * 1.3) * 0.07
