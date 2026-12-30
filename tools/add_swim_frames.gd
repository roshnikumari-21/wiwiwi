extends SceneTree
## Adds World 9's "swim" (two strokes), "float", "tired_swim" and "tired_float" animations to the cat's SpriteFrames (make_swim_cat.py).
## Run: godot --headless --path . --script res://tools/add_swim_frames.gd

func _initialize() -> void:
	var path := "res://assets/art/characters/cat/cat_frames.tres"
	var frames: SpriteFrames = load(path)
	for anim in ["swim", "float", "tired_swim", "tired_float"]:
		if frames.has_animation(anim):
			frames.remove_animation(anim)
	frames.add_animation("swim")
	frames.set_animation_speed("swim", 4.0)
	frames.set_animation_loop("swim", true)
	frames.add_frame("swim", load("res://assets/art/characters/cat/cat_W0.png"))
	frames.add_frame("swim", load("res://assets/art/characters/cat/cat_W1.png"))
	frames.add_animation("float")
	frames.set_animation_speed("float", 1.0)
	frames.set_animation_loop("float", true)
	frames.add_frame("float", load("res://assets/art/characters/cat/cat_W2.png"))
	frames.add_animation("tired_swim")   # (make_tired_swim.py: the sleepy face, slower strokes)
	frames.set_animation_speed("tired_swim", 2.4)
	frames.set_animation_loop("tired_swim", true)
	frames.add_frame("tired_swim", load("res://assets/art/characters/cat/cat_X0.png"))
	frames.add_frame("tired_swim", load("res://assets/art/characters/cat/cat_X1.png"))
	frames.add_animation("tired_float")
	frames.set_animation_speed("tired_float", 1.0)
	frames.set_animation_loop("tired_float", true)
	frames.add_frame("tired_float", load("res://assets/art/characters/cat/cat_X2.png"))
	print(ResourceSaver.save(frames, path))
	quit()
