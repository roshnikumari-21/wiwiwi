class_name Jellyfish
extends Node2D
## World 9 hazard: a JELLYFISH. It drifts slowly up and down in the water on a steady rhythm, softly
## glowing (always visible: the warning). Its stingy tentacles hurt; swim past through the gap it leaves
## (above it when it's low, below it when it's high). It can't be bonked. Origin = the middle of its drift.

@export var rise: float = 200.0      ## px it drifts up and down (its whole swing)
@export var period: float = 3.4      ## s for one swing up and back
@export var offset: float = 0.0      ## s: neighbours out of step

const FRAMES := [preload("res://assets/art/objects/jelly_0.png"), preload("res://assets/art/objects/jelly_1.png")]
const HALF := Vector2(46, 62)   ## its stinging part, half-size (the bell and the tentacles)
const BODY_UP := 10.0           ## its stinging part's middle, a little above the picture's middle

var _sprite: Sprite2D
var _t := 0.0

func _ready() -> void:
	add_to_group("jellyfish")
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES[0]
	add_child(_sprite)
	_t = offset

func _physics_process(delta: float) -> void:
	_t += delta
	_sprite.position.y = drift()
	_sprite.texture = FRAMES[int(_t / 0.45) % 2]
	_sprite.modulate = Color(1.15 + 0.15 * sin(_t * 2.5), 1.05, 1.2)   # a soft glow, pulsing
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and cat.can_be_hurt():
		var d := (cat.global_position + Vector2(0, -55)) - (global_position + Vector2(0, drift() - BODY_UP))
		if absf(d.x) < HALF.x + 34.0 and absf(d.y) < HALF.y + 34.0:
			Events.player_hurt.emit()

## Where it is now on its swing (px from its middle; + = down).
func drift() -> float:
	return sin(_t * TAU / period) * rise * 0.5
