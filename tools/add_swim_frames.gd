extends SceneTree
## Adds World 9's "swim" (two strokes) and "float" animations to the cat's SpriteFrames (make_swim_cat.py).
## Run: godot --headless --path . --script res://tools/add_swim_frames.gd

func _initialize() -> void:
	var path := "res://assets/art/characters/cat/cat_frames.tres"
	var frames: SpriteFrames = load(path)
	for anim in ["swim", "float"]:
		if frames.has_animation(anim):
			frames.remove_animation(anim)
	frames.add_animation("swim")
	frames.set_animation_speed("swim", 4.0)
	frames.set_animation_loop("swim", true)
	frames.add_frame("swim", load("res://assets/art/characters/cat/cat_S0.png"))
	frames.add_frame("swim", load("res://assets/art/characters/cat/cat_S1.png"))
	frames.add_animation("float")
	frames.set_animation_speed("float", 1.0)
	frames.set_animation_loop("float", true)
	frames.add_frame("float", load("res://assets/art/characters/cat/cat_S2.png"))
	print(ResourceSaver.save(frames, path))
	quit()
