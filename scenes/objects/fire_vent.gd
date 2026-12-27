class_name FireVent
extends Node2D
## World 7's new hazard (owners' plan, 26 Dec 2026): a FIRE VENT, a glowing crack in a little rock mound.
##   REST (rest_time, quiet) -> WARNING: it rumbles and puffs smoke (warn_time) -> FIRE: a column of fire
##   shoots up (fire_time; touching it hurts) -> REST.
## Fair-play (§3): the smoke always comes first and the rhythm never changes, so it can be learnt; the fire
## is a little lower than a full jump, so a brave cat can also jump over it. `offset` shifts the cycle,
## so a row of vents can go off one after another. The mound itself is harmless (she walks over it).
## Origin = the middle of the mound's bottom, on the ground surface.

enum State { REST, WARNING, FIRE }

@export var rest_time: float = 2.0
@export var warn_time: float = 1.0
@export var fire_time: float = 1.5
@export var offset: float = 0.0

const CLOSED := preload("res://assets/art/objects/vent_closed.png")
const SMOKE := preload("res://assets/art/objects/vent_smoke.png")
const FIRE := [preload("res://assets/art/objects/vent_fire_0.png"), preload("res://assets/art/objects/vent_fire_1.png")]
const SINK := 6.0          ## px the mound sits into the ground
const FIRE_HALF := 38.0    ## px: half the fire column's width (the part that hurts)
const FIRE_TOP := 185.0    ## px above the ground: the fire column's top (a full jump clears ~300)

var state := State.REST
var _time := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	add_to_group("yarn_targets")
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = false
	_sprite.texture = CLOSED
	_sprite.offset = Vector2(-CLOSED.get_width() * 0.5, -CLOSED.get_height() + SINK)
	add_child(_sprite)
	_time = fposmod(offset, cycle())
	_apply(_state_at(_time), true)

func cycle() -> float:
	return rest_time + warn_time + fire_time

func _state_at(t: float) -> State:
	if t < rest_time:
		return State.REST
	if t < rest_time + warn_time:
		return State.WARNING
	return State.FIRE

func _physics_process(delta: float) -> void:
	_time = fposmod(_time + delta, cycle())
	var now := _state_at(_time)
	if now != state:
		_apply(now)
	match state:
		State.WARNING:   # rumble: a little shake, stronger as the fire comes
			var k := (_time - rest_time) / warn_time
			_sprite.position.x = sin(_time * 60.0) * lerpf(0.5, 2.5, k)
		State.FIRE:
			_sprite.texture = FIRE[int(_time * 10.0) % 2]
			_check_cat()

func _apply(now: State, quiet := false) -> void:
	state = now
	_sprite.position = Vector2.ZERO
	_sprite.texture = {State.REST: CLOSED, State.WARNING: SMOKE, State.FIRE: FIRE[0]}[now]
	if quiet or not is_inside_tree():
		return
	if now == State.WARNING:
		AudioManager.play_sfx_at("sfx_land", global_position, 0.55)     # a low rumble
	elif now == State.FIRE:
		AudioManager.play_sfx_at("sfx_splash", global_position, 0.6)    # a fiery whoosh

## A yarn ball flying into the fire burns up.
func hit_by_yarn() -> bool:
	return state == State.FIRE

func yarn_target() -> Vector2:
	return global_position + Vector2(0, -FIRE_TOP * 0.5)

## Is the cat in the fire column? (her origin is at her feet, she's about 100 px tall)
func burns(cat: Node2D) -> bool:
	var feet := cat.global_position
	return state == State.FIRE and absf(feet.x - global_position.x) < FIRE_HALF + 30.0 \
		and feet.y > global_position.y - FIRE_TOP and feet.y - 100.0 < global_position.y

func _check_cat() -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen and burns(cat) and cat.can_be_hurt():
		Events.player_hurt.emit()
