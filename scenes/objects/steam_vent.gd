class_name SteamVent
extends Node2D
## World 7's new helper (owners' plan, 26 Dec 2026): a STEAM VENT, a little hot pool puffing a column of
## warm white steam. Step into the steam and it lifts her, slowly, up to `height` px above the pool, where
## she bobs at the top and can steer onto a high ledge (left / right while floating). Harmless, always on.
## Looks nothing like a fire vent (a pool with white steam, not a rock crack with grey smoke and fire).
## Origin = the middle of the pool's bottom, on the ground surface.

@export var height: float = 520.0   ## px: the top of the steam, where she floats
@export var lift_speed: float = 330.0   ## px/s up (slow, she can steer)

const POOL := preload("res://assets/art/tiles/volcano/deco_pool.png")
const HALF := 62.0       ## px: half the steam column's width
const SLOW_FROM := 140.0  ## px below the top: the lift fades out here, so she bobs at the top

var _sprite: Sprite2D
var _t := 0.0

func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = POOL
	_sprite.scale = Vector2(1.6, 1.6)
	_sprite.offset = Vector2(0, -POOL.get_height() * 0.5 + 4)
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or cat.frozen:
		return
	var feet := cat.global_position
	var up := global_position.y - feet.y   # how high her feet are above the pool
	if absf(feet.x - global_position.x) < HALF + 20.0 and up > -10.0 and up < height:
		cat.lift(lift_speed * clampf((height - up) / SLOW_FROM, 0.0, 1.0))

## Puffs of steam rising up the column, drawn in code (soft, white, a little warm).
func _draw() -> void:
	for i in 14:
		var k := fposmod(_t * 0.35 + i / 14.0, 1.0)            # 0 at the pool, 1 at the top
		var x := sin(_t * 1.7 + i * 2.1) * HALF * 0.45
		var r := lerpf(22.0, 46.0, k)
		var a := 0.55 * sin(k * PI)
		draw_circle(Vector2(x, -40.0 - k * height), r, Color(1.0, 0.97, 0.93, a))
