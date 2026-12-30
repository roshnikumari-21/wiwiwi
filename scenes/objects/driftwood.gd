class_name Driftwood
extends Node2D
## World 9 twist (9-7 Shipwreck): SINKING DRIFTWOOD — a little raft bobbing on the water. She can leap out
## onto it (coins hang high above); the moment she lands it wobbles (the warning), then it sinks under her
## and floats back up after a while. Harmless. Origin = the middle of its deck, at the water's surface.

enum State { FLOAT, WOBBLE, SINK, BACK }

const ART := preload("res://assets/art/objects/driftwood.png")
const DECK := 42.0       ## px down its picture: where she stands
const WOBBLE_TIME := 0.7
const SINK_TIME := 1.1

var state := State.FLOAT
var _t := 0.0
var _down := 0.0
var _raft: AnimatableBody2D
var _sprite: Sprite2D
var _shape: CollisionShape2D

func _ready() -> void:
	add_to_group("driftwood")
	_raft = AnimatableBody2D.new()
	_raft.sync_to_physics = false
	_raft.collision_layer = 1
	_raft.collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(230, 24)
	_shape.shape = rect
	_shape.position = Vector2(0, 12)
	_shape.one_way_collision = true
	_raft.add_child(_shape)
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	_sprite.position = Vector2(0, ART.get_height() * 0.5 - DECK)
	_raft.add_child(_sprite)
	add_child(_raft)
	z_index = 2
	_t = fposmod(global_position.x * 0.01, TAU)

func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		State.FLOAT:
			_raft.position.y = sin(_t * 1.6) * 5.0
			var cat := get_tree().get_first_node_in_group("player") as Player
			if cat and cat.is_on_floor() and absf(cat.global_position.y - _raft.global_position.y) < 14.0 \
					and absf(cat.global_position.x - global_position.x) < 140.0:
				state = State.WOBBLE
				_t = 0.0
				AudioManager.play_sfx_at("sfx_land", global_position, 0.8)
		State.WOBBLE:
			_sprite.rotation = sin(_t * 28.0) * 0.05
			if _t >= WOBBLE_TIME:
				state = State.SINK
				_t = 0.0
				_down = _raft.position.y
		State.SINK:
			_raft.position.y = _down + 170.0 * _t * _t / SINK_TIME
			_sprite.rotation = 0.12 * _t
			_raft.modulate.a = clampf((SINK_TIME - _t) / 0.4, 0.0, 1.0)
			if _t >= SINK_TIME:
				_shape.set_deferred("disabled", true)
				if _t >= SINK_TIME + 1.8:
					state = State.BACK
					_t = 0.0
		State.BACK:   # it bobs back up
			_sprite.rotation = 0.0
			_raft.modulate.a = minf(_t / 0.5, 1.0)
			_raft.position.y = lerpf(90.0, 0.0, smoothstep(0.0, 1.0, _t / 0.8))
			if _t >= 0.8:
				_shape.set_deferred("disabled", false)
				state = State.FLOAT
				_t = 0.0
