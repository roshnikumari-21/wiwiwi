class_name Guardian
extends Node2D
## The world GUARDIAN (owners, 27 Dec 2026), the boss at every level 9: a big slime in an arena (the walls
## close behind her when she comes in, and open again when it's beaten). Its rhythm never changes:
##   STAND (a moment) -> CROUCH (squashes down: the warning) -> JUMP (a high arc to the other side) ->
##   LAND (a slam: a SHOCKWAVE runs along the ground both ways — jump over it) -> DIZZY (swirl eyes, stars:
##   the moment to hit it — land on it, or throw a yarn ball) -> STAND ...
## Touching it any other time (except while it's dizzy) hurts; landing on it when it isn't dizzy just bounces her off. Three hits and
## it's beaten: it pops in a burst of coins and the way on opens. Each hit makes it a little quicker.
## Origin = on the arena floor, in its middle. `look`: "moon" (World 6), "magma" (World 7), "star" (World 8)…
## "king" (World 10, the Pumpkin King, the last one): he jumps TWICE before he gets dizzy — there and back, a
## slam and a wave each time (little pumpkins rolling along the floor), never two waves at once.
## "pearl" (World 9) fights UNDERWATER: the same rhythm, slower like her swimming, dizzy for longer, a lower
## jump, and its wave is a tall wall of bubbles rolling along the sea floor: swim up over it.

enum State { WAIT, STAND, CROUCH, JUMP, LAND, DIZZY, HURT, BEATEN }

@export_enum("moon", "magma", "star", "meadow", "town", "forest", "snow", "desert", "pearl", "king") var look: String = "magma"   ## one per world (1-5: meadow … desert; 6 moon, 7 magma, 8 star)
@export var arena: float = 2200.0       ## px wide (centred on the origin)
@export var hits_needed: int = 3
@export var pace: float = 1.0           ## < 1: quicker from the start (a level 10's final guardian: 0.85)

const ART := "res://assets/art/enemies/guardian/%s_%s.png"
const BOTTOM := {"moon": 280.0, "magma": 262.0, "star": 273.0, "meadow": 278.0, "town": 273.0, "forest": 267.0, "snow": 275.0, "desert": 294.0, "pearl": 273.0, "king": 280.0}   ## the body's bottom row in its pictures (make_guardian.py)
const CENTRE := {"moon": 200.0, "magma": 197.0, "star": 175.0, "meadow": 175.0, "town": 173.0, "forest": 172.0, "snow": 169.0, "desert": 172.0, "pearl": 171.0, "king": 153.0}
const HALF := 120.0       ## px: half its body's width
const HEIGHT := 200.0     ## px: its body's height
const SPOT := 520.0       ## px from the middle: where it lands, left and right in turn
const JUMP_HIGH := 460.0
const WAVE_SPEED := 650.0
const WAVE_REACH := 900.0
const KING_JUMP_HIGH := 640.0   ## (the king flies well over a cat who is jumping his first wave)
const KING_WAVE_REACH := 700.0  ## (and that wave is gone before he comes down on the other side)
const KING_WINDUP := 1.0        ## s he crouches before his second jump, however quick he gets: whoever hopped the wave is down again
const DIZZY_TIME := 2.6   ## s it sits dizzy after each landing (the same every round)

const SEA_DIZZY := 6.0        ## (underwater: time to swim over from the far side and sink onto it)
const SEA_JUMP_HIGH := 300.0
const SEA_SPOT := 380.0
const SEA_WAVE_SPEED := 430.0
const SEA_WAVE_HIGH := 230.0  ## px: the bubble wall's height
const SEA_SLOW := 1.5         ## its crouch and jump take this much longer

var state := State.WAIT
var _sea := false
var _jumps := 0             ## landings since he was last dizzy
var _roll: Texture2D        ## the king's rolling pumpkins
var hits := 0
var _t := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _side := 1.0
var _body := Vector2.ZERO   ## the body's bottom middle, relative to the origin
var _waves: Array[float] = []   ## the shockwave fronts' distance from where it landed
var _wave_at := 0.0
var _sprite: Sprite2D
var _tex := {}
var _walls: Array[StaticBody2D] = []

func _ready() -> void:
	add_to_group("guardians")
	add_to_group("yarn_targets")
	z_index = 2
	_sea = look == "pearl"
	if look == "king":
		_roll = load("res://assets/art/enemies/guardian/king_roll.png")
	for pose in ["stand", "crouch", "air", "land", "dizzy"]:
		_tex[pose] = load(ART % [look, pose])
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	for x in [-arena * 0.5, arena * 0.5]:   # the arena's walls (off until she comes in)
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(60, 3000)
		shape.shape = rect
		shape.disabled = true
		wall.add_child(shape)
		wall.position = Vector2(x, -1400)
		add_child(wall)
		_walls.append(wall)
	_show("stand")

func _show(pose: String) -> void:
	var tex: Texture2D = _tex[pose]
	_sprite.texture = tex
	_sprite.offset = Vector2(-CENTRE[look], -BOTTOM[look])
	_sprite.position = _body
	_sprite.flip_h = _side < 0.0

var _closed := false

func _set_walls(on: bool) -> void:
	_closed = on
	for w in _walls:
		w.get_child(0).set_deferred("disabled", not on)

## s of dizziness left (0 when it isn't dizzy).
func dizzy_left() -> float:
	return maxf(_dizzy_time() - _t, 0.0) if state == State.DIZZY else 0.0

func _dizzy_time() -> float:
	return SEA_DIZZY if _sea else DIZZY_TIME

func _speedup() -> float:
	return maxf(0.55, 1.0 - 0.15 * hits) * pace   # each hit: a little quicker (never too quick to read)

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null:
		return
	var rel := cat.global_position - global_position
	_t += delta
	match state:
		State.WAIT:
			if absf(rel.x) < arena * 0.5 - 120.0 and absf(rel.y) < (900.0 if _sea else 400.0):
				state = State.STAND
				_t = 0.0
				_set_walls(true)
				AudioManager.play_sfx("sfx_stomp", 0.5)
		State.STAND:
			if _t >= 1.2 * _speedup():
				state = State.CROUCH
				_t = 0.0
				_show("crouch")
		State.CROUCH:
			_sprite.position = _body + Vector2(sin(_t * 60.0) * 3.0, 0)
			if _t >= (KING_WINDUP if _jumps == 1 else 0.6 * _speedup() * (SEA_SLOW if _sea else 1.0)):
				state = State.JUMP
				_t = 0.0
				_side = -1.0 if _body.x > 0.0 else 1.0   # to the other side, every time
				_from = _body
				_to = Vector2(_side * (SEA_SPOT if _sea else SPOT), 0)
				_show("air")
				AudioManager.play_sfx_at("sfx_boing", global_position + _body, 0.6)
		State.JUMP:
			var k := minf(_t / (1.1 * _speedup() * (SEA_SLOW if _sea else 1.0)), 1.0)
			_body = _from.lerp(_to, k) + Vector2(0, -(SEA_JUMP_HIGH if _sea else KING_JUMP_HIGH if look == "king" else JUMP_HIGH) * 4.0 * k * (1.0 - k))
			_sprite.position = _body
			if k >= 1.0:
				state = State.LAND
				_t = 0.0
				_body = _to
				_show("land")
				_waves = [0.0]
				_wave_at = _body.x
				AudioManager.play_sfx_at("sfx_stomp", global_position + _body, 0.4)
		State.LAND:
			if _t >= 0.5:
				_t = 0.0
				_jumps += 1
				if look == "king" and _jumps < 2:   # not dizzy yet: he crouches and jumps back again
					state = State.CROUCH
					_show("crouch")
				else:
					_jumps = 0
					state = State.DIZZY
					_show("dizzy")
		State.DIZZY:
			var left := _dizzy_time() - _t
			_sprite.modulate.a = 0.55 if left < 0.6 and int(_t * 14.0) % 2 == 0 else 1.0   # blinking: it's coming round
			if _t >= _dizzy_time():
				_sprite.modulate.a = 1.0
				state = State.STAND
				_t = 0.0
				_show("stand")
		State.HURT:
			_sprite.modulate = Color(1, 0.4, 0.4) if int(_t * 12.0) % 2 == 0 else Color.WHITE
			if _t >= 0.8:
				_sprite.modulate = Color.WHITE
				state = State.STAND
				_t = 0.0
				_show("stand")
	if state != State.WAIT and state != State.BEATEN and absf(rel.x) > arena * 0.5 + 200.0:
		_reset()   # she lost a heart and is back at the flag outside: start the fight over
		return
	_move_waves(delta, cat, rel)
	if state != State.WAIT and state != State.BEATEN:
		_touch(cat, rel)
	queue_redraw()

func _reset() -> void:
	state = State.WAIT
	hits = 0
	_jumps = 0
	_t = 0.0
	_waves.clear()
	_body = Vector2.ZERO
	_side = 1.0
	_sprite.modulate = Color.WHITE
	_set_walls(false)
	_show("stand")

func _move_waves(delta: float, cat: Player, rel: Vector2) -> void:
	if _waves.is_empty():
		return
	_waves[0] += (SEA_WAVE_SPEED if _sea else WAVE_SPEED) * delta
	var front: float = _waves[0]
	if front > (KING_WAVE_REACH if look == "king" else WAVE_REACH):
		_waves.clear()
		return
	# the wave hurts her if she's on the ground where a front is (both ways from where it landed)
	var low: bool = rel.y > -SEA_WAVE_HIGH if _sea else cat.is_on_floor() and absf(rel.y) < 30.0
	if low and cat.can_be_hurt() and not cat.frozen:
		for x in [_wave_at - front, _wave_at + front]:
			if absf(rel.x - x) < 45.0:
				Events.player_hurt.emit()
				break

func _touch(cat: Player, rel: Vector2) -> void:
	var at := rel - _body   # her feet relative to its bottom middle
	if absf(at.x) > HALF + 10.0 or at.y < -HEIGHT - 20.0 or at.y - 100.0 > 0.0:
		return
	if cat.velocity.y > 0.0 and at.y < -HEIGHT * 0.55:   # landing on top
		cat.stomp_bounce_up()
		if state == State.DIZZY:
			_hit()
	elif look == "king" and state == State.LAND and _jumps == 1:
		return   # down from his second jump, about to be dizzy: hopping his wave may carry her into him
	elif cat.can_be_hurt() and not cat.frozen and state != State.HURT and state != State.DIZZY:   # dizzy: harmless
		Events.player_hurt.emit()

func _hit() -> void:
	hits += 1
	Events.enemy_stomped.emit()
	AudioManager.play_sfx("sfx_stomp")
	if hits >= hits_needed:
		_beaten()
		return
	state = State.HURT
	_t = 0.0
	_show("land")

func _beaten() -> void:
	state = State.BEATEN
	_waves.clear()
	_set_walls(false)
	AudioManager.play_sfx("sfx_yarn")
	Fx.spawn(self, &"stars", global_position + _body + Vector2(0, -120), 1.4)
	for i in 6:   # a burst of coins
		GameState.coin_total += 1
		Events.coin_collected.emit()
	var t := create_tween()
	t.tween_property(_sprite, "scale", Vector2(1.3, 0.2), 0.35)
	t.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.5)

## Hit by a thrown yarn ball: counts only while it's dizzy (otherwise the ball just bounces off it).
func hit_by_yarn() -> bool:
	if state == State.DIZZY:
		_hit()
		return true
	return state != State.WAIT and state != State.BEATEN

func yarn_target() -> Vector2:
	return global_position + _body + Vector2(0, -HEIGHT * 0.5)

## The shockwave: dust (moon) or embers (magma) rolling along the ground both ways.
func _draw() -> void:
	var c: Color = {"moon": Color(0.85, 0.88, 1.0, 0.9), "star": Color(1.0, 0.9, 0.5, 0.95), "meadow": Color(0.95, 0.92, 0.75, 0.9),
		"town": Color(0.95, 0.85, 0.7, 0.9), "forest": Color(0.6, 0.8, 0.4, 0.9), "snow": Color(0.95, 0.98, 1.0, 0.95),
		"desert": Color(0.98, 0.85, 0.5, 0.9), "pearl": Color(0.85, 0.98, 1.0, 0.95), "king": Color(0.8, 0.55, 1.0, 0.95)}.get(look, Color(1.0, 0.55, 0.15, 0.95))
	if _closed:   # the arena's walls: shimmering curtains, so she sees why she can't leave
		for x in [-arena * 0.5, arena * 0.5]:
			for k in 3:
				draw_rect(Rect2(x - 30.0 + k * 10.0, -1400.0, 60.0 - k * 20.0, 1400.0), Color(c.r, c.g, c.b, 0.12 + 0.08 * k))
	if _waves.is_empty():
		return
	var front: float = _waves[0]
	if _sea:   # a wall of bubbles
		for x in [_wave_at - front, _wave_at + front]:
			var back := -signf(x - _wave_at)
			for k in 9:
				var y := -14.0 - k * 26.0
				var r := 24.0 - k * 1.2
				var at := Vector2(x + sin(_t * 9.0 + k * 1.7) * 9.0, y)
				draw_circle(at + Vector2(back * 26.0, 8.0), r * 0.7, Color(0.55, 0.85, 1.0, 0.45))
				draw_circle(at, r, Color(0.7, 0.93, 1.0, 0.75))
				draw_arc(at, r, 0.0, TAU, 20, Color(1, 1, 1, 0.95), 3.0)
				draw_circle(at + Vector2(-r, -r) * 0.35, r * 0.22, Color.WHITE)
		return
	if _roll:   # little pumpkins, rolling and hopping along
		for x in [_wave_at - front, _wave_at + front]:
			var way := signf(x - _wave_at)
			for k in 3:
				var size := 1.0 - k * 0.2
				draw_set_transform(Vector2(x - way * k * 40.0, -26.0 * size - absf(sin(_t * 11.0 + k)) * 9.0), way * front / 28.0, Vector2.ONE * size)
				draw_texture(_roll, -_roll.get_size() * 0.5, Color(1, 1, 1, 1.0 - k * 0.2))
		draw_set_transform(Vector2.ZERO)
		return
	for x in [_wave_at - front, _wave_at + front]:
		for k in 4:
			draw_circle(Vector2(x - signf(x - _wave_at) * k * 22.0, -18.0 + k * 4.0), 26.0 - k * 5.0, Color(c.r, c.g, c.b, c.a * (1.0 - k * 0.22)))
