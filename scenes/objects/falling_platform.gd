class_name FallingPlatform
extends Node2D
## A twist from World 6 on (owners, 27 Dec 2026): a FALLING PLATFORM — a floating slab (the world's own
## ledge art) that wobbles the moment she lands on it and drops away as one piece 0.5 s later, then grows
## back after a while. Unlike crumbling tiles it never breaks: it falls (and takes her with it), so rows of
## them are run across without stopping. Fair-play: the wobble is the warning, and it always waits.
## In World 10 it is a wobbly STACK OF BOOKS standing in the soup (`books` = how many stacks high).
## Origin = the middle of its top surface.

enum State { IDLE, WOBBLE, FALL, GONE }

@export var width: float = 260.0
@export_enum("night", "volcano", "space", "ocean", "manor", "garden") var theme: String = "night"
@export var wobble_time: float = 0.5
@export var back_time: float = 2.5   ## s before it grows back
@export var books: int = 0           ## World 10: drawn as this many stacks of books on top of each other

const BLOCK := preload("res://scenes/objects/ground_block.tscn")
const GRAVITY := 2600.0
const BOOKS_TOP := 16.0     ## her paws stand this far below the picture's top edge (the cover is seen from above)
const BOOKS_STEP := 158.0   ## the next stack down: its top cover hidden under the one above

var state := State.IDLE
var _block: Node2D
var _t := 0.0
var _speed := 0.0

func _ready() -> void:
	_block = BLOCK.instantiate()
	_block.theme = theme
	_block.one_way = true
	_block.decorate = false
	_block.size = Vector2(width, 40)
	_block.position = Vector2(-width * 0.5, 0)
	add_child(_block)
	add_to_group("falling_platforms")
	if books > 0:
		_draw_books()

func _draw_books() -> void:
	var art := _block.get_node("Art") as Node2D
	for part in art.get_children():
		part.visible = false
	for i in range(books - 1, -1, -1):   # the lowest first, so each one stands on the next
		var s := Sprite2D.new()
		s.texture = load("res://assets/art/objects/book_stack.png")
		s.centered = false
		s.flip_h = i % 2 == 1
		s.position = Vector2((width - s.texture.get_width()) * 0.5, i * BOOKS_STEP - BOOKS_TOP)
		art.add_child(s)

func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			var cat := get_tree().get_first_node_in_group("player") as Player
			if cat and cat.is_on_floor() and absf(cat.global_position.y - global_position.y) < 8.0 \
					and absf(cat.global_position.x - global_position.x) < width * 0.5 + 25.0:
				state = State.WOBBLE
				_t = 0.0
				AudioManager.play_sfx_at("sfx_land", global_position, 0.7)
		State.WOBBLE:
			_t += delta
			var art := _block.get_node_or_null("Art") as Node2D   # only the picture shakes: she stays put on it
			if art:
				art.position = Vector2(sin(_t * 70.0) * 3.0, absf(sin(_t * 35.0)) * 2.0)
			if _t >= wobble_time:
				state = State.FALL
				_t = 0.0
				_speed = 0.0
				if art:
					art.position = Vector2.ZERO
		State.FALL:
			_t += delta
			_speed += GRAVITY * delta
			_block.position.y += _speed * delta
			_block.modulate.a = clampf(1.0 - (_t - 0.5) / 0.4, 0.0, 1.0)
			if _t > 0.9:
				state = State.GONE
				_t = 0.0
				_block.visible = false
				_block.get_node("Shape").set_deferred("disabled", true)
		State.GONE:
			_t += delta
			if _t >= back_time:
				_block.position = Vector2(-width * 0.5, 0)
				_block.visible = true
				_block.get_node("Shape").set_deferred("disabled", false)
				_block.modulate.a = 0.0
				create_tween().tween_property(_block, "modulate:a", 1.0, 0.4)
				state = State.IDLE
