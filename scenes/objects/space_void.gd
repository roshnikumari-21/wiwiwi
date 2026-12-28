extends Node2D
## World 8's pits (owners, 28 Dec 2026: "how come water in space?"): no liquid — a deep, dark VOID of
## space down the pit: indigo fading to near black, tiny stars twinkling far below, a faint violet glow
## along its rim. Drawn in code (no picture). The water scene shows this for theme "space"; falling in
## still costs a heart, like water. Origin = top-left of the pit's opening.

var width := 300.0
var depth := 500.0

const STARS := 26
var _stars: Array[Vector3] = []   ## x, y, twinkle phase
var _t := 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 7.0) + 11
	for i in int(STARS * width / 400.0) + 4:
		_stars.append(Vector3(rng.randf_range(10.0, width - 10.0), rng.randf_range(-40.0, depth - 20.0), rng.randf() * TAU))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

const UP := 110.0   ## px it reaches above its origin (pits put the "water line" 100 px down: fill up to the ground)

func _draw() -> void:
	var bands := 14
	var full := depth + UP
	for i in bands:   # indigo at the top, fading to near black further down
		var k := float(i) / bands
		var c := Color(0.16, 0.09, 0.32).lerp(Color(0.03, 0.02, 0.07), k)
		draw_rect(Rect2(0, -UP + full * k, width, full / bands + 1.0), c)
	for s in _stars:   # tiny far-away stars, twinkling
		var a := 0.35 + 0.45 * (0.5 + 0.5 * sin(_t * 1.8 + s.z))
		draw_circle(Vector2(s.x, s.y), 2.2, Color(1.0, 0.95, 1.0, a))
	for i in 6:   # a faint violet glow along the rim
		draw_rect(Rect2(0, -UP + i * 4.0, width, 4.0), Color(0.7, 0.5, 1.0, 0.22 - i * 0.035))
