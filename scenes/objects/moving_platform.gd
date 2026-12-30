extends AnimatableBody2D
## Plank that glides back and forth and carries the cat. Origin = middle of its top surface at the
## start point. One-way: she can jump up through it from below.
## Theme: "meadow" = grass-topped log (World 1), "town" = wooden plank with a lantern (World 2),
## "forest" = log raft (World 3), "snow" = ice floe (World 4), "sand" = flying carpet (World 5),
## "volcano" = obsidian raft (World 7: the log raft, darkened).

## Other worlds' planks: the picture, where the walkable part's middle is in it (lanterns, mushrooms
## hang past the ends) and how far below the picture's top the cat walks (make_town.py / make_forest.py).
const LOOKS := {
	"town": [preload("res://assets/art/objects/platform_moving_town.png"), 152.0, 0.0],
	"forest": [preload("res://assets/art/objects/platform_moving_forest.png"), 146.0, 23.0],
	"snow": [preload("res://assets/art/objects/platform_moving_snow.png"), 153.0, 33.0],   # ice floe
	"sand": [preload("res://assets/art/objects/platform_moving_sand.png"), 155.0, 10.0],   # flying carpet
	"volcano": [preload("res://assets/art/objects/platform_moving_forest.png"), 146.0, 23.0, Color(0.42, 0.33, 0.38)],   # obsidian raft: the log raft, dark
	"space": [preload("res://assets/art/objects/platform_moving_space.png"), 155.0, 6.0],   # asteroid raft: the floating moon-rock ledge (make_space.py)
	"ocean": [preload("res://assets/art/objects/platform_moving_ocean.png"), 155.0, 67.0],   # reef raft: the floating coral rock (make_ocean.py)
	"manor": [preload("res://assets/art/objects/platform_moving_manor.png"), 155.0, 1.0],   # floating shelf (make_manor.py)
	"garden": [preload("res://assets/art/objects/platform_moving_forest.png"), 146.0, 23.0, Color(0.92, 0.78, 0.9)],   # the log raft, dusky
}

@export var move_by: Vector2 = Vector2(300, 0)   ## the far end, relative to where it's placed
@export var travel_time: float = 2.2             ## seconds for one trip
@export var end_pause: float = 0.5               ## rest at each end, so it's easy to step on/off
@export_enum("meadow", "town", "forest", "snow", "sand", "volcano", "space", "ocean", "manor", "garden") var theme: String = "meadow"

func _ready() -> void:
	# Drawn smoothly between physics steps, like the cat (physics interpolation). Then it must NOT use
	# sync_to_physics: the two together left the plank's collision a step behind, and the cat fell
	# through riding it (w2_03's play-through, 20 Nov 2026). The tween already moves it in physics.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	sync_to_physics = false
	if theme in LOOKS:
		var look: Array = LOOKS[theme]
		var tex: Texture2D = look[0]
		var sprite: Sprite2D = $Sprite
		sprite.texture = tex
		sprite.scale = Vector2.ONE
		# the walkable part centred on the collision, its top at y = 0
		sprite.offset = Vector2(tex.get_width() * 0.5 - look[1], tex.get_height() * 0.5 - look[2])
		if look.size() > 3:
			sprite.modulate = look[3]
	var start := position
	var t := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "position", start + move_by, travel_time)
	t.tween_interval(end_pause)
	t.tween_property(self, "position", start, travel_time)
	t.tween_interval(end_pause)
