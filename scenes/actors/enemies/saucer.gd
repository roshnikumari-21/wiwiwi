class_name Saucer
extends Node2D
## World 8's new enemy (owners' plan, 28 Dec 2026): a little alien in a bubble SAUCER. It hovers back
## and forth over patrol_range px either side of its spot, bobbing gently. Every drop_every s it STOPS,
## its underside GLOWS and a glowing spot shows on the ground below (the warning, warn_time s), then it
## DROPS A STAR BLOB that falls slowly straight down (it hurts) and pops on the ground; then it flies on.
## Landing on its bubble from above bonks it (a coin, like a slime); so does a yarn ball. Touching it any
## other way hurts. Origin = the middle of its bubble; `above` = px over the ground below it.

enum Mode { FLY, GLOW, BONKED }

@export var patrol_range: float = 300.0   ## px either side of its spot
@export var patrol_time: float = 3.0      ## s from one end to the other
@export var drop_every: float = 3.2       ## s of flying between drops
@export var warn_time: float = 0.9        ## s it glows before a drop (the warning)
@export var offset: float = 0.0           ## s: shifts its drop rhythm (neighbours out of step)
@export var above: float = 300.0          ## px over the ground (where the blobs pop)

const ART := "res://assets/art/enemies/saucer/"
const FLY := [preload(ART + "saucer_fly_0.png"), preload(ART + "saucer_fly_1.png")]
const GLOW := preload(ART + "saucer_glow.png")
const BONK := preload(ART + "saucer_bonk.png")
const BLOB := preload(ART + "star_blob.png")
const HIT_RADIUS := 62.0    ## its saucer, about
const STOMP_ABOVE := 20.0   ## her feet higher than this above its middle = a bonk
const BLOB_SPEED := 300.0   ## px/s: slow enough to step out from under
const BLOB_RADIUS := 30.0
const BLOB_FROM := 70.0     ## px below its middle where a blob starts

var mode := Mode.FLY
var _home: Vector2
var _phase := 0.0           ## 0..2: where it is on its back-and-forth
var _t := 0.0
var _until_drop := 0.0
var _dir := 1.0
var _sprite: Sprite2D
var _blobs: Array[Sprite2D] = []
var _ground_y := 0.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_to_group("yarn_targets")
	add_to_group("saucers")
	_home = position
	_ground_y = global_position.y + above
	_sprite = Sprite2D.new()
	_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sprite.texture = FLY[0]
	add_child(_sprite)
	_phase = fposmod(position.x * 0.0007, 2.0)
	_until_drop = drop_every - fposmod(offset, drop_every)

func _physics_process(delta: float) -> void:
	_t += delta
	_move_blobs(delta)
	if mode == Mode.BONKED:
		return
	if mode == Mode.FLY:
		var before := position.x
		_phase = fposmod(_phase + delta / patrol_time, 2.0)
		var k := _phase if _phase < 1.0 else 2.0 - _phase
		position.x = _home.x + patrol_range * (k * k * (3.0 - 2.0 * k) * 2.0 - 1.0)
		if absf(position.x - before) > 0.01:
			_dir = signf(position.x - before)
		_sprite.texture = FLY[int(_t / 0.25) % 2]
		_until_drop -= delta
		if _until_drop <= 0.0:
			mode = Mode.GLOW
			_until_drop = warn_time
			_sprite.texture = GLOW
	elif mode == Mode.GLOW:
		_until_drop -= delta
		if _until_drop <= 0.0:
			_drop()
			mode = Mode.FLY
			_until_drop = drop_every
	position.y = _home.y + sin(_t * 2.2) * 8.0
	_sprite.flip_h = _dir < 0.0
	_touch()
	queue_redraw()

func _drop() -> void:
	var blob := Sprite2D.new()
	blob.texture = BLOB
	blob.top_level = true
	blob.z_index = 2
	blob.offset = Vector2(0, -BLOB.get_height() * 0.5 + 30.0)   # the star at its origin, its trail above
	blob.global_position = global_position + Vector2(0, BLOB_FROM)
	add_child(blob)
	_blobs.append(blob)
	AudioManager.play_sfx_at("sfx_jump", global_position, 1.6)

func _move_blobs(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	var ground := _ground_y
	for blob in _blobs.duplicate():
		blob.global_position.y += BLOB_SPEED * delta
		blob.rotation += delta * 3.0
		if cat and not cat.frozen and cat.can_be_hurt():
			var mid := cat.global_position + Vector2(0, -45)
			if mid.distance_to(blob.global_position) < BLOB_RADIUS + 40.0:
				Events.player_hurt.emit()
		if blob.global_position.y >= ground - 20.0:   # it pops on the ground
			Fx.spawn(get_parent(), &"stars", blob.global_position, 0.5)
			_blobs.erase(blob)
			blob.queue_free()

func _touch() -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or cat.frozen:
		return
	var feet := cat.global_position
	var touching := absf(feet.x - global_position.x) < HIT_RADIUS + 30.0 \
		and feet.y > global_position.y - HIT_RADIUS - 25.0 and feet.y - 110.0 < global_position.y + HIT_RADIUS * 0.6
	if not touching:
		return
	if not cat.is_on_floor() and feet.y < global_position.y - STOMP_ABOVE:
		cat.stomp_bounce_up()
		_bonk()
	elif cat.can_be_hurt():
		Events.player_hurt.emit()

## Hit by a thrown yarn ball: bonked, like a stomp.
func hit_by_yarn() -> bool:
	if mode == Mode.BONKED:
		return false
	_bonk()
	return true

func yarn_target() -> Vector2:
	return global_position

func _bonk() -> void:
	mode = Mode.BONKED
	remove_from_group("yarn_targets")
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	_sprite.texture = BONK
	var t := create_tween()
	t.tween_property(_sprite, "position:y", 260.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_sprite, "rotation", 1.2, 0.7)
	t.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.5).set_delay(0.3)
	t.tween_callback(func(): set_physics_process(_blobs.size() > 0); _sprite.visible = false)

## Where the next blob will land, while it glows: a soft glowing spot on the ground (the warning).
func _draw() -> void:
	if mode != Mode.GLOW:
		return
	var k := 1.0 - _until_drop / warn_time
	var spot := Vector2(0, _ground_y - global_position.y)
	draw_set_transform(spot, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 50.0 + 20.0 * k, Color(1.0, 0.9, 0.4, 0.4 + 0.45 * k))
	draw_set_transform(Vector2.ZERO)
