class_name MagicMirror
extends Node2D
## World 10's magic mirrors (owners' plan, 30 Dec 2026): two mirrors with the same `link` are a pair (and
## share a colour). She JUMPS into one and steps out of the other, wherever that is. Only a jump works:
## walking past one does nothing. The other side is always a safe spot (the fairness test checks it).
## Origin = on the floor, under its middle.

@export var link: int = 0

const LOOKS := [preload("res://assets/art/objects/mirror_0.png"), preload("res://assets/art/objects/mirror_1.png"),
	preload("res://assets/art/objects/mirror_2.png"), preload("res://assets/art/objects/mirror_3.png")]
const HALF := 48.0        ## her middle this close to the mirror's
const JUMPED := 40.0      ## px her feet are off the floor at least
const TOP := 250.0
const IN_TIME := 0.22
const REST := 0.8         ## s after a trip before either mirror works again

var _rest := 0.0
var _busy := false
var _glass: Sprite2D

func _ready() -> void:
	add_to_group("magic_mirrors")
	_glass = Sprite2D.new()
	_glass.texture = LOOKS[link % LOOKS.size()]
	_glass.offset = Vector2(0, -_glass.texture.get_height() * 0.5 + 6.0)
	add_child(_glass)
	var glow := create_tween().set_loops().set_trans(Tween.TRANS_SINE)   # it shimmers softly
	glow.tween_property(_glass, "modulate", Color(1.16, 1.14, 1.2), 0.9)
	glow.tween_property(_glass, "modulate", Color.WHITE, 0.9)

func partner() -> Node2D:   # (a script that names its own class crashes Godot on closing: plan.md §14.15)
	for m in get_tree().get_nodes_in_group("magic_mirrors"):
		if m != self and m.link == link:
			return m
	return null

func _physics_process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if _busy or _rest > 0.0:
		return
	var cat := get_tree().get_first_node_in_group("player") as Player
	if cat == null or cat.frozen or cat.is_on_floor():
		return
	var feet := cat.global_position - global_position
	if absf(feet.x) < HALF and feet.y < -JUMPED and feet.y > -TOP:
		_travel(cat)

func _travel(cat: Player) -> void:
	var to := partner()
	if to == null:
		return
	_busy = true
	to._busy = true
	cat.frozen = true
	cat.velocity = Vector2.ZERO
	cat.set_physics_process(false)
	AudioManager.play_sfx("sfx_star", 1.2)
	var veil := _veil()
	var t := create_tween().set_parallel()   # drawn into the glass, while a purple shimmer covers the screen
	t.tween_property(cat, "global_position", global_position + Vector2(0, -75), IN_TIME)
	t.tween_property(cat, "modulate:a", 0.0, IN_TIME)
	t.tween_property(veil, "color:a", 1.0, IN_TIME)
	await t.finished
	cat.global_position = to.global_position + Vector2(0, -2)
	cat.reset_physics_interpolation()
	var camera := get_viewport().get_camera_2d()
	if camera:
		camera.reset_smoothing()
		camera.reset_physics_interpolation()
	cat.set_physics_process(true)
	cat.frozen = false
	Fx.spawn(to, &"stars", to.global_position + Vector2(0, -110), 0.7)
	_done()
	to._done()
	var out := create_tween().set_parallel()
	out.tween_property(cat, "modulate:a", 1.0, 0.2)
	out.tween_property(veil, "color:a", 0.0, 0.3)
	out.chain().tween_callback(veil.get_parent().queue_free)

func _done() -> void:
	_busy = false
	_rest = REST

func _veil() -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 5
	var veil := ColorRect.new()
	veil.color = Color(0.45, 0.3, 0.62, 0.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	add_child(layer)
	return veil
