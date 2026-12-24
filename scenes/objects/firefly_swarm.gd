extends Node2D
## World 6: a little swarm of fireflies drifting in lazy loops around this point, each blinking softly.
## In a darker stretch they light the way (group "night_light"). Harmless, just pretty and helpful.

const ON := preload("res://assets/art/objects/firefly_on.png")
const OFF := preload("res://assets/art/objects/firefly_off.png")

@export var count: int = 5
@export var spread: float = 130.0          ## px they wander around the middle
@export var light_radius: float = 280.0    ## px of light in the dark

var _flies: Array[Sprite2D] = []
var _seed: Array[Vector3] = []   ## per fly: phase, speed, blink rate

func _ready() -> void:
	add_to_group("night_light")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 7.0 + global_position.y)   # the same swarm looks the same each time
	for i in count:
		var fly := Sprite2D.new()
		fly.texture = ON
		fly.scale = Vector2(0.42, 0.42)
		add_child(fly)
		_flies.append(fly)
		_seed.append(Vector3(rng.randf() * TAU, rng.randf_range(0.5, 1.1), rng.randf_range(1.5, 3.0)))

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in _flies.size():
		var s := _seed[i]
		var a := t * s.y + s.x
		_flies[i].position = Vector2(cos(a) * spread, sin(a * 1.7) * spread * 0.45)
		_flies[i].flip_h = sin(a) > 0.0
		_flies[i].texture = ON if sin(t * s.z + s.x) > -0.3 else OFF
