extends CharacterBody2D
## A thrown YARN BALL (owners, 27 Dec 2026): flies forward in a low arc, bounces along the ground a few
## times, and squishes the first enemy it touches (a slime, a bat, a hedgehog, a mole that's up...). Fire
## (an ember hopper, a fire vent burning) burns it up. Gone after a wall or a moment.
## Thrown UNDERWATER (World 9, owners 30 Dec 2026) it floats straight on, a little slower, and curls towards
## a jellyfish or a pufferfish (any target) just ahead of it.

const ART := preload("res://assets/art/objects/yarn_ball.png")
const SPEED := 950.0
const LIFT := 380.0
const GRAVITY := 2400.0
const LIFE := 1.6
const HIT := 62.0
const SEA_SPEED := 720.0
const SEA_LIFE := 1.3
const SEA_HIT := 78.0
const SEA_CURL := 330.0    ## px/s it can bend up or down towards a target

var dir := 1.0
var _bounce := 560.0
var _life := LIFE
var _sea := false
var _sprite: Sprite2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	add_child(_sprite)
	velocity = Vector2(dir * SPEED, -LIFT)
	for z in get_tree().get_nodes_in_group("swim_zones"):
		if z.contains(global_position):
			_sea = true
			velocity = Vector2(dir * SEA_SPEED, 0)
			_life = SEA_LIFE

func _physics_process(delta: float) -> void:
	_life -= delta
	if _sea:
		velocity.y = move_toward(velocity.y, _curl(), 1800.0 * delta)
	else:
		velocity.y += GRAVITY * delta
	move_and_slide()
	_sprite.rotation += dir * 14.0 * delta
	if is_on_floor() and not _sea:
		velocity.y = -_bounce
		_bounce *= 0.6
	for i in get_slide_collision_count():   # bumped into something solid that reacts (a switch box)
		var hit := get_slide_collision(i).get_collider()
		if hit and hit.has_method("hit_by_yarn") and hit.hit_by_yarn():
			_poof()
			return
	for t in get_tree().get_nodes_in_group("yarn_targets"):   # (before the wall check: a switch box is solid)
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			continue
		if global_position.distance_to(t.yarn_target()) < (SEA_HIT if _sea else HIT) and t.hit_by_yarn():
			_poof()
			return
	if is_on_wall() or _life <= 0.0:
		_poof()

## Underwater: up or down towards the nearest target up to 600 px ahead (and not too far above or below).
func _curl() -> float:
	var best := 600.0
	var aim := 30.0   # nothing ahead: it sinks very gently
	for t in get_tree().get_nodes_in_group("yarn_targets"):
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			continue
		var d: Vector2 = t.yarn_target() - global_position
		if d.x * dir > 0.0 and absf(d.x) < best and absf(d.y) < 260.0:
			best = absf(d.x)
			aim = clampf(d.y * SEA_SPEED / maxf(best, 60.0), -SEA_CURL, SEA_CURL)
	return aim

func _poof() -> void:
	Fx.spawn(self, &"stars", global_position, 0.5)
	queue_free()
