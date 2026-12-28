class_name WindZone
extends Node2D
## A twist from World 6 on (owners, 27 Dec 2026): WIND GUSTS over a stretch of the level, `width` px from
## this point. CALM (calm_time) -> WARNING: a few streaks of leaves / ash blow across and a whoosh
## (warn_time, no push yet) -> GUST: thick streaks, and she's pushed `strength` px/s (+ = right, - = left)
## on the ground and in the air (gust_time) -> calm. Always the same rhythm; the streaks show the way it
## blows before it does. Origin = the start of the stretch, on the ground.

enum State { CALM, WARNING, GUST }

@export var width: float = 2000.0
@export var strength: float = -260.0     ## px/s; minus = a headwind (pushes her back)
@export var calm_time: float = 2.5
@export var warn_time: float = 1.0
@export var gust_time: float = 2.0
@export var offset: float = 0.0
@export_enum("leaves", "ash", "stardust") var look: String = "leaves"   ## stardust: World 8's solar wind

var state := State.CALM
var _time := 0.0
var _streaks: Array[Vector3] = []   ## x (0..1 of the screen), y (0..1), phase

func _ready() -> void:
	add_to_group("wind_zones")
	z_index = 5
	_time = fposmod(offset, cycle())
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x)
	for i in 26:
		_streaks.append(Vector3(rng.randf(), rng.randf(), rng.randf()))

func cycle() -> float:
	return calm_time + warn_time + gust_time

func _physics_process(delta: float) -> void:
	_time = fposmod(_time + delta, cycle())
	var now := State.CALM if _time < calm_time else (State.WARNING if _time < calm_time + warn_time else State.GUST)
	if now != state:
		state = now
		if state == State.WARNING and _cat_inside():
			AudioManager.play_sfx("sfx_jump", 0.45)   # a low whoosh
	if state == State.GUST:
		var cat := get_tree().get_first_node_in_group("player") as Player
		if cat and not cat.frozen and _cat_inside():
			cat.blow(strength)
	queue_redraw()

func _cat_inside() -> bool:
	var cat := get_tree().get_first_node_in_group("player") as Node2D
	return cat != null and cat.global_position.x >= global_position.x and cat.global_position.x <= global_position.x + width

## Streaks blowing across the screen (only while she's in the stretch): a few in the warning, many in a gust.
func _draw() -> void:
	if state == State.CALM or not _cat_inside():
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var view := get_viewport().get_visible_rect().size
	var centre := cam.get_screen_center_position() - global_position
	var count := 8 if state == State.WARNING else _streaks.size()
	var dir := signf(strength)
	var colour := Color(0.85, 1.0, 0.85, 0.85) if look == "leaves" else (Color(0.95, 0.88, 1.0, 0.85) if look == "stardust" else Color(1.0, 0.88, 0.75, 0.85))
	var t := Time.get_ticks_msec() / 1000.0
	for i in count:
		var s := _streaks[i]
		var k := fposmod(s.x + dir * t * (0.6 + s.z * 0.5), 1.0)
		var p := centre + Vector2((k - 0.5) * view.x * 1.1, (s.y - 0.5) * view.y)
		var length := 110.0 + s.z * 110.0
		var bend := Vector2(dir * length, sin(t * 3.0 + s.z * 6.0) * 8.0)
		draw_line(p, p + bend, colour, 6.0)
		draw_line(p + bend * 0.15, p + bend * 0.85, Color(1, 1, 1, 0.55), 2.0)
		if look == "leaves" and i % 2 == 0:   # a leaf tumbling at the front of the streak
			draw_circle(p + bend, 9.0, Color(0.42, 0.78, 0.38, 0.95))
			draw_circle(p + bend + Vector2(dir * 6.0, -4.0), 6.0, Color(0.6, 0.9, 0.5, 0.95))
		elif look == "stardust" and i % 2 == 0:   # a little star tumbling along
			var c := p + bend
			for pt in 5:
				var a1 := pt * TAU / 5.0 - PI / 2.0
				draw_line(c, c + Vector2(cos(a1), sin(a1)) * 9.0, Color(1.0, 0.92, 0.55, 0.95), 3.0)
			draw_circle(c, 3.5, Color(1.0, 1.0, 0.85, 1.0))
		elif look == "ash" and i % 2 == 0:   # an ember
			draw_circle(p + bend, 7.0, Color(1.0, 0.55, 0.2, 0.95))
			draw_circle(p + bend, 3.5, Color(1.0, 0.92, 0.6, 1.0))
