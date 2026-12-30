extends SceneTree
## World 9 (Coral Reef) pieces, in the ocean look-test level (dev/ocean_demo.tscn, built by
## tools/levels/build_world9.py demo).
## Swimming: walking into the water she swims (slow sinking, a stroke lifts her); her air drains in the
## water and refills on land; out of air costs a heart; an air bubble fills the helmet; near the far
## shore's surface a jump takes her out onto it.
## Jellyfish: beside it safe, touching it stings.
## Pufferfish: near → a shiver, then it puffs up (hurts); small, bonked from above.
## Bubble streams: up fast, air too.
## High reefs: a bubble stream out of the water reaches the Golden Yarn (World 9's levels).
## Run: godot --headless --path . --script res://dev/m16_ocean_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://ocean_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	change_scene_to_file("res://dev/ocean_demo.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	var cat = level.player
	var zones := []
	var bubble
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("swim_zone.tscn"):
			zones.append(o)
		elif o.scene_file_path.ends_with("air_bubble.tscn") and bubble == null:
			bubble = o
		elif o.scene_file_path.ends_with("slime.tscn"):
			o.process_mode = Node.PROCESS_MODE_DISABLED
			o.position.y += 5000.0
	var hurts := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	root.get_node("GameState").hearts = 9   # (this test is hurt on purpose several times)
	var z = zones[0]
	var shore_y: float = z.surface_y() - 60.0
	# walk in from the shore
	await _place(cat, Vector2(z.global_position.x - 200, shore_y - 5))
	Input.action_press("move_right")
	await create_timer(0.8).timeout
	Input.action_release("move_right")
	await create_timer(0.6).timeout
	_check("walking in: she swims", cat.swimming, cat.swimming)
	_check("in the water she sinks slowly", cat.velocity.y <= 150.0 and cat.velocity.y > 0.0, cat.velocity.y)
	var y0: float = cat.global_position.y
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	await create_timer(0.3).timeout
	_check("a stroke lifts her", cat.global_position.y < y0 - 40.0, cat.global_position.y - y0)
	var a0: float = cat.air
	await create_timer(1.5).timeout
	_check("her air drains in the water", cat.air < a0 - 0.08, [a0, cat.air])
	# out of air
	cat.air = 0.02
	var h0: int = hurts[0]
	await create_timer(0.6).timeout
	_check("out of air: a heart, and a fresh breath", hurts[0] > h0 and cat.air > 0.3, [hurts[0], cat.air])
	# an air bubble
	await create_timer(1.5).timeout
	cat.air = 0.3
	cat.global_position = bubble.global_position + Vector2(0, 60)
	cat.velocity = Vector2.ZERO
	await _frames(6)
	_check("an air bubble: a full helmet", cat.air > 0.95, cat.air)
	# out at the far shore: swim to its right end near the surface and jump
	var far_x: float = z.global_position.x + z.width - 120.0
	cat.global_position = Vector2(far_x, z.surface_y() + 110.0)
	cat.velocity = Vector2.ZERO
	await _frames(6)
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	await create_timer(1.2).timeout
	Input.action_release("move_right")
	_check("near the surface a jump takes her out onto the shore", not cat.swimming and cat.is_on_floor() and cat.global_position.x > z.global_position.x + z.width, [cat.swimming, cat.global_position])
	await create_timer(1.5).timeout
	_check("on land her air fills up again", cat.air > 0.95, cat.air)
	# jellyfish: touching it stings; beside it (out of its reach) she's safe
	var jelly
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("jellyfish.tscn"):
			jelly = o
	await create_timer(1.5).timeout
	var h1: int = hurts[0]
	cat.global_position = jelly.global_position + Vector2(260, 55)
	cat.velocity = Vector2.ZERO
	await create_timer(1.0).timeout
	_check("beside a jellyfish: safe", hurts[0] == h1, hurts[0])
	cat.global_position = jelly.global_position + Vector2(0, jelly.drift() + 45)
	await _frames(3)
	_check("touching a jellyfish: it stings", hurts[0] > h1, hurts[0])
	# pufferfish: she comes near → it shivers, then puffs up (touching it then hurts); small, landing on it
	# from above bonks it; a yarn ball bonks it too
	var P = load("res://scenes/actors/enemies/pufferfish.gd")
	var puffs := []
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("pufferfish.tscn"):
			puffs.append(o)
	var pf = puffs[0]
	pf.patrol_range = 0.0
	await create_timer(1.5).timeout
	cat.global_position = pf.global_position + Vector2(-280, 55)
	cat.velocity = Vector2.ZERO
	await _frames(4)
	_check("she comes near: it shivers (the warning)", pf.state == P.State.SHIVER, pf.state)
	await create_timer(0.5).timeout
	_check("then it puffs up", pf.state == P.State.PUFFED, pf.state)
	var h2: int = hurts[0]
	cat.global_position = pf.global_position + Vector2(-60, 55)
	await _frames(3)
	_check("puffed up, touching it hurts", hurts[0] > h2, hurts[0])
	await create_timer(3.5).timeout
	var stomps := [0]
	root.get_node("Events").enemy_stomped.connect(func(): stomps[0] += 1)
	pf.state = P.State.REST
	pf._left = 3.0
	cat.global_position = pf.global_position + Vector2(0, -50)
	cat.velocity = Vector2(0, 120)
	await _frames(40)
	_check("small, landing on it from above bonks it", pf.state == P.State.BONKED and stomps[0] == 1, [pf.state, stomps[0]])
	# a bubble stream: it carries her up fast and fills her air
	var st
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("bubble_stream.tscn") and st == null:
			st = o
	await create_timer(1.5).timeout
	cat.global_position = st.global_position + Vector2(0, -20)
	cat.velocity = Vector2.ZERO
	cat.air = 0.4
	var yb: float = cat.global_position.y
	await create_timer(0.5).timeout
	_check("a bubble stream carries her up fast", yb - cat.global_position.y > 180.0, yb - cat.global_position.y)
	_check("…and fills her air", cat.air > 0.55, cat.air)
	# a bubble stream out of the water: up to a high reef — the Golden Yarn on it can be reached, in each
	# World 9 level so far
	for path in ["res://scenes/levels/w9/level_w9_01.tscn", "res://scenes/levels/w9/level_w9_02.tscn", "res://scenes/levels/w9/level_w9_03.tscn", "res://scenes/levels/w9/level_w9_04.tscn", "res://scenes/levels/w9/level_w9_05.tscn", "res://scenes/levels/w9/level_w9_07.tscn", "res://scenes/levels/w9/level_w9_08.tscn", "res://scenes/levels/w9/level_w9_09.tscn", "res://scenes/levels/w9/level_w9_10.tscn", "res://scenes/levels/w9/level_w9_06.tscn"]:
		change_scene_to_file(path)
		for i in 10:
			await process_frame
		var lv = current_scene
		var c2 = lv.player
		var yarn = lv.get_node("Objects/GoldenYarn")
		var lift
		for o in lv.get_node("Objects").get_children():
			if o.scene_file_path.ends_with("bubble_stream.tscn") and absf(o.global_position.x + 580 - yarn.global_position.x) < 5.0:
				lift = o
		root.get_node("GameState").hearts = 9
		await create_timer(1.2).timeout
		c2.global_position = lift.global_position + Vector2(0, -20)
		c2.velocity = Vector2.ZERO
		await create_timer(2.2).timeout
		Input.action_press("move_right")
		await create_timer(1.5).timeout
		Input.action_release("move_right")
		_check("%s: up the bubble stream onto the high reef, the Golden Yarn taken" % path.get_file(), root.get_node("GameState").has_yarn, [c2.global_position - lift.global_position])
	# currents (9-6, the last level loaded): one flowing on carries her, one against her pushes her back,
	# but even tired she still gets ahead in it
	var cur = {}
	for w in get_nodes_in_group("water_currents"):
		if not cur.has(signf(w.speed)):
			cur[signf(w.speed)] = w
	var c3 = current_scene.player
	for s in [1.0, -1.0]:
		var w = cur[s]
		c3.global_position = w.global_position + Vector2(w.size.x * 0.5, w.size.y * 0.35 + 55.0)
		c3.velocity = Vector2.ZERO
		var cx0: float = c3.global_position.x
		await create_timer(0.5).timeout
		_check("a current (%d px/s) carries her its way" % int(w.speed), (c3.global_position.x - cx0) * s > 30.0, c3.global_position.x - cx0)
	_check("a tired cat still gets ahead against it", 380.0 * c3.tired_speed + cur[-1.0].speed > 80.0, c3.tired_speed)
	# owners, 30 Dec 2026: yarn balls hit jellyfish and pufferfish (also puffed up); tired, she swims with her
	# sleepy face; and her poses on land never wear the helmet
	change_scene_to_file("res://scenes/levels/w9/level_w9_05.tscn")
	await _frames(10)
	var gs6 = root.get_node("GameState")
	gs6.hearts = 9
	var c6 = current_scene.player
	for kind in ["jellyfish.tscn", "pufferfish.tscn"]:
		var foe = null
		for o in current_scene.get_node("Objects").get_children():
			if o.scene_file_path.ends_with(kind) and foe == null:
				foe = o
		if foe == null:
			foe = load("res://scenes/objects/jellyfish.tscn").instantiate()
			foe.position = c6.position + Vector2(4000, 300)
			current_scene.get_node("Objects").add_child(foe)
		c6.global_position = foe.global_position + Vector2(-330, 130)
		c6.velocity = Vector2.ZERO
		c6.sprite.flip_h = false
		await _frames(36)   # (a pufferfish is puffed up by now)
		gs6.yarn_balls = 1
		Input.action_press("throw")
		await _frames(3)
		Input.action_release("throw")
		await _frames(45)
		_check("a yarn ball thrown underwater hits a %s" % kind.get_basename(), not is_instance_valid(foe) or foe.is_queued_for_deletion() or not foe.is_in_group("yarn_targets"), "")
	c6.energy = 0.0
	Input.action_press("move_right")
	await _frames(20)
	_check("tired, she swims with her sleepy face", c6.swimming and c6.sprite.animation == &"tired_swim", c6.sprite.animation)
	Input.action_release("move_right")
	var fr: SpriteFrames = c6.sprite.sprite_frames
	var wet := {}
	for a in ["swim", "float", "tired_swim", "tired_float"]:
		for k in fr.get_frame_count(a):
			wet[fr.get_frame_texture(a, k).resource_path] = true
	var mixed := []
	for a in fr.get_animation_names():
		if not a in ["swim", "float", "tired_swim", "tired_float"]:
			for k in fr.get_frame_count(a):
				if wet.has(fr.get_frame_texture(a, k).resource_path):
					mixed.append(a)
	_check("no pose on land wears the helmet", mixed.is_empty(), mixed)
	# 9-9: the Pearl Slime underwater: its bubble wall hurts low down but not above it; sinking onto it while dizzy counts
	change_scene_to_file("res://scenes/levels/w9/level_w9_09.tscn")
	await _frames(10)
	root.get_node("GameState").hearts = 9
	var pg = get_first_node_in_group("guardians")
	var c5 = current_scene.player
	var GS = load("res://scenes/actors/enemies/guardian.gd").State
	await _place(c5, pg.global_position + Vector2(-700, -500))
	await _frames(5)
	_check("the Pearl Slime wakes and the arena closes, even with her high up in the water", pg.state != GS.WAIT and pg._closed, pg.state)
	pg.state = GS.DIZZY
	pg._t = 0.0
	pg._show("dizzy")
	var h5: int = hurts[0]
	pg._wave_at = pg._body.x
	c5.global_position = pg.global_position + pg._body + Vector2(-500, -400)
	pg._waves.assign([480.0])
	await _frames(8)
	_check("above its bubble wall she's safe", hurts[0] == h5, hurts[0])
	c5.global_position = pg.global_position + pg._body + Vector2(0, -260)
	c5.velocity = Vector2.ZERO
	pg._waves.clear()
	await _frames(60)
	_check("sinking onto it while it's dizzy counts as a hit", pg.hits == 1 and hurts[0] == h5, [pg.hits, hurts[0]])
	pg.state = GS.DIZZY
	pg._t = 0.0
	c5.global_position = pg.global_position + pg._body + Vector2(-500, -100)
	pg._waves.assign([480.0])
	await _frames(8)
	_check("low down its bubble wall hurts", hurts[0] == h5 + 1, hurts[0])
	# 9-8's ride: the sea carries her along with no key pressed, even while she pushes back; urchins hurt
	change_scene_to_file("res://scenes/levels/w9/level_w9_08.tscn")
	await _frames(10)
	root.get_node("GameState").hearts = 9
	var rd
	for w in get_nodes_in_group("water_currents"):
		if w.ride and rd == null:
			rd = w
	var c4 = current_scene.player
	await _place(c4, rd.global_position + Vector2(150, 300))
	await _frames(20)
	var r0: float = c4.global_position.x
	await _frames(30)
	_check("the ride carries her along by itself", absf(c4.global_position.x - r0 - rd.speed * 0.5) < 30.0, c4.global_position.x - r0)
	Input.action_press("move_left")
	await _frames(20)
	r0 = c4.global_position.x
	await _frames(20)
	Input.action_release("move_left")
	_check("pushing back only slows her: she can't go back", c4.global_position.x - r0 > 40.0, c4.global_position.x - r0)
	var h4: int = hurts[0]
	await _place(c4, get_nodes_in_group("urchins")[0].global_position + Vector2(0, 55))
	_check("an urchin hurts", hurts[0] > h4, hurts[0])
	DirAccess.remove_absolute("user://ocean_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _place(cat, at: Vector2) -> void:
	await create_timer(1.2).timeout
	cat.global_position = at
	cat.velocity = Vector2.ZERO
	cat.reset_physics_interpolation()
	await _frames(6)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
