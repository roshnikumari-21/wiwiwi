class_name BubbleStream
extends Node2D
## World 9 helper: a BUBBLE STREAM — a column of bubbles rising from the sea floor. Swim into it and it
## carries her up fast (and fills her helmet with air as she rises); left / right still steer her out of
## it. Harmless, always on. Origin = its bottom middle; `height` px tall.

@export var height: float = 400.0

const ART := preload("res://assets/art/objects/bubble_stream.png")
const HALF := 55.0     ## px either side of its middle that carry her
const LIFT := 520.0    ## px/s she rises in it
const AIR := 0.6       ## of a helmet per second, while she rises in it

var _tex: TextureRect
var _t := 0.0

func _ready() -> void:
	add_to_group("bubble_streams")
	z_index = 5
	_tex = TextureRect.new()
	_tex.texture = ART
	_tex.stretch_mode = TextureRect.STRETCH_TILE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.size = Vector2(ART.get_width(), height + ART.get_height())
	_tex.modulate = Color(1, 1, 1, 0.85)
	var clip := Control.new()   # the strip scrolls up inside a window the stream's height
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(-ART.get_width() * 0.5, -height)
	clip.size = Vector2(ART.get_width(), height)
	clip.add_child(_tex)
	add_child(clip)

func _physics_process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):   # (the bubbles drift up only while it can be seen)
		_tex.position.y = -fposmod(_t * 120.0, ART.get_height())
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or cat.frozen:
		return
	var mid := cat.global_position + Vector2(0, -55) - global_position
	if absf(mid.x) < HALF + 20.0 and mid.y < 20.0 and mid.y > -height - 220.0:
		# near its top the lift fades to nothing, so out of the water she hovers there (and can steer onto a
		# reef); just above the top she's held still too, instead of dropping straight back
		var k := clampf((mid.y + height + 40.0) / 180.0, 0.0, 1.0)
		cat.set_lift(LIFT * k)
		if cat.swimming:
			cat.air = minf(cat.air + AIR * delta, 1.0)
