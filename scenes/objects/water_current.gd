class_name WaterCurrent
extends Node2D
## World 9 twist (9-6 Kelp Forest): a CURRENT — a stream of moving water across the sea. In it she's
## carried along: `speed` px/s (+ = right, − = left), added to her own swimming. With it she shoots
## ahead; against it she's slow, so she looks for a way round, above or below it. Harmless, always on,
## and always seen: streaks and bubbles flow the way it pushes. Origin = its top left; `size` px.

@export var size := Vector2(900, 200)
@export var speed: float = 260.0
## 9-8 The Current: a RIDE — the whole sea flows and carries her along at `speed`; left / right only slow
## her down or hurry her on a little (she can't stop or go back), strokes and sinking steer her.
@export var ride: bool = false

const ART := preload("res://assets/art/objects/current.png")
const LOOK := preload("res://scenes/objects/water_current.gdshader")

func _ready() -> void:
	add_to_group("water_currents")
	z_index = 0 if ride else 5   # (a ride flows behind her and the urchins)
	var mat := ShaderMaterial.new()   # (the graphics chip moves the streaks: no work here each frame)
	mat.shader = LOOK
	mat.set_shader_parameter("strip", ART)
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("strip_size", ART.get_size())
	mat.set_shader_parameter("speed", speed * 0.75 if ride else speed)
	mat.set_shader_parameter("tint", Color(0.75, 1.0, 1.0, 0.28) if speed > 0.0 else Color(0.3, 0.3, 0.85, 0.34))
	var band := ColorRect.new()
	band.size = size
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.material = mat
	add_child(band)

func _physics_process(_delta: float) -> void:
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or cat.frozen or not cat.swimming:
		return
	if Rect2(Vector2.ZERO, size).has_point(cat.global_position + Vector2(0, -55) - global_position):
		if ride:
			cat.ride(speed)
		else:
			cat.blow(speed)
