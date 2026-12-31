class_name Crusher
extends Node2D
## A twist from World 6 on (owners, 27 Dec 2026): a CRUSHER, a heavy grumpy stone block hanging on a chain
## `rise` px above the path. When the cat comes near below it, it gets ANGRY (eyes wide, a rumble, its
## shadow growing on the ground: the warning) and SLAMS down; it sits there squinting in a puff of dust,
## then winds slowly back up. Under it while it falls = a lost heart. Dash under while it's up and calm,
## or wait for the slam and run past while it rises. Not solid (she can walk past it on the ground).
## Origin = on the ground, under its middle. `look`: "moon" (World 6), "basalt" (World 7) or "clock" (World 10: a grandfather clock).

enum State { WAIT, ANGRY, FALL, SLAM, RISE }

@export var rise: float = 420.0          ## px from the ground up to the block's bottom when it hangs
@export var reach: float = 190.0         ## px either side: she this close (below it) makes it angry
@export var warn_time: float = 0.7
@export var slam_time: float = 1.2       ## s it sits on the ground after a slam
@export var rise_time: float = 1.6
@export var rest_time: float = 0.8       ## s at the top before it can slam again
@export_enum("moon", "basalt", "clock") var look: String = "basalt"

const ART := "res://assets/art/objects/crusher_%s_%s.png"
const BOTTOM := {"moon": 249.0, "basalt": 242.0, "clock": 314.0}   ## the block's bottom row in its pictures (make_crusher.py)
const HALF := {"moon": 85.0, "basalt": 85.0, "clock": 76.0}   ## the block's half width
const HEIGHT := {"moon": 175.0, "basalt": 175.0, "clock": 290.0}   ## the block's body height (the chain above it doesn't hurt)
const GRAVITY := 9000.0   ## a quick slam (~0.3 s from the top)

var state := State.WAIT
var _y := 0.0            ## the block's bottom, relative to the ground (negative = up)
var _t := 0.0
var _speed := 0.0
var _rest := 0.0
var _sprite: Sprite2D
var _tex := {}

func _ready() -> void:
	add_to_group("crushers")
	for pose in ["wait", "angry", "slam"]:
		_tex[pose] = load(ART % [look, "angry" if look == "clock" and pose == "slam" else pose])   # (the clock has two faces)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	_y = -rise
	_show("wait")

func _show(pose: String) -> void:
	var tex: Texture2D = _tex[pose]
	_sprite.texture = tex
	_sprite.offset = Vector2(-tex.get_width() * 0.5, -float(BOTTOM[look]))
	_sprite.position = Vector2(0, _y)
	queue_redraw()

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	match state:
		State.WAIT:
			_rest -= delta
			if _rest <= 0.0 and cat and not cat.frozen and absf(cat.global_position.x - global_position.x) < reach \
					and cat.global_position.y > global_position.y + _y:
				state = State.ANGRY
				_t = 0.0
				_show("angry")
				AudioManager.play_sfx_at("sfx_land", global_position + Vector2(0, _y), 0.5)
		State.ANGRY:
			_t += delta
			_sprite.position = Vector2(sin(_t * 80.0) * 2.5, _y)
			queue_redraw()
			if _t >= warn_time:
				state = State.FALL
				_speed = 0.0
		State.FALL:
			_speed += GRAVITY * delta
			_y = minf(_y + _speed * delta, 0.0)
			_sprite.position = Vector2(0, _y)
			if cat and _hits(cat) and cat.can_be_hurt():
				Events.player_hurt.emit()
			if _y >= 0.0:
				state = State.SLAM
				_t = 0.0
				_show("slam")
				AudioManager.play_sfx_at("sfx_stomp", global_position, 0.6)
				Fx.spawn(self, &"stars", global_position + Vector2(0, -20), 0.6)
		State.SLAM:
			_t += delta
			if _t >= slam_time:
				state = State.RISE
				_t = 0.0
				_show("wait")
		State.RISE:
			_t += delta
			_y = lerpf(0.0, -rise, smoothstep(0.0, 1.0, _t / rise_time))
			_sprite.position = Vector2(0, _y)
			queue_redraw()
			if _t >= rise_time:
				state = State.WAIT
				_rest = rest_time

## Is the cat under the falling block? (her origin is at her feet, she's about 100 px tall)
func _hits(cat: Node2D) -> bool:
	var feet := cat.global_position - global_position
	return absf(feet.x) < HALF[look] + 20.0 and feet.y > _y - HEIGHT[look] and feet.y - 100.0 < _y

## The chain up to the sky, and the block's shadow on the ground (growing while it's angry / falling).
func _draw() -> void:
	var chain_top: float = _y - float(BOTTOM[look]) + 10.0
	for k in 12:   # links going up off the top of the screen
		var y: float = chain_top - k * 34.0
		draw_rect(Rect2(-9, y - 30, 18, 30), Color(0.8, 0.58, 0.24) if look == "clock" else Color(0.42, 0.4, 0.46), false, 5.0)
	var grow := 0.35
	if state == State.ANGRY:
		grow = 0.35 + 0.5 * (_t / warn_time)
	elif state == State.FALL:
		grow = 0.85 + 0.15 * (1.0 + _y / rise)
	elif state == State.SLAM:
		grow = 0.0
	if grow > 0.0:
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, HALF[look] * grow, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
