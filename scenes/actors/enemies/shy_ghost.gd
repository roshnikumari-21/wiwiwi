class_name ShyGhost
extends Node2D
## World 10's shy ghost. It floats after the cat while she looks AWAY from it, and stops and hides its
## face while she looks AT it. Touching it costs a heart (it can't be stomped: it's a ghost). So: look at
## it to stop it, jump over it, and don't stand still with your back to it. A yarn ball makes it giggle
## and vanish for a while (a coin the first time).
## Fair play: always slower than a tired cat; it waits a moment (PEEK) before it dares to move again and
## gathers speed gently; right above or below her it stays put; it never leaves its own ROOM (room_left /
## room_right px from its spot) and floats home when she has gone.
## Origin = on the floor under its spot; it floats `above` px over it.

enum Mode { FLOAT, HIDE, GONE }

@export var room_left: float = 400.0
@export var room_right: float = 800.0
@export var above: float = 84.0        ## its middle, px over the floor
@export var speed: float = 215.0       ## px/s (a tired cat walks 338)

const FLY := [preload("res://assets/art/enemies/ghost/ghost_float_0.png"), preload("res://assets/art/enemies/ghost/ghost_float_1.png")]
const HIDE := preload("res://assets/art/enemies/ghost/ghost_hide.png")
const GIGGLE := preload("res://assets/art/enemies/ghost/ghost_giggle.png")
const PEEK := 0.45          ## s it peeks through its fingers before it moves again
const SPEED_UP := 260.0     ## px/s² (0.8 s to full speed)
const RISE_SPEED := 70.0    ## px/s up and down
const RISE_MAX := 130.0     ## px it follows her up at most
const NOTICE := 250.0       ## px outside its room: she this close is worth following (to its room's end)
const HIT := 42.0           ## its round middle (the tail and the hands don't hurt)
const GONE_TIME := 5.0      ## s away after a yarn ball

var mode := Mode.FLOAT
var _x := 0.0               ## its middle, from its spot
var _y := 0.0
var _v := 0.0
var _t := 0.0
var _since_seen := 9.0
var _paid := false
var _sprite: Sprite2D
var _pop: Tween

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("yarn_targets")
	add_to_group("ghosts")
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture = FLY[0]
	_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(_sprite)
	_y = -above
	_t = fposmod(position.x * 0.003, 4.0)   # neighbours bob out of step
	_place()
	_sprite.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	_t += delta
	var cat := get_tree().get_first_node_in_group("player") as Player
	if mode == Mode.GONE or cat == null:
		return
	var at := global_position + Vector2(_x, _y)
	var dx := cat.global_position.x - at.x
	var near := cat.global_position.x > global_position.x - room_left - NOTICE and cat.global_position.x < global_position.x + room_right + NOTICE \
		and absf(cat.global_position.y - global_position.y) < 600.0
	var seen := near and _seen_by(cat, dx)
	if seen or cat.frozen:
		_since_seen = 0.0
		_v = 0.0
	else:
		_since_seen += delta
	if seen and mode == Mode.FLOAT:
		mode = Mode.HIDE
		_sprite.texture = HIDE
		_shy()
	elif mode == Mode.HIDE and _since_seen >= PEEK:
		mode = Mode.FLOAT
	if mode == Mode.FLOAT and not cat.frozen:
		var goal := dx + _x if near else 0.0
		goal = clampf(goal, -room_left, room_right)
		var high := clampf(cat.global_position.y - global_position.y - 50.0, -above - RISE_MAX, -above) if near else -above
		_v = move_toward(_v, speed, SPEED_UP * delta)
		_x = move_toward(_x, goal, _v * delta)
		_y = move_toward(_y, high, RISE_SPEED * delta)
		_sprite.texture = FLY[int(_t / 0.35) % 2]
	if near and absf(dx) > 20.0:
		_sprite.flip_h = dx > 0.0   # the art faces left
	_place()
	if near and not cat.frozen and _touches(cat) and cat.can_be_hurt():
		Events.player_hurt.emit()

func _place() -> void:
	_sprite.position = Vector2(_x, _y + sin(_t * 2.4) * 6.0)
	_sprite.modulate.a = 0.94 if mode == Mode.HIDE else 0.88

## Is she looking its way? (Nearly above or below her counts as seen: it never starts right under her.)
func _seen_by(cat: Player, dx: float) -> bool:
	return absf(dx) < 60.0 or (dx < 0.0) == (not cat.sprite.flip_h)

func _touches(cat: Player) -> bool:
	var d := cat.global_position - global_position - Vector2(_x, _y)   # her feet, from its middle
	return absf(d.x) < HIT + 28.0 and d.y > -HIT + 8.0 and d.y - 90.0 < HIT - 4.0

func _shy() -> void:
	if _pop:
		_pop.kill()
	_pop = create_tween()
	_sprite.scale = Vector2(1.12, 0.86)
	_pop.tween_property(_sprite, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hit_by_yarn() -> bool:
	if mode == Mode.GONE:
		return false
	mode = Mode.GONE
	if not _paid:
		_paid = true
		Events.enemy_stomped.emit()
	AudioManager.play_sfx_at("sfx_star", global_position + Vector2(_x, _y), 1.4)
	_sprite.texture = GIGGLE
	_shy()
	var t := create_tween()
	t.tween_interval(0.45)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.5)
	t.tween_interval(GONE_TIME)
	t.tween_callback(_come_back)
	return true

## Back at its own spot, once she isn't close to it.
func _come_back() -> void:
	var cat := get_tree().get_first_node_in_group("player") as Node2D
	if cat and absf(cat.global_position.x - global_position.x) < 450.0:
		get_tree().create_timer(0.5, false).timeout.connect(_come_back)
		return
	_x = 0.0
	_y = -above
	_v = 0.0
	_since_seen = 0.0
	_sprite.texture = HIDE
	_place()
	_sprite.modulate.a = 0.0
	_sprite.reset_physics_interpolation()
	var t := create_tween()
	t.tween_property(_sprite, "modulate:a", 0.9, 0.6)
	t.tween_callback(func(): mode = Mode.HIDE)

func yarn_target() -> Vector2:
	return global_position + Vector2(_x, _y)
