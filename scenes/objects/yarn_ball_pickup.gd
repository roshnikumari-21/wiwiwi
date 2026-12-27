extends Area2D
## A YARN BALL to pick up (Worlds 6+, owners 27 Dec 2026): she can carry up to 3 and throw them at
## enemies (the throw button / X). If she already has 3 it's a coin instead.

const ART := preload("res://assets/art/objects/yarn_ball.png")

var _taken := false
var _sprite: Sprite2D
var _t := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 36.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	_sprite.scale = Vector2(1.15, 1.15)
	add_child(_sprite)
	body_entered.connect(_on_body_entered)
	_t = fposmod(global_position.x * 0.01, TAU)

func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = sin(_t * 3.0) * 6.0
	_sprite.rotation = sin(_t * 1.5) * 0.25

func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	if GameState.yarn_balls < GameState.MAX_YARN_BALLS:
		GameState.yarn_balls += 1
		Events.yarn_balls_changed.emit(GameState.yarn_balls)
	else:
		GameState.coin_total += 1
		Events.coin_collected.emit()
	AudioManager.play_coin()
	Fx.spawn(self, &"coin", global_position, 0.5)
	queue_free()
