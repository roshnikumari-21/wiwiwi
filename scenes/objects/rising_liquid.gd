class_name RisingLiquid
extends Node2D
## A twist from World 6 on (owners, 27 Dec 2026): THE CHASE — lava (World 7) or dark flood water (World 6)
## that starts rising from below a tall climb once she reaches it. Climb faster than it rises: ledges, steam,
## mushrooms. It starts after a short rumble, rises at a steady, beatable pace, and stops just below the top.
## Caught = like falling in water (a lost heart, back to the flag just before). Going back down to the flag
## resets it. Covers x from this point, `width` px; `base` / `top` are y in the level (it rises base -> top).

enum State { WAIT, RUMBLE, RISE, FULL }

@export var width: float = 3000.0
@export var base: float = 960.0
@export var top: float = 300.0
@export var speed: float = 85.0          ## px/s it rises
@export var delay: float = 1.5           ## s of rumbling (the warning) before it starts
@export_enum("water", "lava") var look: String = "lava"

var state := State.WAIT
var level := 0.0   ## the surface's y in the level
var _t := 0.0
var _caught := false

func _ready() -> void:
	add_to_group("rising_liquids")
	z_index = 4
	level = base

func _physics_process(delta: float) -> void:
	_t += delta
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null:
		return
	var x: float = cat.global_position.x - global_position.x
	match state:
		State.WAIT:
			if x > 60.0 and x < width:
				state = State.RUMBLE
				_t = 0.0
				AudioManager.play_sfx("sfx_land", 0.45)
		State.RUMBLE:
			if _t >= delay:
				state = State.RISE
		State.RISE:
			level = maxf(level - speed * delta, top)
			if level <= top:
				state = State.FULL
	if state != State.WAIT and x < -150.0:   # back at the flag before it (after a fall): it drains away
		state = State.WAIT
		level = base
		_caught = false
	if state in [State.RISE, State.FULL] and not _caught and x > 0.0 and x < width and cat.global_position.y > level + 25.0:
		_caught = true
		Events.player_fell_in_water.emit()
	queue_redraw()

func _draw() -> void:
	if state == State.WAIT:
		return
	var deep := Color(0.72, 0.14, 0.04, 0.92) if look == "lava" else Color(0.06, 0.1, 0.3, 0.9)
	var light := Color(1.0, 0.55, 0.12, 0.95) if look == "lava" else Color(0.25, 0.4, 0.75, 0.95)
	var y := level - global_position.y
	var t := Time.get_ticks_msec() / 1000.0
	var pts := PackedVector2Array()
	var step := 40.0
	var n := int(width / step) + 1
	for i in n + 1:
		var px := i * step
		pts.append(Vector2(px, y + sin(px * 0.02 + t * 3.0) * 7.0))
	pts.append(Vector2(width, y + 2000.0))
	pts.append(Vector2(0, y + 2000.0))
	draw_colored_polygon(pts, deep)
	for i in n:   # the bright top edge
		draw_line(pts[i], pts[i + 1], light, 10.0)
	if state == State.RUMBLE:   # a shimmer where it will come from
		var k := _t / delay
		draw_rect(Rect2(0, y - 6.0, width, 6.0), Color(light.r, light.g, light.b, 0.4 * k))
