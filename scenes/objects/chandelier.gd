class_name Chandelier
extends AnimatableBody2D
## World 10's swinging chandelier (owners' plan, 30 Dec 2026): a round wooden deck on a long chain that
## swings slowly over a wide pit on a steady rhythm and carries the cat. Neighbours swing AGAINST each
## other (`phase`): apart, then close — she rides one and hops to the next when they meet.
## Origin = middle of its deck at the lowest point of the swing. One-way: she can jump up through it.

@export var swing: float = 170.0        ## px it swings to either side
@export var period: float = 4.8         ## s there and back
@export var phase: float = 0.0          ## share of the period it starts at (0 = far left, 0.5 = far right)

const DECK := 230.0       ## its walkable width
const CHAIN := 850.0      ## px from the deck up to the hook it swings from
const RING_Y := -46.0     ## the ring the chain holds, above the deck
const DECK_ROW := 50.0    ## where she stands in the picture, px below its top

var _t := 0.0
var _home: Vector2
var _chain: Node2D
var _lamp: Sprite2D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # (like the planks: see moving_platform.gd)
	sync_to_physics = false
	add_to_group("chandeliers")
	_home = position
	_chain = $Chain
	_lamp = $Lamp
	_lamp.offset = Vector2(0, _lamp.texture.get_height() * 0.5 - DECK_ROW)
	_chain.position = Vector2(0, RING_Y)
	_chain.draw.connect(_draw_chain)
	_move()
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	_t += delta
	_move()

## Where the deck is, sideways from its lowest point.
func offset_x() -> float:
	return -cos(TAU * (_t / period + phase)) * swing

func _move() -> void:
	var x := offset_x()
	position = _home + Vector2(x, sqrt(CHAIN * CHAIN - x * x) - CHAIN)   # a true arc: a little higher at the ends
	_chain.rotation = -asin(x / CHAIN)
	_lamp.rotation = _chain.rotation * 0.35   # it leans a little with the swing (the deck she stands on stays flat)

## Golden links up to the hook, and on up out of the picture.
func _draw_chain() -> void:
	var y := -4.0
	var flat := false
	while y > -CHAIN - 500.0:
		var size := Vector2(5, 24) if flat else Vector2(13, 24)
		var box := Rect2(-size.x * 0.5, y - size.y, size.x, size.y)
		if flat:
			_chain.draw_rect(box.grow(2.5), Color(0.27, 0.13, 0.25), true, -1.0, true)
			_chain.draw_rect(box, Color(0.94, 0.68, 0.22))
		else:
			_chain.draw_rect(box, Color(0.27, 0.13, 0.25), false, 9.0, true)
			_chain.draw_rect(box, Color(0.98, 0.74, 0.27), false, 4.5, true)
		y -= 21.0
		flat = not flat
