extends Node2D
## World 6: a darker stretch of the level, from this point `width` px to the right. While the cat is
## inside it the screen dims around her, and lanterns / fireflies light the way (see Level._darkness).
## Placed by the level builder; not drawn.

@export var width: float = 4000.0

func _ready() -> void:
	add_to_group("dark_zone")

func contains_x(x: float) -> bool:
	return x >= global_position.x and x <= global_position.x + width
