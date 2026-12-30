class_name Trench
extends Node2D
## World 9's TRENCH (9-9 Deep Trench): a deep shaft down between sea urchins, a passage under a great rock
## at its bottom, and a bubble stream back up. This node is the backdrop: the water turning a deeper blue
## further down, with tiny glowing plankton (only a look: nothing gets dark, every danger stays bright).
## Origin = the shaft's top left on the water's surface. route() = the safe way through (the play-through
## test swims it).

@export var shaft: float = 900.0   ## px wide, the way down
@export var run: float = 1000.0    ## px, the passage under the rock
@export var climb: float = 800.0   ## px wide, the way up
@export var deep: float = 1340.0   ## px of water from the surface to its floor

const FROM := 500.0   ## px under the surface where the deeper blue begins

func _ready() -> void:
	add_to_group("trenches")
	z_index = -4   # behind the reef pieces and her

## Points (for her feet) on the safe way through, in the level's coordinates.
func route() -> Array[Vector2]:
	var end := shaft + run + climb * 0.5
	var pts: Array[Vector2] = [Vector2(200, 230), Vector2(200, 760), Vector2(700, 820), Vector2(700, deep - 90), Vector2(end - 120, deep - 90), Vector2(end, 260)]
	for i in pts.size():
		pts[i] += global_position
	return pts

func length() -> float:
	return shaft + run + climb

func _draw() -> void:
	var w := length()
	var top := Color(0.2, 0.5, 0.82, 0.0)
	var low := Color(0.15, 0.3, 0.66, 1.0)
	var mid := FROM + 140.0
	draw_polygon(PackedVector2Array([Vector2(0, FROM), Vector2(w, FROM), Vector2(w, mid), Vector2(0, mid)]), PackedColorArray([top, top, low, low]))
	draw_rect(Rect2(0, mid, w, deep - mid + 40.0), low)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x)
	for i in int(w / 45.0):   # plankton: little soft glows
		var p := Vector2(rng.randf_range(20.0, w - 20.0), rng.randf_range(FROM + 200.0, deep - 40.0))
		var c := Color(0.55, 0.95, 1.0) if i % 3 else Color(1.0, 0.75, 0.95)
		var r := rng.randf_range(2.5, 5.0)
		draw_circle(p, r * 2.6, Color(c.r, c.g, c.b, 0.16))
		draw_circle(p, r, Color(c.r, c.g, c.b, 0.75))
