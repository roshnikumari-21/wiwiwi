class_name AutoScroll
extends Node2D
## A twist from World 6 on (owners, 27 Dec 2026): an AUTO-SCROLL ride — once she's in, the screen's left
## edge moves on by itself (`speed` px/s) from this point to `width` px on: she can't go back, and a glowing
## curtain at the edge gently pushes her along (it never hurts — but it can push her into a pit, so keep
## moving). Ends at the far end; back at the flag before it (after a fall) it waits again.
## Origin = the start, on the ground.

@export var width: float = 5000.0
@export var speed: float = 300.0
@export_enum("moon", "lava") var look: String = "lava"

var active := false
var edge := 0.0   ## the moving edge's x in the level
var _done := false
var _camera: Camera2D
var _left_limit := 0

func _ready() -> void:
	add_to_group("auto_scrolls")
	z_index = 6

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if cat == null:
		return
	if not _camera:
		_camera = get_viewport().get_camera_2d()
		if _camera:
			_left_limit = _camera.limit_left
	var x: float = cat.global_position.x - global_position.x
	if not active and not _done and x > 40.0 and x < width:
		active = true
		edge = global_position.x
	if active:
		if cat.global_position.x < edge - 500.0:   # she fell and is back at the flag: start over
			_stop(false)
			return
		edge = minf(edge + speed * delta, global_position.x + width)
		if cat.global_position.x < edge + 40.0:   # the edge nudges her along (never a solid wall that holds her)
			cat.global_position.x = edge + 40.0
			cat.velocity.x = maxf(cat.velocity.x, speed)
		if _camera:
			_camera.limit_left = int(edge - 300.0)   # the screen shows a little behind the edge (its curtain), never more
		if edge >= global_position.x + width:
			_stop(true)
	queue_redraw()

func _stop(done: bool) -> void:
	active = false
	_done = done
	if _camera:
		_camera.limit_left = _left_limit

## The moving edge: a glowing curtain (moonlight / lava mist) shimmering down the left of the screen.
func _draw() -> void:
	if not active:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var c := Color(0.75, 0.82, 1.0) if look == "moon" else Color(1.0, 0.5, 0.15)
	var x := edge - global_position.x
	for i in 6:
		var w := 70.0 - i * 10.0
		draw_rect(Rect2(x - 40.0, -1500.0, w, 2400.0), Color(c.r, c.g, c.b, 0.14 + 0.05 * sin(t * 4.0 + i)))
	for k in 14:   # sparks drifting up the curtain
		var y := fposmod(-t * 160.0 + k * 170.0, 2400.0) - 1500.0
		draw_circle(Vector2(x - 20.0 + sin(t * 2.0 + k) * 14.0, y), 5.0, Color(c.r, c.g, c.b, 0.8))
