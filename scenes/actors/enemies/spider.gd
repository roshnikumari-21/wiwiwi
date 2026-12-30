class_name Spider
extends Node2D
## World 10's fluffy spider. It sleeps high up on its thread. When the cat comes near below it, it wakes
## and its THREAD SHAKES (the warning, with a rustle and its shadow growing on the floor), then it drops to
## just above the floor, dangles there a moment and climbs back up to doze.
## Fair play: asleep and shaking it's harmless and out of reach; it always drops straight down on its own
## spot. Pass before it drops or once it has climbed over her head. Landing on it from above bonks it (it
## dangles low enough to jump on), yarn too. While it's down, walking into it hurts, and so does being
## under it; brushing it in the air doesn't (like the slimes).
## Origin = on the floor, right under it.

enum Mode { SLEEP, SHAKE, DROP, LOW, CLIMB, BONKED }

@export var rise: float = 330.0        ## px from the floor up to its middle when asleep
@export var reach: float = 200.0       ## px either side: she this close wakes it
@export var warn_time: float = 0.75
@export var drop_time: float = 0.4
@export var low_time: float = 0.7      ## s dangling near the floor
@export var climb_time: float = 1.5
@export var rest_time: float = 1.0     ## s asleep again before it can wake

const SLEEP := preload("res://assets/art/enemies/spider/spider_sleep.png")
const AWAKE := preload("res://assets/art/enemies/spider/spider_awake.png")
const BONK := preload("res://assets/art/enemies/spider/spider_bonk.png")
const LOW_Y := -64.0        ## its middle when it's down
const HALF := 46.0          ## its fluffy body (the legs don't hurt)
const STOMP_BELOW := 15.0   ## falling with her feet above this line (px below its middle) = a bonk

var mode := Mode.SLEEP
var _y := 0.0               ## its middle, relative to the floor
var _t := 0.0
var _rest := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # (its thread is drawn: both must move together)
	add_to_group("yarn_targets")
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	add_child(_sprite)
	_y = -rise
	_show(SLEEP)

func _show(tex: Texture2D) -> void:
	_sprite.texture = tex

func _physics_process(delta: float) -> void:
	if mode == Mode.BONKED:
		return
	var cat := get_tree().get_first_node_in_group("player") as Player
	var side := 0.0
	_t += delta
	match mode:
		Mode.SLEEP:
			_y = -rise + sin(_t * 1.6) * 5.0   # breathing on its thread
			_rest -= delta
			if _rest <= 0.0 and cat and not cat.frozen and absf(cat.global_position.x - global_position.x) < reach \
					and cat.global_position.y > global_position.y + _y and cat.global_position.y < global_position.y + 120.0:
				_go(Mode.SHAKE)
				_show(AWAKE)
				AudioManager.play_sfx_at("sfx_yarn", global_position + Vector2(0, _y), 1.4)
		Mode.SHAKE:
			side = sin(_t * 60.0) * 5.0
			if _t >= warn_time:
				_go(Mode.DROP)
		Mode.DROP:
			_y = lerpf(-rise, LOW_Y, pow(minf(_t / drop_time, 1.0), 2.0))
			if _t >= drop_time:
				_go(Mode.LOW)
				AudioManager.play_sfx_at("sfx_boing", global_position, 1.3)
		Mode.LOW:
			_y = LOW_Y - absf(sin(_t * 9.0)) * 14.0 * (1.0 - _t / low_time)   # a little bounce on the thread
			if _t >= low_time:
				_go(Mode.CLIMB)
		Mode.CLIMB:
			_y = lerpf(LOW_Y, -rise, smoothstep(0.0, 1.0, _t / climb_time))
			if _t >= climb_time:
				_go(Mode.SLEEP)
				_rest = rest_time
				_show(SLEEP)
	_sprite.position = Vector2(side, _y)
	queue_redraw()
	if cat and not cat.frozen:
		_check_cat(cat)

func _go(next: Mode) -> void:
	mode = next
	_t = 0.0

## Her origin is at her feet, she's about 100 px tall and 90 wide.
func _check_cat(cat: Player) -> void:
	var feet := cat.global_position - global_position
	if absf(feet.x) > HALF + 34.0 or feet.y < _y - HALF - 14.0 or feet.y - 95.0 > _y + HALF:
		return
	if not cat.is_on_floor() and _y > feet.y - 60.0:   # she's in the air and it isn't above her: never a hurt (like the slimes)
		if cat.velocity.y >= 0.0 and feet.y < _y + STOMP_BELOW:
			cat.stomp_bounce_up()
			_bonk()
	elif mode in [Mode.DROP, Mode.LOW, Mode.CLIMB] and cat.can_be_hurt():
		Events.player_hurt.emit()

func hit_by_yarn() -> bool:
	if mode == Mode.BONKED:
		return false
	_bonk()
	return true

func yarn_target() -> Vector2:
	return global_position + Vector2(0, _y)

## Dizzy, it lets go of its thread, tumbles off and fades.
func _bonk() -> void:
	mode = Mode.BONKED
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	_show(BONK)
	queue_redraw()
	var t := create_tween()
	t.tween_property(_sprite, "position:y", maxf(_sprite.position.y, LOW_Y) + 20.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.4).set_delay(0.45)
	t.tween_callback(queue_free)

## Its thread up out of the picture (wobbling while it shakes), and its shadow on the floor.
func _draw() -> void:
	if mode == Mode.BONKED:
		return
	var top := _y - 1100.0
	var line := PackedVector2Array()
	for k in 13:
		var y := lerpf(top, _y - 30.0, k / 12.0)
		var wave := sin(k * 2.2 + _t * 70.0) * 6.0 if mode == Mode.SHAKE and k < 12 else 0.0
		line.append(Vector2(wave + (_sprite.position.x if k == 12 else 0.0), y))
	draw_polyline(line, Color(0.25, 0.14, 0.3, 0.7), 9.0)
	draw_polyline(line, Color(0.96, 0.92, 1.0), 4.5)
	var near := clampf(1.0 - (-_y + LOW_Y) / rise, 0.0, 1.0)
	var grow := 0.3 + 0.6 * near
	if mode == Mode.SHAKE:
		grow = 0.3 + 0.4 * _t / warn_time
	draw_set_transform(Vector2(0, -3), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 62.0 * grow, Color(0.1, 0.0, 0.12, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
