extends CharacterBody2D
## A thrown YARN BALL (owners, 27 Dec 2026): flies forward in a low arc, bounces along the ground a few
## times, and squishes the first enemy it touches (a slime, a bat, a hedgehog, a mole that's up...). Fire
## (an ember hopper, a fire vent burning) burns it up. Gone after a wall or a moment.

const ART := preload("res://assets/art/objects/yarn_ball.png")
const SPEED := 950.0
const LIFT := 380.0
const GRAVITY := 2400.0
const LIFE := 1.6
const HIT := 62.0

var dir := 1.0
var _bounce := 560.0
var _life := LIFE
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

func _physics_process(delta: float) -> void:
	_life -= delta
	velocity.y += GRAVITY * delta
	move_and_slide()
	_sprite.rotation += dir * 14.0 * delta
	if is_on_floor():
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
		if global_position.distance_to(t.yarn_target()) < HIT and t.hit_by_yarn():
			_poof()
			return
	if is_on_wall() or _life <= 0.0:
		_poof()

func _poof() -> void:
	Fx.spawn(self, &"stars", global_position, 0.5)
	queue_free()
