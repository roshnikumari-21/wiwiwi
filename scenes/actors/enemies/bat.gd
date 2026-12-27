class_name Bat
extends Node2D
## World 6's new enemy (owners' plan, 24 Dec 2026). It hangs asleep under a ledge or a branch. When the
## cat comes below it, it WAKES (eyes glow, a squeak: the warning), then SWOOPS down in a curve towards
## her and up again on the other side, flies back to its perch and dozes off for a moment.
## Fair-play (§3): the swoop always waits for the warning and always follows the same curve, so it can
## be read and timed. Landing on it from above (her feet above its middle) bonks it; touching it any
## other way while it's flying hurts. Asleep or waking, it's harmless (it's out of reach up there).
## Origin = the middle of its body. Art faces left.

## A FLYER (patrol_range > 0, owners 27 Dec 2026): it never sleeps; it flaps back and forth over
## patrol_range px either side of its spot, bobbing gently, taking patrol_time s each way. Same rules:
## stomp it from above, touching it any other way hurts. `ember` = World 7's glowing ember bat.

enum Mode { SLEEP, WAKE, SWOOP, RETURN, BONKED, PATROL }

@export var patrol_range: float = 0.0     ## > 0: a patrolling flyer
@export var patrol_time: float = 2.4      ## s from one end to the other
@export var ember: bool = false           ## World 7: glowing orange-red

@export var trigger_reach: float = 300.0   ## px either side: the cat this close (and below) wakes it
@export var swoop_width: float = 560.0     ## px from the perch to the far end of the swoop
@export var swoop_depth: float = 300.0     ## px it dips below the perch at the lowest point
@export var swoop_time: float = 1.6        ## s for the swoop
@export var return_time: float = 1.3       ## s to fly back to the perch
@export var warn_time: float = 0.6         ## s awake before it swoops (the warning)
@export var rest_time: float = 1.2         ## s asleep again before it can wake

const SLEEP := preload("res://assets/art/enemies/bat/bat_sleep.png")
const WAKE := preload("res://assets/art/enemies/bat/bat_wake.png")
const FLY := [preload("res://assets/art/enemies/bat/bat_fly_0.png"), preload("res://assets/art/enemies/bat/bat_fly_1.png")]
const BONK := preload("res://assets/art/enemies/bat/bat_bonk.png")
const HANG_DROP := 30.0    ## px the hanging art sits lower (its feet near the perch above the body)
const HIT_RADIUS := 48.0   ## its body, about the size of the art's furry middle
const STOMP_ABOVE := 22.0  ## her feet higher than this above its middle = a bonk
const FLAP := 0.12         ## s per wing frame

var mode := Mode.SLEEP
var _home: Vector2
var _dir := -1.0
var _t := 0.0
var _rest := 0.0
var _flap := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # smooth on 90/120 Hz screens
	_home = position
	add_to_group("yarn_targets")
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sprite)
	_show(SLEEP, HANG_DROP)
	if ember:
		modulate = Color(1.5, 0.85, 0.55)
	if patrol_range > 0.0:
		mode = Mode.PATROL
		_t = fposmod(position.x * 0.0007, 2.0)   # neighbours out of step

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	match mode:
		Mode.PATROL:
			_t += delta / patrol_time
			var k := fposmod(_t, 2.0)                       # 0..2: there and back
			var along := -cos(PI * k)                       # -1 .. 1 .. -1, easing at the ends
			_dir = 1.0 if k < 1.0 else -1.0
			position = _home + Vector2(along * patrol_range, sin(_t * PI * 2.0) * 18.0)
			_fly(delta)
		Mode.SLEEP:
			_rest -= delta
			if _rest <= 0.0 and cat and not cat.frozen and _cat_below(cat):
				_dir = 1.0 if cat.global_position.x > global_position.x else -1.0
				mode = Mode.WAKE
				_t = 0.0
				_show(WAKE, HANG_DROP)
				AudioManager.play_sfx_at("sfx_jump", global_position, 1.9)   # a little squeak
		Mode.WAKE:
			_t += delta
			if _t >= warn_time:
				mode = Mode.SWOOP
				_t = 0.0
		Mode.SWOOP:
			_t += delta / swoop_time
			position = _home + Vector2(_dir * swoop_width * _t, swoop_depth * sin(PI * minf(_t, 1.0)))
			_fly(delta)
			if _t >= 1.0:
				mode = Mode.RETURN
				_t = 0.0
		Mode.RETURN:
			_t += delta / return_time
			var from := _home + Vector2(_dir * swoop_width, 0.0)
			position = from.lerp(_home, smoothstep(0.0, 1.0, minf(_t, 1.0))) + Vector2(0, -40.0 * sin(PI * minf(_t, 1.0)))
			_fly(delta, -_dir)
			if _t >= 1.0:
				position = _home
				mode = Mode.SLEEP
				_rest = rest_time
				_show(SLEEP, HANG_DROP)
	if mode in [Mode.SWOOP, Mode.RETURN, Mode.PATROL] and cat:
		_check_cat(cat)

## The cat is below the perch and within reach to the side.
func _cat_below(cat: Player) -> bool:
	return absf(cat.global_position.x - _home.x) < trigger_reach and cat.global_position.y > _home.y + 40.0

func _fly(delta: float, facing := 0.0) -> void:
	_flap += delta
	_show(FLY[int(_flap / FLAP) % 2], 0.0)
	_sprite.flip_h = (facing if facing != 0.0 else _dir) > 0.0   # the art faces left

func _show(texture: Texture2D, drop: float) -> void:
	_sprite.texture = texture
	_sprite.offset = Vector2(0, drop)

func _check_cat(cat: Player) -> void:
	if cat.frozen:
		return
	# touching: side by side, her feet below the bat's top and her middle above its bottom
	# (her origin is at her feet; the bat's body is about 2 x HIT_RADIUS across)
	var feet := cat.global_position
	var touching := absf(feet.x - global_position.x) < HIT_RADIUS + 30.0 \
		and feet.y > global_position.y - HIT_RADIUS - 25.0 and feet.y - 110.0 < global_position.y + HIT_RADIUS
	if not touching:
		return
	if not cat.is_on_floor() and feet.y < global_position.y - STOMP_ABOVE:
		cat.stomp_bounce_up()
		_bonk()
	elif cat.can_be_hurt():
		Events.player_hurt.emit()

## Hit by a thrown yarn ball: bonked, like a stomp (asleep up on its perch it's out of reach).
func hit_by_yarn() -> bool:
	if mode == Mode.BONKED:
		return false
	_bonk()
	return true

func yarn_target() -> Vector2:
	return global_position

func _bonk() -> void:
	mode = Mode.BONKED
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	_show(BONK, 0.0)
	var t := create_tween()
	t.tween_property(self, "position:y", position.y + 260.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.3)
	t.tween_callback(queue_free)
