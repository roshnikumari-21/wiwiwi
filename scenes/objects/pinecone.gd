class_name Pinecone
extends Node2D
## World 3 hazard: a pinecone hangs high above the path. When the cat comes near, it shakes and its
## shadow grows on the ground for `warn_time` (the fair warning), then it drops. Touching it while it
## falls hurts; when it lands it bounces, rolls a little and fades (harmless). If `every` > 0 a new
## one grows back and drops again on that rhythm while the cat is near.
## Origin = the spot on the ground where it lands (place it on the ground); it hangs `height` above.
## World 4 uses the same hazard as a falling ICICLE (look = "icicle", tools/art_pipeline/make_icicle.py):
## it hangs under a snowy ledge, falls straight (no spin) and shatters where it lands (no roll).

const ART := "res://assets/art/objects/"
## World 5 uses it as a COCONUT (look = "coconut"): it hangs on its leafy stem, tumbles as it falls and
## cracks open where it lands (no roll). World 7: a volcanic ROCK (look = "rock", make_rock.py) resting
## on a little rocky ledge high up; it tumbles down and cracks where it lands.
## look: hanging, falling, landed pictures; how far down the falling picture starts; spins while
## falling; rolls after landing
const LOOKS := {
	"cone": [preload(ART + "cone_hanging.png"), preload(ART + "cone_falling.png"), preload(ART + "cone_landed.png"), 30.0, true, true],
	"icicle": [preload(ART + "icicle_hanging.png"), preload(ART + "icicle_falling.png"), preload(ART + "icicle_landed.png"), 10.0, false, false],
	"coconut": [preload(ART + "coconut_hanging.png"), preload(ART + "coconut_falling.png"), preload(ART + "coconut_landed.png"), 20.0, true, false],
	"rock": [preload(ART + "rock_hanging.png"), preload(ART + "rock_falling.png"), preload(ART + "rock_landed.png"), 0.0, true, false],
}
const GRAVITY := 2600.0
const HURT_RADIUS := 34.0     ## around the falling cone's middle
const WAKE_DISTANCE := 700.0  ## starts its rhythm when the cat is this close (on screen)

@export var height: float = 430.0    ## px above the ground where it hangs (above a jump, still on screen)
@export var warn_time: float = 1.0   ## shaking + growing shadow before it drops
@export var every: float = 0.0       ## seconds between drops (0 = drops once)
@export var first_delay: float = 0.0 ## extra wait before the first drop (to put cones out of step)
@export_enum("cone", "icicle", "coconut", "rock") var look: String = "cone"

enum State { WAITING, WARNING, FALLING, DONE }
var state := State.WAITING

var _cone: Sprite2D
var _shadow: Node2D
var _speed := 0.0
var _timer := 0.0

func _ready() -> void:
	_shadow = Node2D.new()
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	_grow_new()

func _grow_new() -> void:
	_cone = Sprite2D.new()
	_cone.texture = LOOKS[look][0]
	_cone.position = Vector2(0, -height)
	add_child(_cone)
	state = State.WAITING
	_timer = first_delay if every == 0.0 or _timer == 0.0 else every
	_shadow.scale = Vector2.ZERO
	_shadow.queue_redraw()

func _physics_process(delta: float) -> void:
	match state:
		State.WAITING:
			if _cat_near():
				_timer -= delta
				if _timer <= 0.0:
					_warn()
		State.FALLING:
			_speed += GRAVITY * delta
			_cone.position.y += _speed * delta
			if LOOKS[look][4]:
				_cone.rotation += 3.0 * delta
			_hurt_check()
			if _cone.position.y >= -LOOKS[look][2].get_height() * 0.5:
				_land()

func _cat_near() -> bool:
	for cat in get_tree().get_nodes_in_group("player"):
		if absf(cat.global_position.x - global_position.x) < WAKE_DISTANCE:
			return true
	return false

## The warning: it shivers on its branch while the shadow below grows from a dot to full size.
func _warn() -> void:
	state = State.WARNING
	var t := create_tween().set_parallel()
	t.tween_property(_shadow, "scale", Vector2.ONE, warn_time).set_ease(Tween.EASE_OUT)
	var shake := create_tween()
	for i in 8:
		shake.tween_property(_cone, "rotation", 0.16 if i % 2 == 0 else -0.16, warn_time / 8.0)
	shake.tween_callback(_drop)

func _drop() -> void:
	state = State.FALLING
	_speed = 0.0
	_cone.texture = LOOKS[look][1]
	_cone.rotation = 0.0
	_cone.position.y += LOOKS[look][3]   # the falling picture has no twig / snow: start where it was
	AudioManager.play_sfx_at("sfx_jump", _cone.global_position, 0.7)

func _hurt_check() -> void:
	var at := _cone.global_position
	for cat in get_tree().get_nodes_in_group("player"):
		var body: Vector2 = cat.global_position + Vector2(0, -60)   # the cat's middle
		if absf(body.x - at.x) < HURT_RADIUS + 45.0 and absf(body.y - at.y) < HURT_RADIUS + 60.0 and cat.can_be_hurt():
			Events.player_hurt.emit()

## Thud, a hop and a short roll, then it fades; the shadow goes with it.
func _land() -> void:
	state = State.DONE
	AudioManager.play_sfx_at("sfx_land", global_position, 0.8)
	Fx.spawn(self, &"dust", global_position, 0.6)
	var cone := _cone
	var landed: Texture2D = LOOKS[look][2]
	cone.texture = landed
	cone.rotation = 0.0
	cone.position.y = -landed.get_height() * 0.5
	var roll := (1.0 if randf() < 0.5 else -1.0) if LOOKS[look][5] else 0.0   # an icicle shatters, a coconut cracks: no roll
	var t := cone.create_tween().set_parallel()
	t.tween_property(cone, "position:x", roll * 70.0, 0.7).set_ease(Tween.EASE_OUT)
	t.tween_property(cone, "rotation", roll * 1.2, 0.7)
	t.tween_property(cone, "modulate:a", 0.0, 0.4).set_delay(0.6)
	t.chain().tween_callback(cone.queue_free)
	var fade := create_tween()
	fade.tween_property(_shadow, "scale", Vector2.ZERO, 0.3)
	if every > 0.0:
		_timer = every
		await get_tree().create_timer(0.5).timeout
		if is_inside_tree():
			_grow_new()

func _draw_shadow() -> void:
	# A soft dark oval on the ground (two layers so its edge is softer).
	_shadow.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	_shadow.draw_circle(Vector2.ZERO, 58.0, Color(0.08, 0.05, 0.02, 0.25))
	_shadow.draw_circle(Vector2.ZERO, 40.0, Color(0.08, 0.05, 0.02, 0.45))
