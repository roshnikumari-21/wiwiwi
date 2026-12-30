class_name Urchin
extends Sprite2D
## World 9 hazard: a SEA URCHIN, a still, spiky ball bobbing a little in one place (the spikes' cousin in
## the sea). It hurts to touch and can't be bonked. In 9-8's rides, columns of them leave a gap to steer
## through. Origin = its middle.

const ART := preload("res://assets/art/objects/urchin.png")
const RADIUS := 36.0   ## its hurting part, a little inside the tips of its spikes

var _t := 0.0

func _ready() -> void:
	add_to_group("urchins")
	texture = ART
	z_index = 6   # in front of the water's tint: a danger must stand out
	scale = Vector2.ONE * 1.08
	modulate = Color(1.18, 0.98, 1.12)
	_t = global_position.y * 0.02

func _physics_process(delta: float) -> void:
	_t += delta
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or absf(cat.global_position.x - global_position.x) > 1200.0:
		return
	offset.y = sin(_t * 2.0) * 4.0   # (only the picture bobs)
	rotation = sin(_t * 1.1) * 0.12
	if cat.frozen or not cat.can_be_hurt():
		return
	var d := cat.global_position + Vector2(0, -55) - global_position
	d = Vector2(maxf(absf(d.x) - 14.0, 0.0), maxf(absf(d.y) - 14.0, 0.0))   # (she's a small rounded box)
	if d.length() < RADIUS + 14.0:
		Events.player_hurt.emit()
