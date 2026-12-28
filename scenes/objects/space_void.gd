extends Node2D
## World 8's pits (owners, 28 Dec 2026: "how come water in space?"): no liquid — a deep, dark VOID of
## space down the pit: indigo fading to near black, tiny stars far below, a faint violet glow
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

## (Drawn once: no per-frame redraw. Redrawing every pit each frame took the phone down to ~12 fps.)

const UP := 110.0   ## px it reaches above its origin (pits put the "water line" 100 px down: fill up to the ground)

const FADE := 300.0   ## px at the top where the void fades in from the background (no hard edge)

func _alpha(y: float) -> float:
	return clampf((y + UP) / FADE, 0.0, 1.0)

func _draw() -> void:
	var full := depth + UP
	var bands := 48
	for i in bands:   # see-through at the top (the sky shows through), deep indigo, then near black
		var y0 := -UP + full * float(i) / bands
		var k := float(i) / bands
		var c := Color(0.16, 0.09, 0.32).lerp(Color(0.03, 0.02, 0.07), k)
		c.a = _alpha(y0 + full / bands * 0.5)
		draw_rect(Rect2(0, y0, width, full / bands + 1.0), c)
	for s in _stars:   # tiny far-away stars
		var a := (0.35 + 0.45 * (0.5 + 0.5 * sin(s.z))) * _alpha(s.y)
		draw_rect(Rect2(s.x - 1.5, s.y - 1.5, 3.0, 3.0), Color(1.0, 0.95, 1.0, a))
