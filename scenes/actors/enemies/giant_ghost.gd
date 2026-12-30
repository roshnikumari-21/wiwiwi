class_name GiantGhost
extends Node2D
## World 10's GIANT GHOST CHASE (owners' plan, 30 Dec 2026; the bat flock's idea): when she starts the
## hallway a huge, friendly ghost peeks in behind her (the warning, harmless), then floats after her at
## `speed` px/s (she runs 520; when she's TIRED it slows down too, so she can always outrun it). It stays at
## most FAR px behind, so it's always in sight: run, jump, don't dawdle. Its hug costs a heart, and it waits
## again (she's back at the flag). A yarn ball makes it hide its face and stop for a moment. At the end of
## the hallway it stops, waves goodbye and fades. Origin = on the ground where it starts; `width` px long.

enum State { WAIT, WARN, CHASE, SHY, AWAY, DONE }

@export var width: float = 5000.0
@export var speed: float = 400.0

const RUN := preload("res://assets/art/enemies/ghost/big_run.png")
const HIDE := preload("res://assets/art/enemies/ghost/big_hide.png")
const WAVE := preload("res://assets/art/enemies/ghost/big_wave.png")
const SCALE := 1.6
const WARN_TIME := 1.5
const FAR := 470.0           ## px behind her at most (the camera looks ahead: only ~770 px behind her show)
const TIRED_SPEED := 270.0   ## while she's tired (she runs 338)
const SHY_TIME := 1.6
const CALL_EVERY := 7.0      ## s between its "wooo"s while it chases
const REACH := 40.0          ## its arm may brush her this much before it counts

var state := State.WAIT
var active := false          ## (like AutoScroll and BatFlock: the play-through's runner reads these)
var edge := 0.0              ## its front, in level x
var _t := 0.0
var _y := 0.0
var _call_in := 0.0
var _ghost: Sprite2D

func _ready() -> void:
	add_to_group("yarn_targets")
	_ghost = Sprite2D.new()
	_ghost.texture = RUN
	_ghost.flip_h = true
	_ghost.scale = Vector2.ONE * SCALE
	_ghost.top_level = true
	_ghost.z_index = 4
	_ghost.visible = false
	add_child(_ghost)

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or state == State.DONE:
		return
	_t += delta
	var cx := cat.global_position.x
	var end := global_position.x + width
	match state:
		State.WAIT:
			if cx > global_position.x + 60.0 and cx < end and absf(cat.global_position.y - global_position.y) < 700.0 and not cat.frozen:
				_go(State.WARN)
				_y = cat.global_position.y
				_ghost.texture = RUN
				AudioManager.play_sfx("sfx_ghost_call")
				_call_in = CALL_EVERY
		State.WARN:   # it slides in at the left of the screen, see-through
			edge = cx - lerpf(FAR + 330.0, FAR, minf(_t / WARN_TIME, 1.0))
			if _t >= WARN_TIME:
				_go(State.CHASE)
		State.CHASE, State.SHY:
			if state == State.CHASE:
				edge += (minf(TIRED_SPEED, speed) if cat.is_tired() else speed) * delta
				if cx < edge - REACH and absf(cat.global_position.y - _y) < 400.0 and cat.can_be_hurt():
					AudioManager.play_sfx("sfx_ghost_hug")
					Events.player_hurt.emit()
				_call_in -= delta
				if _call_in <= 0.0:
					_call_in = CALL_EVERY
					AudioManager.play_sfx("sfx_ghost_call", 1.08)
			elif _t >= SHY_TIME:
				_ghost.texture = RUN
				_go(State.CHASE)
			edge = maxf(edge, cx - FAR)
			_y = lerpf(_y, cat.global_position.y, minf(delta * 2.0, 1.0))
			if cat.frozen or cx < global_position.x - 200.0:
				_go(State.AWAY)
			elif cx > end:
				_ghost.texture = WAVE
				AudioManager.play_sfx("sfx_ghost_bye")
				_go(State.AWAY)
		State.AWAY:
			if cx > end:
				edge = maxf(edge, cx - FAR)   # its goodbye stays in sight
			if _t > 1.8:
				_go(State.DONE if cx > end else State.WAIT)   # she made it: gone; else it waits again
	active = state == State.CHASE or state == State.SHY
	_place()

func _go(next: State) -> void:
	state = next
	_t = 0.0

func _place() -> void:
	_ghost.visible = state not in [State.WAIT, State.DONE]
	if not _ghost.visible:
		return
	var size := _ghost.texture.get_size() * SCALE
	_ghost.global_position = Vector2(edge - size.x * 0.5, _y - 230.0 + sin(Time.get_ticks_msec() * 0.003) * 22.0)
	_ghost.rotation = 0.05 * sin(Time.get_ticks_msec() * 0.0045)
	match state:
		State.WARN: _ghost.modulate.a = 0.6 * minf(_t / 0.6, 1.0)
		State.AWAY: _ghost.modulate.a = 0.92 * clampf((1.8 - _t) / 0.9, 0.0, 1.0)
		State.SHY: _ghost.modulate.a = 0.7
		_: _ghost.modulate.a = 0.92

## Yarn: it hides its face and stops for a moment (no coin: it can't be beaten).
func hit_by_yarn() -> bool:
	if state != State.CHASE:
		return false
	_ghost.texture = HIDE
	_go(State.SHY)
	return true

func yarn_target() -> Vector2:
	return Vector2(edge - 60.0, _y - 55.0)
