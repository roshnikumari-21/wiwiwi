class_name Jellyfish
extends Node2D
## World 9 hazard: a JELLYFISH. It drifts slowly up and down in the water on a steady rhythm, softly
## glowing (always visible: the warning). Its stingy tentacles hurt; swim past through the gap it leaves
## (above it when it's low, below it when it's high). It can't be bonked by jumping on it, but a thrown YARN
## BALL pops it (a coin; owners, 30 Dec 2026). Origin = the middle of its drift.

@export var rise: float = 200.0      ## px it drifts up and down (its whole swing)
@export var period: float = 3.4      ## s for one swing up and back
@export var offset: float = 0.0      ## s: neighbours out of step

const FRAMES := [preload("res://assets/art/objects/jelly_0.png"), preload("res://assets/art/objects/jelly_1.png")]
const HALF := Vector2(46, 62)   ## its stinging part, half-size (the bell and the tentacles)
const BODY_UP := 10.0           ## its stinging part's middle, a little above the picture's middle

var _sprite: Sprite2D
var _t := 0.0

func _ready() -> void:
	add_to_group("jellyfish")
	add_to_group("yarn_targets")
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES[0]
	add_child(_sprite)
	_t = offset

func _physics_process(delta: float) -> void:
	if _gone:
		return
	_t += delta
	_sprite.position.y = drift()
	_sprite.texture = FRAMES[int(_t / 0.45) % 2]
	_sprite.modulate = Color(1.15 + 0.15 * sin(_t * 2.5), 1.05, 1.2)   # a soft glow, pulsing
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and cat.can_be_hurt():
		var d := (cat.global_position + Vector2(0, -55)) - (global_position + Vector2(0, drift() - BODY_UP))
		if absf(d.x) < HALF.x + 34.0 and absf(d.y) < HALF.y + 34.0:
			Events.player_hurt.emit()

var _gone := false

func yarn_target() -> Vector2:
	return global_position + Vector2(0, drift() - BODY_UP)

## Hit by a thrown yarn ball: it curls up and sinks away.
func hit_by_yarn() -> bool:
	if _gone:
		return false
	_gone = true
	remove_from_group("yarn_targets")
	remove_from_group("jellyfish")
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	Fx.spawn(get_parent(), &"stars", yarn_target(), 0.8)
	var t := create_tween()
	t.tween_property(_sprite, "scale", Vector2(0.75, 0.6), 0.2)
	t.tween_property(_sprite, "position:y", _sprite.position.y + 170.0, 0.8).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_sprite, "rotation", 1.0, 0.8)
	t.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.6).set_delay(0.2)
	t.tween_callback(queue_free)
	return true

## Where it is now on its swing (px from its middle; + = down).
func drift() -> float:
	return sin(_t * TAU / period) * rise * 0.5
