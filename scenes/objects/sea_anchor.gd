class_name SeaAnchor
extends Node2D
## World 9 twist (9-7 Shipwreck): a FALLING ANCHOR hanging on its chain near the top of the water. When
## she comes near it SHAKES (the warning), then DROPS to the sea floor; it lies there a moment and winds
## slowly back up. It only hurts while it falls: dash straight past, or wait for the drop and swim
## past. Origin = on the sea floor, under its middle; `rise` px up to its tip when it hangs.

enum State { HANG, SHAKE, FALL, DOWN, RISE }

@export var rise: float = 420.0

const ART := preload("res://assets/art/objects/sea_anchor.png")
const REACH := 300.0       ## px either side: she this close sets it off
const SHAKE_TIME := 1.5   ## long enough even for a TIRED cat (247 px/s) to be past it
const DOWN_TIME := 1.2
const RISE_TIME := 2.0
const REST_TIME := 0.8
const GRAVITY := 3200.0    ## slower than the stone crushers: it falls through water
const HALF := 72.0
const TALL := 215.0

var state := State.HANG
var _y := 0.0   ## its tip, relative to the sea floor (negative = up)
var _t := 0.0
var _speed := 0.0
var _rest := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	add_to_group("sea_anchors")
	z_index = 3
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	_sprite.offset = Vector2(0, -ART.get_height() * 0.5)
	add_child(_sprite)
	_y = -rise
	_put(0.0)

func _put(shake: float) -> void:
	_sprite.position = Vector2(shake, _y)
	queue_redraw()

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	_t += delta
	match state:
		State.HANG:
			if _t >= _rest and cat and not cat.frozen and absf(cat.global_position.x - global_position.x) < REACH:
				_go(State.SHAKE)
				AudioManager.play_sfx_at("sfx_land", global_position + Vector2(0, _y), 0.6)
		State.SHAKE:
			_put(sin(_t * 75.0) * 4.0)
			if _t >= SHAKE_TIME:
				_speed = 0.0
				_go(State.FALL)
		State.FALL:
			_speed += GRAVITY * delta
			_y = minf(_y + _speed * delta, 0.0)
			_put(0.0)
			if cat and not cat.frozen and _hits(cat) and cat.can_be_hurt():
				Events.player_hurt.emit()
			if _y >= 0.0:
				_go(State.DOWN)
				AudioManager.play_sfx_at("sfx_stomp", global_position, 0.6)
				Fx.spawn(self, &"stars", global_position + Vector2(0, -20), 0.6)
		State.DOWN:
			if _t >= DOWN_TIME:
				_go(State.RISE)
		State.RISE:
			_y = lerpf(0.0, -rise, smoothstep(0.0, 1.0, _t / RISE_TIME))
			_put(0.0)
			if _t >= RISE_TIME:
				_rest = REST_TIME
				_go(State.HANG)

func _go(next: State) -> void:
	state = next
	_t = 0.0

func _hits(cat: Player) -> bool:
	var mid := cat.global_position + Vector2(0, -55) - global_position
	return absf(mid.x) < HALF + 14.0 and mid.y > _y - TALL - 30.0 and mid.y < _y + 40.0

func _draw() -> void:
	var top: float = _y - TALL
	for k in 24:   # its chain, up out of the water
		var y: float = top - k * 32.0
		draw_rect(Rect2(-7, y - 28, 14, 28), Color(0.36, 0.38, 0.55), false, 5.0)
	if state != State.DOWN:   # its shadow on the sea floor, growing while it shakes and falls
		var grow := 0.35
		if state == State.SHAKE:
			grow += 0.5 * _t / SHAKE_TIME
		elif state == State.FALL:
			grow = 0.95
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 85.0 * grow, Color(0.1, 0.05, 0.25, 0.4))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
