class_name BlackHole
extends Node2D
## World 8 hazard: a BLACK HOLE. A small swirling vortex floating in the air (always on, always visible:
## the swirl, a faint ring showing how far it reaches and sparkles drifting into it are the warning).
## Near it she's PULLED towards it, gently at the edge and harder close up (sideways on the ground and in
## the air, up / down only in the air); touching its middle costs a heart. Walk or run past at full
## speed (her run beats the pull); a jump near it is the risk. Origin = its middle.

@export var reach: float = 380.0      ## px: how far the pull reaches
@export var strength: float = 330.0   ## px/s it pulls her sideways right next to it (her run is 520)
@export var above: float = 280.0      ## px it floats above the ground under it (for the fairness test)

const FRAMES := [preload("res://assets/art/objects/black_hole_0.png"), preload("res://assets/art/objects/black_hole_1.png")]
const CORE := 58.0         ## px: its middle (hurts)
const UP_PULL := 1400.0    ## px/s² it pulls her up / down while she's in the air, right next to it
const SPARKS := 14

var _t := 0.0
var _sprite: Sprite2D
var _sparks: Array[Vector3] = []   ## angle, distance, speed

func _ready() -> void:
	add_to_group("black_holes")
	z_index = 1
	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES[0]
	add_child(_sprite)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x)
	for i in SPARKS:
		_sparks.append(Vector3(rng.randf() * TAU, rng.randf_range(CORE, reach), rng.randf_range(60.0, 140.0)))

func _physics_process(delta: float) -> void:
	_t += delta
	_sprite.texture = FRAMES[int(_t / 0.18) % 2]
	_sprite.rotation = -_t * 1.6
	_sprite.scale = Vector2.ONE * (1.15 + sin(_t * 3.0) * 0.05)
	for i in SPARKS:   # sparkles spiral in
		var s := _sparks[i]
		s.y -= s.z * delta
		s.x += delta * 2.0
		if s.y < CORE * 0.6:
			s.y = reach
		_sparks[i] = s
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat and not cat.frozen:
		var to := global_position - (cat.global_position + Vector2(0, -45))   # to it from her middle
		var d := to.length()
		if d < CORE + 30.0:
			if cat.can_be_hurt():
				Events.player_hurt.emit()
		elif d < reach:
			var k := 1.0 - d / reach            # 0 at the edge, 1 right next to it
			var pull := strength * (0.25 + 0.75 * k * k)
			cat.blow(signf(to.x) * pull * minf(absf(to.x) / 80.0, 1.0))
			if not cat.is_on_floor():
				cat.velocity.y += signf(to.y) * UP_PULL * k * delta
	if OnScreen.near(self):   # (only while it can be seen)
		queue_redraw()

func pull_reach() -> float:
	return reach

func _draw() -> void:
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 64, Color(0.85, 0.65, 1.0, 0.2 + 0.06 * sin(_t * 2.0)), 4.0)
	draw_circle(Vector2.ZERO, reach * 0.55, Color(0.55, 0.35, 0.9, 0.05))
	for s in _sparks:
		var p := Vector2(cos(s.x), sin(s.x)) * s.y
		draw_circle(p, 3.0 + 3.0 * (s.y / reach), Color(1.0, 0.92, 1.0, 0.25 + 0.6 * (1.0 - s.y / reach)))
