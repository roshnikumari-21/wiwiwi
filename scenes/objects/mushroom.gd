extends Area2D
## Bouncy mushroom: landing on the cap launches the cat high. Hold jump while landing for a big
## bounce, otherwise a medium one. Never hurts. Origin = bottom of the stem (sits on the ground).
## In World 10 it is a plump velvet cushion on a stool instead (`look`, owners 30 Dec 2026): same bounce.

const LOOKS := {   # [at rest, squashed]: the same size, standing on the same line
	"mushroom": ["res://assets/art/objects/mushroom.png", "res://assets/art/objects/mushroom_squash.png"],
	"cushion": ["res://assets/art/objects/cushion.png", "res://assets/art/objects/cushion_squash.png"],
}

@export var look := "mushroom"
@export var big_bounce: float = 2.2   ## jump held: x times a full jump
@export var small_bounce: float = 1.6 ## jump not held

@onready var sprite: Sprite2D = $Sprite

var _squash: Tween
var _normal: Texture2D
var _squashed: Texture2D

func _ready() -> void:
	_normal = load(LOOKS[look][0])
	_squashed = load(LOOKS[look][1])
	sprite.texture = _normal

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player and not body.frozen and body.velocity.y > 0.0:
			_bounce(body)

func _bounce(cat: Player) -> void:
	cat.mushroom_bounce(big_bounce if Input.is_action_pressed("jump") else small_bounce)
	Fx.spawn(self, &"dust", global_position + Vector2(0, -150), 0.5)
	AudioManager.play_sfx("sfx_boing")
	if _squash:
		_squash.kill()
	sprite.texture = _squashed
	sprite.scale = Vector2(0.55, 0.45)
	_squash = create_tween()
	_squash.tween_interval(0.1)
	_squash.tween_callback(func(): sprite.texture = _normal)
	_squash.tween_property(sprite, "scale", Vector2(0.5, 0.5), 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
