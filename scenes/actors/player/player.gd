class_name Player
extends CharacterBody2D
## The kitten. Origin = between the feet. Movement numbers are @export so they can be tuned in the Inspector.

@export_group("Run")
@export var run_speed: float = 520.0
@export var acceleration: float = 6500.0
@export var deceleration: float = 8000.0
@export var air_control: float = 0.8   ## 1.0 = same grip in the air as on the ground

@export_group("Jump")
@export var jump_height: float = 300.0     ## pixels, for a full (held) jump
@export var time_to_apex: float = 0.42     ## seconds from take-off to the top
@export var fall_gravity_scale: float = 1.5  ## falling is faster than rising: feels snappier
@export var jump_cut: float = 0.45         ## releasing jump early keeps this share of the upward speed
@export var max_fall_speed: float = 1500.0
@export var coyote_time: float = 0.12      ## can still jump this long after walking off a ledge
@export var jump_buffer: float = 0.12      ## a jump pressed this long before landing still counts

@export_group("Hurt")
@export var safe_time: float = 1.2         ## after a respawn, hazards can't hurt her for this long
@export var stomp_bounce: float = 0.7      ## bounce off a stomped enemy, as a share of a full jump

@export_group("Energy")
@export var energy_seconds: float = 35.0   ## seconds of moving on a full tank
@export var tired_speed: float = 0.65      ## share of run speed left when energy is empty (never a fail)
@export var ice_grip: float = 0.2          ## on ice: share of the usual acceleration (slow to get going and to turn)
@export var ice_slide: float = 0.04        ## on ice: share of the usual braking (she slides ~420 px to a stop; owners 14 Nov 2026: "more slippery")
var on_ice := false                        ## standing on slippery ice (World 4)
@export var quicksand_speed: float = 0.5   ## on quicksand: share of her speed (World 5)
@export var sink_walking: float = 15.0     ## on quicksand: px per second she sinks while walking
@export var sink_still: float = 50.0       ## ...and while standing still (under in ~2 s)
const SINK_UNDER := 100.0                  ## sunk this deep = swallowed (like falling in water)
const SINK_RECOVER := 500.0                ## px per second she comes back up once off the quicksand
const COVER_WIDTH := 180.0                 ## the patch of quicksand drawn over her as she sinks
var on_quicksand := false                  ## standing on quicksand
var sunk := 0.0                            ## how deep she has sunk into it (px)
var _quick_block: GroundBlock              ## the quicksand under her
var _dip := 0.0                            ## the tired walk's little dip at each step
var _cover: Node2D                         ## quicksand drawn over her legs while she sinks

@export_group("Idle")
@export var breath_amount: float = 0.012   ## how much she rises when breathing (1.2 %)
@export var breath_period: float = 2.6     ## seconds per breath

@onready var sprite: AnimatedSprite2D = $Sprite

var _breath_time := 0.0
var _trudge_time := 0.0
const TRUDGE_STEPS := 3.2   ## heavy steps per second at full run speed
## The cat's art sits this many px down into the ground strip (owners, 19 Nov 2026: standing exactly on
## the walkable edge her paws looked lifted above the ground, like the mole and milk bowl did). Art only:
## her collision and jumps are unchanged.
const ART_SINK := 10.0
const TRUDGE_DIP := 3.0     ## px the body sinks at each step (a small extra heaviness on the walk)
var energy := 1.0 : set = set_energy   ## 0..1; drains while moving, milk refills it
const LIFT_ACCEL := 2400.0   ## px/s² she speeds up / slows to a steam vent's lift
var _lift_speed := 0.0
var _lift_left := 0.0
var frozen := false     ## true when the level is over: no input, gravity only
var _safe_left := 0.0   ## seconds of "can't be hurt" left
var _walk_target := NAN ## while frozen, the game can walk her to this x (e.g. into the girl's arms)

signal arrived          ## reached the walk_to() target

var _in_jump := false   ## true from take-off until touchdown: keeps the leap pose for the whole arc
var _coyote_left := 0.0
var _buffer_left := 0.0
var _was_on_floor := true
var _fall_peak_speed := 0.0
var _squash: Tween
var _base_scale: Vector2

# Physics derived from height + time, so designers tune in "pixels" and "seconds".
var _jump_speed: float
var _rise_gravity: float

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # smooth on 90/120 Hz screens
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # its bob / dip are set each frame
	CatSkins.apply(sprite)   # the colour chosen in the Cat Shop
	_make_cover()
	_base_scale = sprite.scale
	_rise_gravity = 2.0 * jump_height / (time_to_apex * time_to_apex)
	_jump_speed = -2.0 * jump_height / time_to_apex

## World 8 space: LOW GRAVITY (the level sets it). The same take-off speed, less pull: she jumps higher
## (300 px / scale) and floats down slowly (her fastest fall is slower too).
var gravity_scale := 1.0
func set_low_gravity(scale: float) -> void:
	gravity_scale = scale
	_rise_gravity = 2.0 * jump_height / (time_to_apex * time_to_apex) * scale
	max_fall_speed = 1500.0 * sqrt(scale)

## World 8 boost ring: fly at `vel` px/s in a straight line for `time` s (no gravity, no steering), then
## carry on gently and fall as usual. A ring calls this.
const BOOST_CARRY := 0.32
var _boost_left := 0.0
var _boost_vel := Vector2.ZERO
func boost(vel: Vector2, time: float) -> void:
	_boost_vel = vel
	_boost_left = time
	_in_jump = false
	velocity = vel

func is_boosting() -> bool:
	return _boost_left > 0.0

## --- World 9: SWIMMING (owners' plan, 29 Dec 2026) -------------------------------------------------
## Inside a SwimZone: tap jump = a swim stroke up, she sinks slowly when you let go, left / right steer
## freely (a little slower than running); jump near the surface = out of the water (a full jump, onto the
## shore). Her bubble helmet's AIR drains underwater (AIR_SECONDS for a full helmet) and refills on land
## and at air bubbles; out of air = a lost heart and a fresh breath.
const SWIM_SPEED := 380.0
const SWIM_ACCEL := 1400.0
const SINK_SPEED := 140.0
const SINK_ACCEL := 600.0
const STROKE := 560.0
const STROKE_GAP := 0.2
const SURFACE_EXIT := 100.0   ## px under the surface her middle may be to jump out
const AIR_SECONDS := 14.0
const AIR_REFILL := 0.8       ## per second, out of the water
var air := 1.0
var swimming := false
var _zone: Node2D = null
var _stroke_left := 0.0
var _leap_out_left := 0.0

func _swim_check() -> bool:
	var mid := global_position + Vector2(0, -60)
	var was := swimming
	swimming = false
	_zone = null
	for z in get_tree().get_nodes_in_group("swim_zones"):
		if z.contains(mid):
			swimming = true
			_zone = z
			break
	if swimming and not was:
		_in_jump = false
		velocity.y = minf(velocity.y, 260.0)   # a soft splash in, not a dive to the bottom
		AudioManager.play_sfx("sfx_splash", 1.2)
	return swimming

func _swim(delta: float) -> void:
	_stroke_left = maxf(_stroke_left - delta, 0.0)
	var dir := Input.get_axis("move_left", "move_right")
	var current := 0.0
	if _wind_left > 0.0:   # a water current carries her along
		_wind_left -= delta
		current = _wind
	var target_x := dir * SWIM_SPEED * _speed_factor() + current
	if _ride_left > 0.0:   # (tired or not: the sea does the work)
		_ride_left -= delta
		target_x = _ride + dir * RIDE_STEER
	velocity.x = move_toward(velocity.x, target_x, SWIM_ACCEL * delta)
	if dir != 0.0:
		sprite.flip_h = dir < 0.0
	if _lift_left > 0.0:   # in a bubble stream: carried up fast
		_lift_left -= delta
		velocity.y = move_toward(velocity.y, -_lift_speed, 2600.0 * delta)
	else:
		velocity.y = move_toward(velocity.y, SINK_SPEED, SINK_ACCEL * delta)
	if Input.is_action_just_pressed("jump") and _stroke_left <= 0.0:
		var depth: float = global_position.y - 60.0 - _zone.surface_y()
		if depth < SURFACE_EXIT:
			velocity.y = _jump_speed   # out of the water, onto the shore: a full leap, however short the tap
			_in_jump = true
			_leap_out_left = 0.5
		else:
			velocity.y = -STROKE
		_stroke_left = STROKE_GAP
		AudioManager.play_sfx("sfx_jump", 0.8)
	air -= delta / AIR_SECONDS
	if air <= 0.0:
		air = 0.5
		if can_be_hurt():
			Events.player_hurt.emit()
	Events.air_changed.emit(air, true)
	var pose := "swim" if absf(velocity.x) > 40.0 or velocity.y < -100.0 else "float"
	sprite.play("tired_" + pose if is_tired() else pose)   # out of energy: her sleepy face in the helmet
	sprite.speed_scale = 1.0

func _breathe_air(delta: float) -> void:
	if air < 1.0:
		air = minf(air + AIR_REFILL * delta, 1.0)
		Events.air_changed.emit(air, false)

## An air bubble: a full helmet again.
func refill_air() -> void:
	air = 1.0
	Events.air_changed.emit(air, swimming)

## How high a full jump goes now (px).
func jump_peak() -> float:
	return _jump_speed * _jump_speed / (2.0 * _rise_gravity)

func _process(delta: float) -> void:
	_breathe(delta)
	_trudge(delta)
	sprite.position.y = ART_SINK + _dip + sunk
	_update_cover()

func _physics_process(delta: float) -> void:
	_safe_left = max(_safe_left - delta, 0.0)
	if _boost_left > 0.0 and not frozen:   # a boost ring: she flies straight, no gravity, no steering
		_boost_left -= delta
		velocity = _boost_vel
		if _boost_left <= 0.0:
			velocity = _boost_vel * BOOST_CARRY   # then a gentle carry on, and normal falling
		move_and_slide()
		_after_move()
		_update_animation()
		return
	if not frozen and _swim_check():   # World 9: in the sea she swims
		_swim(delta)
		_handle_throw(delta)
		move_and_slide()
		_use_energy(delta)
		return
	_breathe_air(delta)
	_leap_out_left = maxf(_leap_out_left - delta, 0.0)
	_apply_gravity(delta)
	if frozen:
		_auto_walk(delta)
	else:
		_handle_jump(delta)
		_handle_run(delta)
		_handle_throw(delta)
	var rising := velocity.y < 0.0
	move_and_slide()
	if rising and is_on_ceiling():
		_bump_head()
	_after_move()
	_sink(delta)
	_use_energy(delta)
	_update_animation()

## Jumped into something from below: tell it (bump crates pop out a coin).
func _bump_head() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.5 and hit.get_collider().has_method("bumped_from_below"):
			hit.get_collider().bumped_from_below()

## A wind gust pushes her (px/s, + = right); a zone calls this each physics step while it blows.
var _wind := 0.0
var _wind_left := 0.0

func blow(speed: float) -> void:
	_wind = speed
	_wind_left = 0.08

## World 9's current ride: it carries her at this speed (px/s) while she's in it; she only steers.
const RIDE_STEER := 140.0   ## px/s she can slow down or hurry on in it
var _ride := 0.0
var _ride_left := 0.0

func ride(speed: float) -> void:
	_ride = speed
	_ride_left = 0.08

## World 7's steam vents lift her: each physics step a vent she's in calls lift(); it lasts a moment.
## World 9's bubble streams: like lift(), but the speed is set as given (it fades near a stream's top).
func set_lift(speed: float) -> void:
	_lift_speed = speed
	_lift_left = 0.08

func lift(speed: float) -> void:
	_lift_speed = maxf(_lift_speed if _lift_left > 0.0 else 0.0, speed)
	_lift_left = 0.08

func _apply_gravity(delta: float) -> void:
	if _lift_left > 0.0:   # in steam: float up towards the lift speed instead of falling
		_lift_left -= delta
		velocity.y = move_toward(velocity.y, -_lift_speed, LIFT_ACCEL * delta)
		return
	if is_on_floor():
		return
	var g := _rise_gravity * (fall_gravity_scale if velocity.y > 0.0 else 1.0)
	velocity.y = min(velocity.y + g * delta, max_fall_speed)

## Throw a yarn ball (owners, 27 Dec 2026): the throw button / X, if she carries one; a short pause
## between throws.
const THROW_GAP := 0.35
var _throw_left := 0.0

func _handle_throw(delta: float) -> void:
	_throw_left = maxf(_throw_left - delta, 0.0)
	if not Input.is_action_just_pressed("throw") or _throw_left > 0.0 or GameState.yarn_balls <= 0:
		return
	_throw_left = THROW_GAP
	GameState.yarn_balls -= 1
	Events.yarn_balls_changed.emit(GameState.yarn_balls)
	var ball: Node2D = preload("res://scenes/objects/yarn_ball.tscn").instantiate()
	ball.dir = -1.0 if sprite.flip_h else 1.0
	ball.position = global_position + Vector2(ball.dir * 50.0, -60.0)
	get_parent().add_child(ball)
	AudioManager.play_sfx("sfx_jump", 1.4)
	_do_squash(Vector2(1.1, 0.92))

func _handle_jump(delta: float) -> void:
	_coyote_left = coyote_time if is_on_floor() else max(_coyote_left - delta, 0.0)
	_buffer_left = jump_buffer if Input.is_action_just_pressed("jump") else max(_buffer_left - delta, 0.0)

	if _buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = _jump_speed
		_in_jump = true
		AudioManager.play_sfx("sfx_jump")
		_buffer_left = 0.0
		_coyote_left = 0.0
		_do_squash(Vector2(0.85, 1.15))

	# Variable height: letting go of jump while rising cuts the jump short.
	if Input.is_action_just_released("jump") and velocity.y < 0.0 and _leap_out_left <= 0.0:
		velocity.y *= jump_cut

func _handle_run(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	var grip := 1.0 if is_on_floor() else air_control
	var speed_up := acceleration * grip
	var slow_down := deceleration * grip
	if on_ice and is_on_floor():   # World 4: slippery — slow to get going, slower to stop or turn
		speed_up = acceleration * ice_grip
		slow_down = deceleration * ice_slide
	var wind := 0.0
	if _wind_left > 0.0:   # a wind gust (World 6+ twist): it shifts where she's heading, on the ground and in the air
		_wind_left -= delta
		wind = _wind
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * run_speed * _speed_factor() + wind, speed_up * delta)
		sprite.flip_h = direction < 0.0
	else:
		velocity.x = move_toward(velocity.x, wind, slow_down * delta)

## Standing on slippery ice or on quicksand? (a GroundBlock with that theme under her feet)
func _check_ice() -> void:
	if not is_on_floor():
		on_quicksand = false
		return   # keeps on_ice in the air: she lands with the same grip she left with
	on_ice = false
	on_quicksand = false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var block := hit.get_collider() as GroundBlock
		if hit.get_normal().y < -0.5 and block:
			if block.theme == "ice":
				on_ice = true
			elif block.theme == "quicksand":
				on_quicksand = true
				_quick_block = block

## World 5 quicksand: on it she sinks — slowly while walking, faster standing still. Jumping (or
## stepping off) brings her straight back up. Sunk all the way: like falling in water.
func _sink(delta: float) -> void:
	if frozen:
		return
	if on_quicksand:
		sunk += delta * (sink_walking if absf(velocity.x) > 30.0 else sink_still)
		if sunk >= SINK_UNDER:
			sunk = SINK_UNDER
			AudioManager.play_sfx("sfx_splash", 0.6)
			Events.player_fell_in_water.emit()
	else:
		sunk = maxf(sunk - SINK_RECOVER * delta, 0.0)

## The quicksand over her legs: the block's own top and swirls, lined up with its pattern, so she
## looks like she's in the sand (only where the quicksand is).
func _make_cover() -> void:
	_cover = Node2D.new()
	_cover.name = "SandCover"
	_cover.visible = false
	var kit: Dictionary = GroundBlock.KITS["quicksand"]
	for part in ["fill", "top"]:   # the top's soft lower edge blends over the swirls, like on the block
		var piece := Sprite2D.new()
		piece.name = part
		piece.texture = kit[part]
		piece.centered = false
		piece.region_enabled = true
		piece.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_cover.add_child(piece)
	add_child(_cover)   # after the sprite: drawn over her

func _update_cover() -> void:
	var show := sunk > 0.5 and _quick_block != null and is_instance_valid(_quick_block)
	_cover.visible = show
	if not show:
		return
	var kit: Dictionary = GroundBlock.KITS["quicksand"]
	var block_pos := _quick_block.global_position
	var left := maxf(global_position.x - COVER_WIDTH * 0.5, block_pos.x)
	var right := minf(global_position.x + COVER_WIDTH * 0.5, block_pos.x + _quick_block.size.x)
	var width := maxf(right - left, 0.0)
	var top: Sprite2D = _cover.get_node("top")
	var fill: Sprite2D = _cover.get_node("fill")
	var top_h := float(top.texture.get_height())
	var fill_top: float = kit.fill_from
	top.position = Vector2(left, block_pos.y - kit.top_surface) - global_position
	top.region_rect = Rect2(fposmod(left - block_pos.x, top.texture.get_width()), 0, width, top_h)
	fill.position = Vector2(left, block_pos.y + fill_top) - global_position
	fill.region_rect = Rect2(fposmod(left - block_pos.x, fill.texture.get_width()), 0, width, SINK_UNDER + 140.0)

func _after_move() -> void:
	_check_ice()
	if not is_on_floor():
		_fall_peak_speed = max(_fall_peak_speed, velocity.y)
	elif not _was_on_floor:
		_in_jump = false
		if _fall_peak_speed > 500.0:
			_do_squash(Vector2(1.18, 0.82))
			if not is_tired():   # the landing pose has wide-awake eyes; tired, she keeps her sleepy face
				sprite.play("land")
			Fx.spawn(self, &"dust", global_position + Vector2(0, -30), 0.45)
			AudioManager.play_sfx("sfx_land")
		_fall_peak_speed = 0.0
	_was_on_floor = is_on_floor()

func _update_animation() -> void:
	if frozen and sprite.animation in ["cheer", "hurt"]:
		return
	# Tired (no energy): her sleepy face everywhere — standing, trudging and in the air.
	var tired := is_tired()
	if not is_on_floor():
		# A jump keeps the leap pose up and down; "fall" is only for drops without a jump.
		if tired:
			sprite.play("tired_air")
		else:
			sprite.play("jump" if _in_jump or velocity.y < 0.0 else "fall")
	elif sprite.animation == "land" and sprite.is_playing() and abs(velocity.x) < 60.0:
		return  # let the landing finish unless the player starts running
	elif abs(velocity.x) > 20.0 and on_ice and Input.get_axis("move_left", "move_right") == 0.0:
		sprite.play("sleepy" if tired else "idle")   # gliding on ice: legs still, she just slides
	elif abs(velocity.x) > 20.0:
		sprite.play("tired_walk" if tired else "walk")
	else:
		sprite.play("sleepy" if tired else "idle")
	# Tired legs move slower, matching the slower speed.
	sprite.speed_scale = _speed_factor() if sprite.animation in ["walk", "tired_walk"] else 1.0

# Tired walking: she walks with the six walking drawings wearing her sleepy face (cat_T3..T8, made by
# tools/art_pipeline/make_tired_walk.py), legs slowed to her tired speed, and her body sinks a little
# at each heavy step.
func _trudge(delta: float) -> void:
	if sprite.animation == "tired_walk" and is_on_floor():
		_trudge_time += delta * TRUDGE_STEPS * absf(velocity.x) / run_speed
		var step := absf(sin(_trudge_time * PI))
		_dip = step * TRUDGE_DIP
	elif _trudge_time != 0.0:
		_trudge_time = 0.0
		_dip = 0.0
		sprite.rotation = 0.0

# Gentle breathing while standing still, done by scaling (no extra frames, so nothing can wobble).
func _breathe(delta: float) -> void:
	var squashing := _squash != null and _squash.is_running()
	if squashing:
		return
	if sprite.animation == "idle" and is_on_floor():
		_breath_time += delta
		var s := sin(_breath_time * TAU / breath_period)
		sprite.scale = _base_scale * Vector2(1.0 - breath_amount * 0.5 * s, 1.0 + breath_amount * s)
	elif _breath_time != 0.0:
		_breath_time = 0.0
		sprite.scale = _base_scale

func _do_squash(amount: Vector2) -> void:
	if _squash:
		_squash.kill()
	_squash = create_tween()
	_squash.tween_property(sprite, "scale", _base_scale * amount, 0.07)
	_squash.tween_property(sprite, "scale", _base_scale, 0.14)

func set_energy(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if value != energy:
		energy = value
		Events.energy_changed.emit(energy)

func is_tired() -> bool:
	return energy <= 0.0

## Drank milk: full energy again, with a happy little hop of the sprite.
func refill_energy() -> void:
	energy = 1.0
	_do_squash(Vector2(0.9, 1.12))

func _use_energy(delta: float) -> void:
	if not frozen and abs(velocity.x) > 20.0:
		energy -= delta / energy_seconds

func _speed_factor() -> float:
	var factor := tired_speed if is_tired() else 1.0
	if on_quicksand:
		factor *= quicksand_speed
	return factor

## Put the cat back at a point (after a pit fall), with a short blink so the player sees where she is.
func respawn_at(point: Vector2) -> void:
	global_position = point
	reset_physics_interpolation()   # a jump to the flag, not a slide across the level
	velocity = Vector2.ZERO
	_in_jump = false
	_boost_left = 0.0
	air = 1.0
	Events.air_changed.emit(air, false)
	_fall_peak_speed = 0.0
	frozen = false
	sunk = 0.0
	on_quicksand = false
	_safe_left = safe_time
	sprite.flip_h = false
	sprite.modulate.a = 1.0
	sprite.play("idle")
	var blink := create_tween().set_loops(7)
	blink.tween_property(sprite, "modulate:a", 0.3, 0.08)
	blink.tween_property(sprite, "modulate:a", 1.0, 0.08)

## Take over and walk her to an x position (cutscenes). Await `arrived`.
func walk_to(x: float) -> void:
	frozen = true
	_walk_target = x

func _auto_walk(delta: float) -> void:
	if is_nan(_walk_target):
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
		return
	var dx := _walk_target - global_position.x
	if abs(dx) < 8.0:
		velocity.x = 0.0
		_walk_target = NAN
		arrived.emit()
	else:
		velocity.x = sign(dx) * run_speed * 0.5
		sprite.flip_h = dx < 0.0

## Hazards ask this before hurting her (just respawned, or already hurt).
func can_be_hurt() -> bool:
	return _safe_left <= 0.0 and not frozen

## Got hurt: a little knock-back hop and the hurt pose; the level decides what happens next.
func knock_back() -> void:
	frozen = true
	var away := 1.0 if sprite.flip_h else -1.0
	velocity = Vector2(away * 220.0, _jump_speed * 0.45)
	sprite.play("hurt")

## Landed on an enemy: bounce up (holding jump doesn't matter, it's always the same bounce).
func stomp_bounce_up() -> void:
	velocity.y = _jump_speed * stomp_bounce
	_in_jump = true
	_do_squash(Vector2(0.85, 1.15))

## Fell into water: she drifts down and fades out under the waves.
func sink() -> void:
	frozen = true
	velocity = Vector2(velocity.x * 0.2, minf(velocity.y, 200.0))
	create_tween().tween_property(sprite, "modulate:a", 0.0, 0.5)

## Landed on a bouncy mushroom: launched up. `height` is a share of a full jump (2.2 = 2.2x as high).
func mushroom_bounce(height: float) -> void:
	velocity.y = _jump_speed * sqrt(height)
	_in_jump = true
	_fall_peak_speed = 0.0
	_do_squash(Vector2(0.8, 1.2))

## Out of hearts: stop and look sad.
func give_up() -> void:
	frozen = true
	velocity = Vector2.ZERO
	sprite.play("hurt")
