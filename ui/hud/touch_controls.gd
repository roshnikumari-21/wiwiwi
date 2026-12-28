extends Control
## On-screen ◀ ▶ and paw-jump buttons. They press the same input actions as the keyboard.

@export var show_on_desktop: bool = false  ## tick to test with the mouse on PC
@export_range(0.3, 1.0) var opacity: float = 0.85
@export_range(0.6, 1.4) var size_scale: float = 1.0  ## set from the player's "controls_size" setting

const THROW_SCALE := 0.72   ## the yarn-ball button a bit smaller than jump (owners, 28 Dec 2026)
const BUTTON_SCALE := 0.55  ## art is ~390 px; 0.55 ≈ 215 px at 1080p

func _ready() -> void:
	visible = show_on_desktop or OS.has_feature("mobile")
	modulate.a = opacity
	SaveManager.settings_changed.connect(_on_setting)
	_apply_size()
	_on_yarn_balls(GameState.yarn_balls)   # the yarn-ball button shows only while she carries yarn balls
	Events.yarn_balls_changed.connect(_on_yarn_balls)   # (a method: disconnected when this is freed)

func _on_yarn_balls(count: int) -> void:
	var throw := get_node_or_null("RightPad/Throw")
	if throw:
		throw.visible = count > 0

func _on_setting(key: String, _value) -> void:
	if key == "controls_size":
		_apply_size()

func _apply_size() -> void:
	size_scale = float(SaveManager.get_setting("controls_size"))
	for button in find_children("*", "TouchScreenButton", true, false):
		button.scale = Vector2.ONE * BUTTON_SCALE * size_scale * (THROW_SCALE if button.name == "Throw" else 1.0)
