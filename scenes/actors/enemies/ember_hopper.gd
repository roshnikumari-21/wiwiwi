class_name EmberHopper
extends Node2D
## World 7's new enemy (owners' plan, 26 Dec 2026): a little living EMBER that lives in a lava pool.
##   HIDDEN under the lava (rest_time) -> BUBBLES on the surface where it will come out (warn_time, the
##   warning) -> it LEAPS straight up (`height` px) and falls back in -> SPLASH -> hidden again.
## It's fire, so it CAN'T be stomped (like the hedgehog): touching it at any time hurts. Fair-play (§3):
## the bubbles always come first and the rhythm never changes; the time it's under the lava is long
## enough to jump the pit. `offset` shifts the cycle. Origin = the lava surface where it comes out.

enum Mode { HIDDEN, BUBBLES, LEAP, SPLASH }

@export var rest_time: float = 1.8
@export var warn_time: float = 0.7
@export var height: float = 380.0      ## px it leaps above the lava (higher than a cat's jump)
@export var leap_time: float = 1.3     ## s up and back down
@export var offset: float = 0.0

const UP := preload("res://assets/art/enemies/ember/hopper_up.png")
const DOWN := preload("res://assets/art/enemies/ember/hopper_down.png")
const SPLASH := preload("res://assets/art/enemies/ember/hopper_splash.png")
const SPLASH_TIME := 0.3
const RADIUS := 34.0     ## its round body

var mode := Mode.HIDDEN
var _time := 0.0
var _sprite: Sprite2D
var _body := Vector2.ZERO   ## where its body is, relative to the origin

func _ready() -> void:
	add_to_group("yarn_targets")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	z_index = 2   # in front of the lava
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sprite)
	_time = fposmod(offset, cycle())
	_update()

func cycle() -> float:
	return rest_time + warn_time + leap_time + SPLASH_TIME

func _physics_process(delta: float) -> void:
	var was := mode
	_time = fposmod(_time + delta, cycle())
	_update()
	if mode != was and is_inside_tree():
		if mode == Mode.LEAP:
			AudioManager.play_sfx_at("sfx_jump", global_position, 0.8)
		elif mode == Mode.SPLASH:
			AudioManager.play_sfx_at("sfx_splash", global_position, 1.3)
	if mode == Mode.LEAP:
		_check_cat()
	queue_redraw()

func _update() -> void:
	var t := _time
	if t < rest_time:
		mode = Mode.HIDDEN
	elif t < rest_time + warn_time:
		mode = Mode.BUBBLES
	elif t < rest_time + warn_time + leap_time:
		mode = Mode.LEAP
		var k := (t - rest_time - warn_time) / leap_time   # 0..1
		_body = Vector2(0, -height * 4.0 * k * (1.0 - k))   # up and back down (a parabola)
		_sprite.texture = UP if k < 0.5 else DOWN
		_sprite.flip_v = false
		_sprite.position = _body
	else:
		mode = Mode.SPLASH
		_sprite.texture = SPLASH
		_sprite.position = Vector2(0, -SPLASH.get_height() * 0.35)
	_sprite.visible = mode in [Mode.LEAP, Mode.SPLASH]

## Bubbles on the lava where it will come out: more and bigger as it comes.
func _draw() -> void:
	if mode != Mode.BUBBLES:
		return
	var k := (_time - rest_time) / warn_time
	draw_circle(Vector2(0, 2), lerpf(26.0, 44.0, k), Color(1.0, 0.85, 0.35, 0.35 + 0.35 * k))   # a glowing patch
	for i in 7:
		var phase := fposmod(k * 2.5 + i * 0.29, 1.0)
		var x := (i - 3) * 13.0
		var r := lerpf(7.0, 16.0, k) * (0.6 + 0.4 * sin(phase * PI))
		var at := Vector2(x, -2.0 - phase * 30.0)
		draw_circle(at, r, Color(1.0, 0.78, 0.3, 0.95))
		draw_arc(at, r, 0.0, TAU, 14, Color(0.7, 0.2, 0.05), 2.5)

## It's fire: a yarn ball that touches it burns up (true = the ball is gone), and it doesn't care.
func hit_by_yarn() -> bool:
	return mode == Mode.LEAP

func yarn_target() -> Vector2:
	return global_position + _body

## Touching it hurts (it's fire: no stomping). Her origin is at her feet, she's about 100 px tall.
func burns(cat: Node2D) -> bool:
	if mode != Mode.LEAP:
		return false
	var body := global_position + _body
	var feet := cat.global_position
	return absf(feet.x - body.x) < RADIUS + 28.0 and feet.y > body.y - RADIUS and feet.y - 100.0 < body.y + RADIUS

func _check_cat() -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and burns(cat) and cat.can_be_hurt():
		Events.player_hurt.emit()
