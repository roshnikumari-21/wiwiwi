extends Area2D
## Worlds 6+ (owners, 27 Dec 2026): a floating HEART that gives back one lost heart. Levels put it only in
## hard spots (the end of a high route, the top of steam stairs, past a gauntlet). If her hearts are full
## it's worth 3 coins instead. Healing doesn't undo the "no heart lost" challenge (GameState.was_hurt).

const ART := preload("res://assets/art/objects/heart_full.png")
const BONUS_COINS := 3

var _taken := false
var _sprite: Sprite2D
var _t := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 40.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = ART
	_sprite.scale = Vector2.ONE * (70.0 / ART.get_width())
	add_child(_sprite)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = sin(_t * 2.6) * 8.0
	var beat := 1.0 + 0.08 * maxf(0.0, sin(_t * 5.0))   # a little heartbeat
	_sprite.scale = Vector2.ONE * (70.0 / ART.get_width()) * beat

func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	if GameState.hearts < GameState.MAX_HEARTS:
		GameState.hearts += 1
		Events.hearts_changed.emit(GameState.hearts)
	else:
		GameState.coin_total += BONUS_COINS
		for i in BONUS_COINS:
			Events.coin_collected.emit()
	AudioManager.play_sfx("sfx_star")
	Fx.spawn(self, &"stars", global_position, 0.8)
	queue_free()
