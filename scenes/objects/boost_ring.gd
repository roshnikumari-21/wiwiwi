class_name BoostRing
extends Node2D
## World 8 helper: a BOOST RING. A glowing golden ring in the air, its arrow pointing where it sends her.
## Float into it (walk or jump) and she's LAUNCHED in a straight line to `target` (px from the ring) at
## SPEED — no gravity, no steering on the way — then carries on gently and falls as usual. Chains of rings
## each aim at the next one, so a chain carries her over the biggest pits and up to secret routes.
## Harmless, always on. Origin = the ring's middle.

@export var target: Vector2 = Vector2(600, 0)   ## where it sends her (relative); its arrow points there

const PLAIN := preload("res://assets/art/objects/boost_ring.png")
const GLOW := preload("res://assets/art/objects/boost_ring_glow.png")
const SPEED := 1300.0
const CATCH := 85.0        ## px from its middle (her middle) that counts as in the ring
const COOLDOWN := 0.8

var _sprite: Sprite2D
var _t := 0.0
var _cool := 0.0

func _ready() -> void:
	add_to_group("boost_rings")
	z_index = 2
	_sprite = Sprite2D.new()
	_sprite.texture = PLAIN
	_sprite.rotation = target.angle()   # the art's arrow points right
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	_t += delta
	_cool = maxf(_cool - delta, 0.0)
	_sprite.scale = Vector2.ONE * (1.0 + sin(_t * 4.0) * 0.04)
	if _cool <= 0.0:
		_sprite.texture = PLAIN
		var cat := get_tree().get_first_node_in_group("player") as Player
		if cat and not cat.frozen and (cat.global_position + Vector2(0, -45)).distance_to(global_position) < CATCH:
			_launch(cat)
	if OnScreen.near(self):   # (only while it can be seen)
		queue_redraw()

func _launch(cat: Player) -> void:
	_cool = COOLDOWN
	_sprite.texture = GLOW
	# the ring catches her (her middle snaps to its middle), then she flies exactly along its arrow
	cat.global_position = global_position + Vector2(0, 45)
	cat.boost(target.normalized() * SPEED, target.length() / SPEED)
	AudioManager.play_sfx_at("sfx_boing", global_position, 1.35)
	Fx.spawn(get_parent(), &"stars", global_position, 0.6)

## Where it sends her: a faint dotted line along the arrow (so a chain can be read before taking it).
func _draw() -> void:
	var n := int(target.length() / 70.0)
	for i in range(1, n):
		var k := float(i) / n
		var p := target * k
		var a := 0.5 * (1.0 - k) + 0.2 + 0.12 * sin(_t * 5.0 - i)
		draw_circle(p, 7.0, Color(1.0, 0.88, 0.45, a))
