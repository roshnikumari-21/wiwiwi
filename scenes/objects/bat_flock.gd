class_name BatFlock
extends Node2D
## World 6 TWIST (6-2 Bat Bridge): THE BAT FLOCK CHASE. When she starts the stretch, the bats wake:
## first a screech and a flutter of shadows at the left of the screen (the warning), then a swarm sweeps
## in from behind, sky to ground, at `speed` px/s (she runs 520): keep running and don't dawdle; if the
## swarm reaches her she's hurt. At the end of the stretch it flies up and away. After a heart is lost
## she's back at the flag and it waits again. Origin = on the ground where it starts; `width` px long.

enum State { WAIT, WARN, CHASE, AWAY }

@export var width: float = 4000.0
@export var speed: float = 380.0

const FLY := [preload("res://assets/art/enemies/bat/bat_fly_0.png"), preload("res://assets/art/enemies/bat/bat_fly_1.png")]
const WARN_TIME := 1.4
const BEHIND := 760.0     ## px behind her where the swarm appears
const BATS := 12
const SCALE := 0.62

var state := State.WAIT
var active := false       ## (like AutoScroll: the play-through's runner reads these)
var edge := 0.0           ## the swarm's front, in level x
var _t := 0.0
var _cloud_y := 0.0
var _bats: Array[Sprite2D] = []
var _spots: Array[Vector2] = []   ## each bat's place in the swarm (behind the front, height)

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6002
	for i in BATS:
		var s := Sprite2D.new()
		s.texture = FLY[0]
		s.scale = Vector2.ONE * SCALE * rng.randf_range(0.85, 1.1)
		s.visible = false
		s.top_level = true
		s.z_index = 4
		add_child(s)
		_bats.append(s)
		_spots.append(Vector2(-rng.randf_range(20.0, 340.0), -40.0 - float(i % 6) * 70.0 - rng.randf_range(0.0, 40.0)))

func _physics_process(delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null:
		return
	_t += delta
	var cx := cat.global_position.x
	match state:
		State.WAIT:
			if cx > global_position.x + 100.0 and cx < global_position.x + width and absf(cat.global_position.y - global_position.y) < 600.0:
				state = State.WARN
				_t = 0.0
				_cloud_y = cat.global_position.y
				for k in 3:   # a screech: squeaks
					get_tree().create_timer(k * 0.18).timeout.connect(AudioManager.play_sfx.bind("sfx_jump", 1.9 + k * 0.15))
		State.WARN:
			edge = cx - BEHIND - 200.0
			if _t >= WARN_TIME:
				state = State.CHASE
				active = true
				_t = 0.0
				edge = cx - BEHIND
		State.CHASE:
			edge += speed * delta
			_cloud_y = lerpf(_cloud_y, cat.global_position.y, minf(delta * 2.0, 1.0))
			if cx < edge - 10.0 and cat.can_be_hurt() and not cat.frozen:
				Events.player_hurt.emit()
			if cx < global_position.x - 300.0 or cx > global_position.x + width + 200.0 or cat.frozen:
				_away(cx > global_position.x + width)
		State.AWAY:
			_cloud_y -= 600.0 * delta
			edge += speed * delta
			if _t > 1.6:
				_reset()
	_place_bats()
	queue_redraw()

func _away(done: bool) -> void:
	state = State.AWAY
	active = false
	_t = 0.0
	if done:
		set_physics_process(true)

func _reset() -> void:
	var cat := get_tree().get_first_node_in_group("player") as Node2D
	if cat and cat.global_position.x > global_position.x + width:
		state = State.AWAY   # she made it: they stay gone
		set_physics_process(false)
		for b in _bats:
			b.visible = false
		return
	state = State.WAIT   # she's back at the flag: they wait again
	active = false
	for b in _bats:
		b.visible = false

func _place_bats() -> void:
	var on := state == State.CHASE or state == State.AWAY
	for i in BATS:
		var b := _bats[i]
		b.visible = on
		if on:
			var wob := Vector2(sin(_t * 3.0 + i) * 18.0, cos(_t * 4.0 + i * 1.7) * 14.0)
			b.global_position = Vector2(edge, _cloud_y) + _spots[i] + wob
			b.texture = FLY[int(_t / 0.1 + i) % 2]
			b.flip_h = true

## The warning: flapping shadows at the left of the screen, growing.
func _draw() -> void:
	if state != State.WARN:
		return
	var k := _t / WARN_TIME
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var left := cam.get_screen_center_position().x - get_viewport_rect().size.x * 0.5 / cam.zoom.x - global_position.x
	for i in 6:
		var y := _cloud_y - global_position.y - 60.0 - i * 75.0
		var flap := absf(sin(_t * 14.0 + i)) * 40.0 + 16.0
		var x := left + 50.0 + k * 140.0 + float(i % 2) * 60.0
		var c := Color(0.2, 0.1, 0.3, 0.45 + 0.5 * k)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 58, y - flap), Vector2(x - 12, y - 6), Vector2(x, y - 16), Vector2(x + 12, y - 6), Vector2(x + 58, y - flap), Vector2(x, y + 22)]), c)
