class_name ClamGate
extends StaticBody2D
## World 9 twist (9-7 Shipwreck): a CLAM GATE — a giant clam, shut, filling an underwater passage. Its
## pearl (same `link`) opens it for `open_time` s; in the last WARN s it flutters shut and open (the
## warning), then shuts — never on her: it waits while she's in it. Origin = on the sea floor, its middle.

@export var link: int = 0
@export var open_time: float = 6.0
@export var tall: float = 300.0   ## the passage's height: it fills it

const SHUT := preload("res://assets/art/objects/clam_shut.png")
const OPEN := preload("res://assets/art/objects/clam_open.png")
const WARN := 1.4

var is_open := false
var _left := 0.0
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _pearl: Node

func _ready() -> void:
	add_to_group("clam_gates")
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(170, tall)
	_shape.shape = rect
	_shape.position = Vector2(0, -tall * 0.5)
	add_child(_shape)
	_sprite = Sprite2D.new()
	z_index = 1
	add_child(_sprite)
	_show(SHUT)
	_find_pearl.call_deferred()

func _show(tex: Texture2D) -> void:
	_sprite.texture = tex
	_sprite.scale = Vector2.ONE * (tall + 10.0) / SHUT.get_height()
	_sprite.offset = Vector2(0, -tex.get_height() * 0.5 + 6)

func _find_pearl() -> void:
	for p in get_tree().get_nodes_in_group("pearls"):
		if p.link == link:
			_pearl = p
			p.pressed.connect(_open)

func _open() -> void:
	is_open = true
	_left = open_time
	_show(OPEN)
	_shape.set_deferred("disabled", true)
	AudioManager.play_sfx_at("sfx_land", global_position, 0.6)

func _physics_process(delta: float) -> void:
	if not is_open:
		return
	_left -= delta
	if _left < WARN and _left > 0.0:
		_show(SHUT if int(_left * 7.0) % 2 == 0 else OPEN)
	if _left <= 0.0:
		var cat := get_tree().get_first_node_in_group("player") as Node2D
		if cat != null and absf(cat.global_position.x - global_position.x) < 150.0:
			_show(OPEN)
			return
		is_open = false
		_show(SHUT)
		_shape.set_deferred("disabled", false)
		AudioManager.play_sfx_at("sfx_stomp", global_position, 0.8)
		if _pearl:
			_pearl.release()
