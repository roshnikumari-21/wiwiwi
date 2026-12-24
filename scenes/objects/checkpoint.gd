extends Area2D
## Paw flag. The first touch raises the red flag and makes this the respawn point.
## World 6 (night): `look = "lantern"`, a paper lantern on a post that lights up when she reaches it,
## and then glows in the dark (it's a light for the darker stretches, group "night_light").

const FLAG_ON := preload("res://assets/art/objects/flag_on.png")
const LANTERN_OFF := preload("res://assets/art/objects/lantern_off.png")
const LANTERN_ON := preload("res://assets/art/objects/lantern_on.png")
const LANTERN_LIGHT := 360.0   ## px: how far a lit lantern lights the dark

@export_enum("flag", "lantern") var look: String = "flag":
	set(value):
		look = value
		if is_node_ready():
			_dress()

var light_radius := 0.0   ## read by the level's darkness (0 = no light)
var _active := false

func _ready() -> void:
	_dress()

func _dress() -> void:
	if look == "lantern":
		$Sprite.texture = LANTERN_ON if _active else LANTERN_OFF
		$Sprite.offset = Vector2(0, -LANTERN_OFF.get_height() * 0.5)
		add_to_group("night_light")
		light_radius = LANTERN_LIGHT if _active else 110.0   # unlit: a faint glow so it can be found

func _on_body_entered(body: Node2D) -> void:
	if _active or not body.is_in_group("player"):
		return
	_active = true
	$Sprite.texture = LANTERN_ON if look == "lantern" else FLAG_ON
	if look == "lantern":
		light_radius = LANTERN_LIGHT
	var base: Vector2 = $Sprite.scale
	var pop := create_tween()
	pop.tween_property($Sprite, "scale", base * 1.2, 0.1)
	pop.tween_property($Sprite, "scale", base, 0.2).set_trans(Tween.TRANS_BACK)
	Fx.spawn(self, &"stars", global_position + Vector2(0, -190), 0.9)
	AudioManager.play_sfx("sfx_checkpoint")
	Events.checkpoint_reached.emit(global_position)
