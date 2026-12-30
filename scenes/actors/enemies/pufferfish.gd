class_name Pufferfish
extends Node2D
## World 9's new enemy (owners' plan, 29 Dec 2026): a PUFFERFISH. It swims back and forth over
## patrol_range px either side of its spot. When she comes near it gets a fright: a quick shiver (the
## warning, 0.35 s), then it PUFFS UP into a big spiky ball for a moment (that hurts), then shrinks back
## and needs a breath before it can puff again. Small, it's harmless: swim onto it from above (her feet
## coming down on it) to bonk it (a coin, like a slime), or hit it with a yarn ball.
## Origin = the middle of its body. Its art faces left.

enum State { SWIM, SHIVER, PUFFED, REST, BONKED }

@export var patrol_range: float = 220.0
@export var patrol_time: float = 2.6

const ART := "res://assets/art/enemies/puffer/"
const SWIM := [preload(ART + "puffer_swim_0.png"), preload(ART + "puffer_swim_1.png")]
const PUFFED := preload(ART + "puffer_puffed.png")
const BONK := preload(ART + "puffer_bonk.png")
const NOTICE := 300.0     ## px: this near, it gets a fright (far enough to stop in time when it shivers)
const SHIVER_TIME := 0.35
const PUFF_TIME := 1.5
const REST_TIME := 1.3
const SMALL := Vector2(46, 32)    ## half-size of the small fish
const BIG := Vector2(66, 62)      ## half-size of the spiky ball

var state := State.SWIM
var _home: Vector2
var _phase := 0.0
var _t := 0.0
var _left := 0.0
var _dir := -1.0
var _sprite: Sprite2D

func _ready() -> void:
	add_to_group("yarn_targets")
	add_to_group("pufferfish")
	z_index = 5
	_home = position
	_phase = fposmod(position.x * 0.0009, 2.0)
	_sprite = Sprite2D.new()
	_sprite.texture = SWIM[0]
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	_t += delta
	if state == State.BONKED:
		return
	var cat := get_tree().get_first_node_in_group("player") as Player
	var mid := (cat.global_position + Vector2(0, -55)) if cat else Vector2.INF
	match state:
		State.SWIM, State.REST:
			var before := position.x
			_phase = fposmod(_phase + delta / patrol_time, 2.0)
			var k := _phase if _phase < 1.0 else 2.0 - _phase
			position.x = _home.x + patrol_range * (k * k * (3.0 - 2.0 * k) * 2.0 - 1.0)
			if absf(position.x - before) > 0.01:
				_dir = signf(position.x - before)
			_sprite.texture = SWIM[int(_t / 0.3) % 2]
			_sprite.flip_h = _dir > 0.0
			_sprite.position = Vector2.ZERO
			if state == State.REST:
				_left -= delta
				if _left <= 0.0:
					state = State.SWIM
			elif cat and mid.distance_to(global_position) < NOTICE:
				state = State.SHIVER
				_left = SHIVER_TIME
		State.SHIVER:
			_sprite.position = Vector2(sin(_t * 70.0) * 4.0, 0)
			_left -= delta
			if _left <= 0.0:
				state = State.PUFFED
				_left = PUFF_TIME
				_sprite.position = Vector2.ZERO
				_sprite.texture = PUFFED
				AudioManager.play_sfx_at("sfx_boing", global_position, 1.6)
		State.PUFFED:
			_sprite.scale = Vector2.ONE * (1.0 + sin(_t * 8.0) * 0.03)
			_left -= delta
			if _left <= 0.0:
				state = State.REST
				_left = REST_TIME
				_sprite.scale = Vector2.ONE
	position.y = _home.y + sin(_t * 1.8) * 10.0
	if cat and not cat.frozen:
		_touch(cat, mid)

func is_puffed() -> bool:
	return state == State.PUFFED

func _touch(cat: Player, mid: Vector2) -> void:
	var half := BIG if state == State.PUFFED else SMALL
	var d := mid - global_position
	if absf(d.x) > half.x + 34.0 or absf(d.y) > half.y + 50.0:
		return
	if state == State.PUFFED:
		if cat.can_be_hurt():
			Events.player_hurt.emit()
	elif cat.global_position.y < global_position.y - SMALL.y + 12.0 and cat.velocity.y >= 0.0:
		cat.velocity.y = -380.0   # a little bounce up off it
		_bonk()

## Hit by a thrown yarn ball: bonked, small or puffed up (owners, 30 Dec 2026: it puffs up when she's near,
## so the yarn must work then too).
func hit_by_yarn() -> bool:
	if state == State.BONKED:
		return false
	_bonk()
	return true

func yarn_target() -> Vector2:
	return global_position

func _bonk() -> void:
	state = State.BONKED
	remove_from_group("yarn_targets")
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	_sprite.texture = BONK
	_sprite.scale = Vector2.ONE
	var t := create_tween()
	t.tween_property(_sprite, "position:y", 160.0, 0.9).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_sprite, "rotation", 1.4, 0.9)
	t.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.6).set_delay(0.3)
	t.tween_callback(queue_free)
