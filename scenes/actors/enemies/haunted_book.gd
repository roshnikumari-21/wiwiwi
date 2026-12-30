class_name HauntedBook
extends Node2D
## World 10's haunted book. It sleeps standing on the floor. When the cat comes near it RATTLES (hopping,
## pages flapping: the warning), then flies STRAIGHT ACROSS towards her at one height, always at the same
## speed, to the end of its path, and flutters home high overhead to doze again.
## Fair play: asleep, rattling and on its way home it's harmless; only the straight flight hurts, and only
## when it runs into her on the ground (brushing it in the air doesn't, like the slimes). Jump over it, or
## land on it for a coin; yarn works too.
## Origin = on the floor, under its spot.

enum Mode { SLEEP, RATTLE, FLY, HOME, BONKED }

@export var fly_left: float = 900.0    ## px it may fly to the left of its spot
@export var fly_right: float = 900.0   ## and to the right
@export var reach: float = 800.0       ## px either side: she this close wakes it
@export var warn_time: float = 0.8
@export var speed: float = 380.0       ## px/s
@export var rest_time: float = 1.4     ## s asleep again before it can wake

const SLEEP := preload("res://assets/art/enemies/book/book_sleep.png")
const RATTLE := preload("res://assets/art/enemies/book/book_rattle.png")
const FLY := preload("res://assets/art/enemies/book/book_fly.png")
const STAND := -54.0        ## its middle standing on the floor
const FLY_Y := -62.0        ## its middle in flight
const HALF := Vector2(42, 42)   ## the book itself (its wings don't hurt)
const HOME_SPEED := 620.0
const HOME_HIGH := 290.0    ## px it flies home above its flight

var mode := Mode.SLEEP
var _at := Vector2(0, STAND)   ## its middle, from its spot on the floor
var _dir := -1.0
var _t := 0.0
var _rest := 0.0
var _from := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("yarn_targets")
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_sprite.texture = SLEEP
	add_child(_sprite)
	_sprite.position = _at
	_sprite.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if mode == Mode.BONKED:
		return
	var cat := get_tree().get_first_node_in_group("player") as Player
	_t += delta
	var tilt := 0.0
	match mode:
		Mode.SLEEP:
			_rest -= delta
			if _rest <= 0.0 and cat and not cat.frozen and _wakes(cat):
				_dir = 1.0 if cat.global_position.x > global_position.x else -1.0
				_go(Mode.RATTLE, RATTLE)
				AudioManager.play_sfx_at("sfx_land", global_position, 1.6)
		Mode.RATTLE:
			_at.y = STAND - absf(sin(_t * 22.0)) * 12.0
			tilt = sin(_t * 44.0) * 0.12
			if _t >= warn_time:
				_go(Mode.FLY, FLY)
				_sprite.flip_h = _dir > 0.0   # the art leans left
				AudioManager.play_sfx_at("sfx_jump", global_position, 1.3)
		Mode.FLY:
			_at.x += _dir * speed * delta
			_at.y = move_toward(_at.y, FLY_Y, 120.0 * delta)
			tilt = _dir * 0.08 + sin(_t * 18.0) * 0.05
			if _at.x <= -fly_left or _at.x >= fly_right:
				_at.x = clampf(_at.x, -fly_left, fly_right)
				_from = _at.x
				_go(Mode.HOME, FLY)
				_sprite.flip_h = _dir < 0.0
		Mode.HOME:
			var k := minf(_t * HOME_SPEED / (absf(_from) + 2.0 * HOME_HIGH), 1.0)
			_at = Vector2(lerpf(_from, 0.0, smoothstep(0.15, 0.85, k)), lerpf(FLY_Y, STAND, k) - HOME_HIGH * smoothstep(0.0, 0.25, k) * smoothstep(1.0, 0.75, k))
			tilt = sin(_t * 14.0) * 0.08
			if k >= 1.0:
				_go(Mode.SLEEP, SLEEP)
				_at = Vector2(0, STAND)
				_rest = rest_time
				_sprite.flip_h = false
	_sprite.position = _at
	_sprite.rotation = tilt
	_sprite.modulate.a = 0.7 if mode == Mode.HOME else 1.0   # (on its way home it's harmless)
	if cat and not cat.frozen:
		_check_cat(cat)

func _go(next: Mode, pose: Texture2D) -> void:
	mode = next
	_t = 0.0
	_sprite.texture = pose

## She's near, on about the same floor, and there's a path to fly on her side.
func _wakes(cat: Player) -> bool:
	var d := cat.global_position - global_position
	return absf(d.x) < reach and absf(d.y) < 330.0 and (fly_right if d.x > 0.0 else fly_left) > 200.0

func _check_cat(cat: Player) -> void:
	var feet := cat.global_position - global_position - _at
	if absf(feet.x) > HALF.x + 32.0 or feet.y < -HALF.y - 14.0 or feet.y - 92.0 > HALF.y:
		return
	if not cat.is_on_floor():
		if mode != Mode.HOME and cat.velocity.y >= 0.0 and feet.y < 18.0:
			cat.stomp_bounce_up()
			_bonk()
	elif mode == Mode.FLY and cat.can_be_hurt():
		Events.player_hurt.emit()

func hit_by_yarn() -> bool:
	if mode == Mode.BONKED:
		return false
	_bonk()
	return true

func yarn_target() -> Vector2:
	return global_position + _at

## It snaps shut, tumbles to the floor and fades.
func _bonk() -> void:
	mode = Mode.BONKED
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	_sprite.texture = SLEEP
	_sprite.modulate.a = 1.0
	var t := create_tween()
	t.tween_property(_sprite, "position:y", -34.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_sprite, "rotation", _dir * PI * 0.5, 0.25)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.4).set_delay(0.35)
	t.tween_callback(queue_free)
