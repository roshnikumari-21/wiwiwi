class_name SwimZone
extends Node2D
## World 9: a stretch of SEA WATER she swims in (a reef basin between two shores). Inside it the cat swims
## (player.gd: tap jump = a swim stroke up, she sinks slowly, steers freely; jump near the surface = out
## of the water), her bubble helmet's AIR drains, and she wears the helmet. A soft see-through water body
## with a wavy surface line, drawn once (no per-frame redraw: the phone). Origin = top-left of the
## surface; `width` x `depth` px.

@export var width: float = 1500.0
@export var depth: float = 500.0

func _ready() -> void:
	add_to_group("swim_zones")
	z_index = 4   # in front of the cat and the reef: she's IN the water

func contains(p: Vector2) -> bool:
	var q := p - global_position
	return q.x >= 0.0 and q.x <= width and q.y >= 0.0 and q.y <= depth

## The water's surface (level y), for leaving the water.
func surface_y() -> float:
	return global_position.y

func _draw() -> void:
	var bands := 10
	for i in bands:   # light turquoise near the surface, a little deeper blue lower down
		var k := float(i) / bands
		var c := Color(0.3, 0.75, 0.95, 0.36).lerp(Color(0.1, 0.38, 0.78, 0.52), k)
		draw_rect(Rect2(0, depth * k, width, depth / bands + 1.0), c)
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= width:   # the surface: a soft wavy white line
		pts.append(Vector2(x, sin(x * 0.03) * 4.0))
		x += 24.0
	draw_polyline(pts, Color(1, 1, 1, 0.7), 4.0)
