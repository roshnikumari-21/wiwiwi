class_name PumpkinSlime
extends HopperSlime
## World 10's pumpkin slime: hops along its path like World 2's hopper. Squashed (stomped or hit with
## yarn) the big one SPLITS INTO TWO LITTLE ONES, which hop away to either side; each of them is squashed
## for good. Every squash gives a coin, so a whole pumpkin is worth three.
## Fair play: the little ones always jump AWAY from the middle (where she lands after bouncing), can't
## hurt her until they've landed and settled (LITTLE_SAFE), and hop lower. None of them ever hops off an
## edge: it looks for floor where it would land first. (Builder: 500 px of flat floor each side of it.)

@export var little: bool = false   ## one of the two halves

const LITTLE_SCALE := 0.62
const LITTLE_SAFE := 1.1       ## s after the split before a little one can hurt
const SPLIT_HOP := 190.0       ## px its first hop away carries it
const SPLIT_HEIGHT := 130.0

var _harmless := 0.0
var _hurt_reach := HURT_REACH
var _stomp_above := STOMP_ABOVE
var _first_hop := false

func _ready() -> void:
	if little:
		sprite.scale *= LITTLE_SCALE
		hop_height = 95.0
		hop_length = 90.0
		patrol_distance = 130.0
		_hurt_reach = 46.0
		_stomp_above = 18.0
		for node in [$Body, $Hitbox/Shape]:
			var shape: RectangleShape2D = node.shape.duplicate()
			shape.size *= LITTLE_SCALE
			node.shape = shape
			node.position.y *= LITTLE_SCALE
	super()

## The two halves pop up out of the squashed one and jump apart.
func _split() -> void:
	for side in [-1.0, 1.0]:
		var half: Node2D = load(scene_file_path).instantiate()   # (a script that names its own class crashes Godot on closing: plan.md §14.15)
		half.little = true
		half.position = position + Vector2(side * 22.0, -4.0)
		get_parent().add_child(half)
		half._jump_apart(side)

func _jump_apart(side: float) -> void:
	_harmless = LITTLE_SAFE
	_first_hop = true
	_dir = side
	sprite.flip_h = side < 0.0
	sprite.frame = 1
	var up := sqrt(2.0 * GRAVITY * SPLIT_HEIGHT)
	var far := SPLIT_HOP
	while far > 0.0 and not _floor_at(global_position.x + side * far):   # (near an edge: a shorter hop)
		far -= 40.0
	velocity = Vector2(side * maxf(far, 0.0) / (2.0 * up / GRAVITY), -up)

func _physics_process(delta: float) -> void:
	_harmless = maxf(_harmless - delta, 0.0)
	super(delta)
	if _first_hop and is_on_floor() and velocity.y >= 0.0:   # landed: from now on it hops around here
		_first_hop = false
		_home_x = global_position.x
		sprite.frame = 0
		_rest = 0.7

func _hop() -> void:
	if not _floor_at(global_position.x + _dir * hop_length):
		_dir = -_dir
		sprite.flip_h = _dir < 0.0
	var far := hop_length
	if not _floor_at(global_position.x + _dir * hop_length):
		hop_length = 0.0   # no room either way: a hop on the spot
	super()
	hop_length = far

## Is there floor at about this height at x (and no wall before it)?
func _floor_at(x: float) -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(0, -20)
	var reach := x + signf(x - from.x) * 40.0   # its body too, not only its middle
	if space.intersect_ray(PhysicsRayQueryParameters2D.create(from, Vector2(reach, from.y), 1)):
		return false
	return not space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(reach, from.y), Vector2(reach, from.y + 70.0), 1)).is_empty()

## The hopper's contact rules, sized to it: any touch while she's falling squashes it; on the ground
## walking into it hurts (a little one, only once it has settled).
func _check_cat() -> void:
	if _harmless > 0.0:
		return
	for body in hitbox.get_overlapping_bodies():
		if not body is Player or body.frozen:
			continue
		var cat := body as Player
		if not cat.is_on_floor():
			if cat.velocity.y > 0.0 or cat.global_position.y < global_position.y - _stomp_above:
				cat.stomp_bounce_up()
				_squash()
			return
		if absf(cat.global_position.x - global_position.x) < _hurt_reach and cat.can_be_hurt():
			Events.player_hurt.emit()

func hit_by_yarn() -> bool:
	return _harmless <= 0.0 and super()

func yarn_target() -> Vector2:
	return global_position + Vector2(0, -24 if little else -44)

func _squash() -> void:
	super()
	if not little:
		_split.call_deferred()
