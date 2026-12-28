class_name ShootingStar
extends Node2D
## World 6 TWIST (6-1 Evening Stars): when she comes along, a shooting star streaks down across the sky
## ahead of her with a sparkling tail, pops, and showers BONUS COINS onto the ground in front of her.
## They twinkle there for a while, then blink and fade, so run and grab them. No danger at all: a fun
## chase. Bonus coins don't count toward the level's "all coins" (each one adds to both sides).
## Origin = on the ground where it's set off; the coins land between +LAND_FROM and +LAND_TO ahead.

enum State { WAIT, STREAK, SHOWER, DONE }

@export var coins: int = 5
@export var stay: float = 7.0          ## s the coins wait on the ground before they fade

const COIN := preload("res://scenes/objects/coin.tscn")
const START := Vector2(1000, -760)     ## where the star appears (top right of the screen ahead)
const POP := Vector2(560, -420)        ## where it pops
const STREAK_TIME := 0.9
const LAND_FROM := 380.0
const LAND_TO := 900.0
const TRAIL := 14

var state := State.WAIT
var _t := 0.0
var _trail: Array[Vector2] = []
var _star := START
var _coins: Array[Node2D] = []

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Node2D
	_t += delta
	match state:
		State.WAIT:
			if cat and cat.global_position.x > global_position.x - 150.0 and absf(cat.global_position.y - global_position.y) < 500.0:
				state = State.STREAK
				_t = 0.0
				AudioManager.play_sfx("sfx_star", 1.2)
		State.STREAK:
			var k := minf(_t / STREAK_TIME, 1.0)
			_star = START.lerp(POP, k * k * (3.0 - 2.0 * k))
			_trail.push_front(_star)
			if _trail.size() > TRAIL:
				_trail.pop_back()
			if k >= 1.0:
				_shower()
		State.SHOWER:
			if not _trail.is_empty():
				_trail.pop_back()
			if _t >= stay:
				_fade()
	queue_redraw()

func _shower() -> void:
	state = State.SHOWER
	_t = 0.0
	Fx.spawn(get_parent(), &"stars", global_position + POP, 1.2)
	AudioManager.play_coin()
	for i in coins:
		var coin: Node2D = COIN.instantiate()
		coin.set_meta("bonus", true)
		coin.position = position + POP
		get_parent().add_child(coin)
		_coins.append(coin)
		var land := position + Vector2(lerpf(LAND_FROM, LAND_TO, float(i) / maxf(coins - 1, 1)), -60.0)
		var t := coin.create_tween()   # an arc down onto the ground
		t.tween_property(coin, "position:x", land.x, 0.7 + i * 0.08)
		t.parallel().tween_property(coin, "position:y", land.y, 0.7 + i * 0.08).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

func _fade() -> void:
	state = State.DONE
	for coin in _coins:
		if is_instance_valid(coin):
			var t := coin.create_tween()
			for k in 4:   # blink, then gone
				t.tween_property(coin, "modulate:a", 0.25, 0.18)
				t.tween_property(coin, "modulate:a", 1.0, 0.18)
			t.tween_property(coin, "modulate:a", 0.0, 0.3)
			t.tween_callback(coin.queue_free)

## How many of its coins are still there to grab.
func coins_left() -> int:
	return _coins.filter(func(c): return is_instance_valid(c)).size()

func _draw() -> void:
	if state != State.STREAK and _trail.is_empty():
		return
	for i in range(_trail.size() - 1):   # the sparkling tail
		var a := 1.0 - float(i) / TRAIL
		draw_line(_trail[i], _trail[i + 1], Color(1.0, 0.95, 0.7, 0.85 * a), 22.0 * a + 3.0)
	if state == State.STREAK:
		var pts := PackedVector2Array()
		for i in 10:   # a five-point star
			var r := 44.0 if i % 2 == 0 else 19.0
			var ang := -PI / 2.0 + i * PI / 5.0 + _t * 6.0
			pts.append(_star + Vector2(cos(ang), sin(ang)) * r)
		draw_circle(_star, 52.0, Color(1.0, 0.95, 0.6, 0.3))
		draw_colored_polygon(pts, Color(1.0, 0.92, 0.45))
