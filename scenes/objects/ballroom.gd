extends Node2D
## THE GHOSTS' PARTY, the ending of the whole game (10-10, plan.md §14.15): the mansion's ballroom behind the
## last stretch, round the girl / boy. It waits in the dark, the ghosts hiding their faces; when the kitten
## walks in, the lights go on: surprise! The ghosts wave, the ten guardians (friends now, in party hats) hop
## for joy, confetti. Only to look at: nothing here can be touched. Origin = on the floor, in its middle.

const ART := "res://assets/art/objects/party/"
const ROOM_SCALE := 1.3          ## the wall comes out ~870 px high, ~2300 px wide
const DARK := Color(0.34, 0.29, 0.46)
const ENTER := 950.0             ## px before its middle: here the lights go on
const GUESTS := [["meadow", -1000], ["town", -830], ["forest", -660], ["snow", -490], ["desert", -320],
	["moon", 330], ["magma", 500], ["star", 670], ["pearl", 840], ["king", 1010]]
const GHOSTS := [["party", -880, -330], ["wave", -610, -390], ["party", -350, -330], ["party", 270, -410], ["wave", 480, -300]]   ## [picture, x, y of its bottom]: below the hearts and coins on the screen
const GIANT := Vector2(770, -330)
const HIDE := preload("res://assets/art/enemies/ghost/ghost_hide.png")
const BIG_HIDE := preload("res://assets/art/enemies/ghost/big_hide.png")
const BIG_WAVE := preload("res://assets/art/enemies/ghost/big_wave.png")

var lit := false
var _t := 0.0
var _guests: Array[Sprite2D] = []
var _ghosts: Array[Sprite2D] = []

func _ready() -> void:
	z_index = -2
	modulate = DARK
	var wall := _picture(load(ART + "ballroom.webp"), Vector2(0, 6))
	wall.scale = Vector2.ONE * ROOM_SCALE
	for g in GHOSTS:
		_ghosts.append(_picture(HIDE, Vector2(g[1], g[2])))
	_ghosts.append(_picture(BIG_HIDE, GIANT))
	_ghosts[-1].scale = Vector2.ONE * 0.8
	for g in GUESTS:
		_guests.append(_picture(load(ART + "guest_%s.png" % g[0]), Vector2(g[1], 6)))

## A picture standing with its bottom middle on `at`.
func _picture(tex: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.offset = Vector2(0, -tex.get_height() * 0.5)
	s.position = at
	add_child(s)
	return s

func _process(delta: float) -> void:
	_t += delta
	if not lit:
		var cat := get_tree().get_first_node_in_group("player") as Node2D
		if cat and cat.global_position.x > global_position.x - ENTER:
			_lights_on()
	for i in _ghosts.size():
		var home: float = GIANT.y if i == GHOSTS.size() else float(GHOSTS[i][2])
		_ghosts[i].position.y = home + sin(_t * 2.0 + i * 1.3) * 14.0
	if lit:
		for i in _guests.size():   # each hops in its own time, with a little squash as it lands
			var hop := absf(sin(_t * 4.2 + i * 0.9))
			_guests[i].position.y = 6.0 - hop * 26.0
			_guests[i].scale = Vector2(1.06 - hop * 0.06, 0.94 + hop * 0.06)

func _lights_on() -> void:
	lit = true
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE)
	for i in GHOSTS.size():
		_show(_ghosts[i], load(ART + "ghost_%s.png" % GHOSTS[i][0]))
	_show(_ghosts[-1], BIG_WAVE)
	AudioManager.play_sfx("sfx_confetti")
	AudioManager.play_sfx("sfx_ghost_bye")
	for x in [-700.0, -250.0, 250.0]:
		Fx.spawn(self, &"confetti", global_position + Vector2(x, -620), 1.5)

func _show(s: Sprite2D, tex: Texture2D) -> void:
	s.texture = tex
	s.offset = Vector2(0, -tex.get_height() * 0.5)
