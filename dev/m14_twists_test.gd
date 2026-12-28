extends SceneTree
## The per-level twists (owners, 27 Dec 2026), one section per mechanic as they're built.
## Falling platforms: still until she lands, then wobble (the warning, still solid), drop away with her,
## and grow back after a while. Wind gusts: calm, a warning (streaks, no push), a gust that pushes her, calm.
## Auto-scroll: once in, the edge moves on and nudges her; the screen can't go back; free again at the end.
## The chase: still until she arrives, a rumble, then it rises and catches a cat who dawdles.
## Conveyor ground: it carries her; walking against it is slow going.
## Switch gates: closed stops her; land on the switch (or hit it with yarn) → open; time's up → shut.
## Crushers: hang calm, angry when she's under, slam, hurt only if she's under it while it falls.
## The bat flock: a warning, then a swarm from behind; it reaches a cat who stands still.
## Shooting stars: when she comes, a star streaks, pops and drops bonus coins (count both sides) that fade later.
## Guardians: the arena closes; while dizzy a stomp or a yarn ball is a hit; 3 hits beat it; otherwise it hurts.
## Run: godot --headless --path . --script res://dev/m14_twists_test.gd

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://twists_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	var level = current_scene
	var cat = level.player
	var F = load("res://scenes/objects/falling_platform.gd")
	var fp = load("res://scenes/objects/falling_platform.tscn").instantiate()
	fp.position = Vector2(700, 600)
	level.get_node("Objects").add_child(fp)
	await _frames(30)
	_check("waits while nobody's on it", fp.state == F.State.IDLE, fp.state)
	cat.global_position = Vector2(700, 590)
	cat.velocity = Vector2.ZERO
	await _frames(20)
	_check("she lands: it wobbles", fp.state == F.State.WOBBLE and cat.is_on_floor(), [fp.state, cat.is_on_floor()])
	await create_timer(0.6).timeout
	_check("then it drops", fp.state == F.State.FALL or fp.state == F.State.GONE, fp.state)
	await create_timer(0.5).timeout
	_check("…and she falls with it", cat.global_position.y > 620.0, cat.global_position.y)
	await create_timer(3.0).timeout
	_check("it grows back", fp.state == F.State.IDLE and fp._block.visible, fp.state)
	# --- wind gusts ---------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var W = load("res://scenes/objects/wind_zone.gd")
	var wz = load("res://scenes/objects/wind_zone.tscn").instantiate()
	wz.position = Vector2(0, 900)
	wz.width = 3000.0
	wz.strength = 260.0
	level.get_node("Objects").add_child(wz)
	cat.global_position = Vector2(600, 895)
	cat.velocity = Vector2.ZERO
	await _frames(10)
	var x0: float = cat.global_position.x
	await create_timer(2.0).timeout
	_check("calm: she stays put", absf(cat.global_position.x - x0) < 5.0 and wz.state == W.State.CALM, [cat.global_position.x - x0, wz.state])
	await create_timer(1.0).timeout   # 3.0 s: the warning
	_check("the warning: streaks, but no push yet", wz.state == W.State.WARNING and absf(cat.global_position.x - x0) < 5.0, [wz.state, cat.global_position.x - x0])
	await create_timer(1.5).timeout   # 4.5 s: gusting
	_check("the gust pushes her along", wz.state == W.State.GUST and cat.global_position.x - x0 > 150.0, [wz.state, cat.global_position.x - x0])
	var x1: float = cat.global_position.x
	await create_timer(1.5).timeout   # 6.0 s: calm again
	await create_timer(0.5).timeout
	var x2: float = cat.global_position.x
	await create_timer(0.5).timeout
	_check("calm again: she stops", wz.state == W.State.CALM and absf(cat.global_position.x - x2) < 5.0, [wz.state])
	# --- crushers ------------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var C = load("res://scenes/objects/crusher.gd")
	var cr = load("res://scenes/objects/crusher.tscn").instantiate()
	cr.position = Vector2(900, 900)
	level.get_node("Objects").add_child(cr)
	cat.global_position = Vector2(300, 895)
	await _frames(80)
	_check("far away: it hangs, calm", cr.state == C.State.WAIT, cr.state)
	var hurts := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	cat.global_position = Vector2(900, 895)   # right under it
	await _frames(3)
	_check("under it: it gets angry (the warning)", cr.state == C.State.ANGRY, cr.state)
	cat.global_position = Vector2(1200, 895)   # step out from under it
	await create_timer(1.15).timeout
	_check("it slams down", cr.state == C.State.SLAM, cr.state)
	_check("out from under it: not hurt", hurts[0] == 0, hurts[0])
	for i in 600:   # back up at the top and calm again
		if cr.state == C.State.WAIT and cr._rest <= 0.0:
			break
		await physics_frame
	cat.global_position = Vector2(900, 895)
	await create_timer(1.3).timeout
	_check("back up: under it while it falls = hurt", hurts[0] >= 1, hurts[0])
	# --- switch gates -------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var sw = load("res://scenes/objects/gate_switch.tscn").instantiate()
	sw.position = Vector2(500, 900)
	sw.link = 7
	level.get_node("Objects").add_child(sw)
	var gate = load("res://scenes/objects/gate.tscn").instantiate()
	gate.position = Vector2(1200, 900)
	gate.link = 7
	gate.open_time = 3.0
	level.get_node("Objects").add_child(gate)
	cat.global_position = Vector2(1000, 895)
	await _frames(80)
	Input.action_press("move_right")
	await create_timer(1.0).timeout
	Input.action_release("move_right")
	_check("closed: the gate stops her", cat.global_position.x < 1160.0 and not gate.is_open, cat.global_position.x)
	cat.global_position = Vector2(500, 900 - 96 - 30)
	cat.velocity = Vector2.ZERO
	await _frames(25)
	_check("she lands on the switch: it goes green, the gate opens", sw.is_on and gate.is_open, [sw.is_on, gate.is_open])
	await create_timer(3.5).timeout
	_check("time's up: the gate shuts, the switch pops back", not gate.is_open and not sw.is_on, [gate.is_open, sw.is_on, gate._left, cat.global_position])
	# a yarn ball presses it too
	cat.global_position = Vector2(250, 895)
	cat.velocity = Vector2.ZERO
	root.get_node("GameState").yarn_balls = 1
	await _frames(10)
	Input.action_press("throw")
	await _frames(2)
	Input.action_release("throw")
	await create_timer(0.6).timeout
	_check("a yarn ball hits the switch: the gate opens", gate.is_open, gate.is_open)
	# --- conveyor ground ------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var belt = load("res://scenes/objects/conveyor.tscn").instantiate()
	belt.position = Vector2(200, 900)
	belt.width = 1000.0
	belt.speed = 230.0
	level.get_node("Objects").add_child(belt)
	cat.global_position = Vector2(400, 895)
	cat.velocity = Vector2.ZERO
	await _frames(80)
	var bx: float = cat.global_position.x
	await create_timer(1.0).timeout
	_check("standing on the belt carries her along", cat.global_position.x - bx > 150.0, cat.global_position.x - bx)
	belt.speed = -230.0
	cat.global_position = Vector2(1000, 895)
	await _frames(5)
	bx = cat.global_position.x
	Input.action_press("move_right")
	await create_timer(1.0).timeout
	Input.action_release("move_right")
	var against: float = cat.global_position.x - bx
	_check("walking against it: slow going, but going", against > 60.0 and against < cat.run_speed * 0.75, against)
	# --- the chase -------------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn"):
			o.free()
	var R = load("res://scenes/objects/rising_liquid.gd")
	var liq = load("res://scenes/objects/rising_liquid.tscn").instantiate()
	liq.position = Vector2(400, 900)
	liq.width = 1200.0
	liq.base = 1000.0
	liq.top = 500.0
	level.get_node("Objects").add_child(liq)
	cat.global_position = Vector2(250, 895)
	await _frames(80)
	_check("before it: still", liq.state == R.State.WAIT, liq.state)
	var falls := [0]
	root.get_node("Events").player_fell_in_water.connect(func(): falls[0] += 1)
	cat.global_position = Vector2(700, 895)
	await _frames(5)
	_check("she reaches it: the rumble (the warning)", liq.state == R.State.RUMBLE, liq.state)
	await create_timer(1.4).timeout
	_check("during the rumble it hasn't risen yet", is_equal_approx(liq.level, 1000.0) and falls[0] == 0, liq.level)
	await create_timer(2.5).timeout
	_check("it rises, and catches her if she dawdles (back at the start, it drains)", falls[0] >= 1, [liq.level, falls[0]])
	# --- auto-scroll ---------------------------------------------------------------------------
	change_scene_to_file("res://scenes/levels/w1/level_w1_01.tscn")
	for i in 10:
		await process_frame
	level = current_scene
	cat = level.player
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spikes.tscn") or o.scene_file_path.ends_with("water.tscn"):
			o.free()
	var sc = load("res://scenes/objects/auto_scroll.tscn").instantiate()
	sc.position = Vector2(300, 900)
	sc.width = 900.0
	sc.speed = 300.0
	level.get_node("Objects").add_child(sc)
	cat.global_position = Vector2(400, 895)
	cat.velocity = Vector2.ZERO
	await _frames(10)
	_check("she's in: the edge starts moving", sc.active, sc.active)
	await create_timer(1.5).timeout
	_check("standing still, the edge nudges her along", cat.global_position.x > 700.0, cat.global_position.x)
	_check("the screen can't go back", level.camera.limit_left > 300, level.camera.limit_left)
	await create_timer(2.0).timeout
	_check("at the end it stops and the screen is free again", not sc.active and level.camera.limit_left <= 0, [sc.active, level.camera.limit_left])
	# the guardian (level 9): the arena closes, a stomp while it's dizzy counts, touching it otherwise
	# hurts, yarn counts while dizzy, three hits beat it and the arena opens again
	sc.queue_free()
	var G = load("res://scenes/actors/enemies/guardian.gd")
	var gd = load("res://scenes/actors/enemies/guardian.tscn").instantiate()
	gd.position = Vector2(1400, 900)
	gd.arena = 1000.0
	cat.global_position = Vector2(300, 895)
	cat.velocity = Vector2.ZERO
	level.get_node("Objects").add_child(gd)
	await _frames(5)
	_check("before she's in: it waits, the arena is open", gd.state == G.State.WAIT and gd._walls[0].get_child(0).disabled, gd.state)
	cat.global_position = Vector2(1100, 895)
	cat.velocity = Vector2.ZERO
	await _frames(10)
	_check("she's in: the arena's walls close", gd.state != G.State.WAIT and not gd._walls[0].get_child(0).disabled, gd.state)
	var ghurts := [0]
	root.get_node("Events").player_hurt.connect(func(): ghurts[0] += 1)
	gd.state = G.State.DIZZY
	gd._t = 0.0
	cat.global_position = Vector2(1400, 600)
	cat.velocity = Vector2.ZERO
	await _frames(40)
	_check("dizzy: landing on it is a hit, no harm", gd.hits == 1 and ghurts[0] == 0, [gd.hits, ghurts[0]])
	cat.global_position = Vector2(1100, 895)
	await _frames(60)
	gd.state = G.State.DIZZY
	gd._t = 0.0
	_check("dizzy: a yarn ball is a hit too", gd.hit_by_yarn() and gd.hits == 2, gd.hits)
	gd.state = G.State.DIZZY
	gd._t = 0.0
	gd.hit_by_yarn()
	await _frames(3)
	_check("three hits: beaten, the arena opens", gd.state == G.State.BEATEN and gd._walls[0].get_child(0).disabled, [gd.state, gd.hits])
	var gd2 = load("res://scenes/actors/enemies/guardian.tscn").instantiate()
	gd2.position = Vector2(2600, 900)
	gd2.arena = 1000.0
	level.get_node("Objects").add_child(gd2)
	cat.global_position = Vector2(2300, 895)
	await _frames(10)
	gd2.state = G.State.STAND
	gd2._t = 0.0
	cat.global_position = Vector2(2600 - 100, 895)
	await _frames(5)
	_check("not dizzy: walking into it hurts", ghurts[0] >= 1, ghurts[0])
	# shooting stars (6-1): she comes along → it streaks and pops → bonus coins land ahead; grabbing one
	# counts on both sides; the rest blink away after a while
	gd2.queue_free()
	var S = load("res://scenes/objects/shooting_star.gd")
	var st = load("res://scenes/objects/shooting_star.tscn").instantiate()
	st.position = Vector2(4000, 900)
	st.stay = 2.0
	cat.global_position = Vector2(3200, 895)
	cat.velocity = Vector2.ZERO
	level.get_node("Objects").add_child(st)
	await _frames(10)
	_check("before she comes: no star", st.state == S.State.WAIT, st.state)
	cat.global_position = Vector2(3900, 895)
	await _frames(10)
	_check("she comes along: the star streaks", st.state == S.State.STREAK, st.state)
	await create_timer(2.0).timeout
	_check("it pops: bonus coins on the ground ahead", st.state == S.State.SHOWER and st.coins_left() == 5, [st.state, st.coins_left()])
	var gs2 = root.get_node("GameState")
	var before := [gs2.coins, gs2.coin_total]
	cat.global_position = st._coins[0].global_position + Vector2(0, 40)
	await _frames(6)
	_check("grabbing one: +1 coin and +1 to the total", gs2.coins == before[0] + 1 and gs2.coin_total == before[1] + 1, [before, gs2.coins, gs2.coin_total])
	cat.global_position = Vector2(3200, 895)
	await create_timer(3.5).timeout
	_check("the rest blink away", st.coins_left() == 0 and st.state == S.State.DONE, [st.coins_left(), st.state])
	# the bat flock (6-2): she starts the stretch → the warning (no bats yet) → the swarm sweeps in; standing
	# still, it reaches her (hurt); running, she stays ahead
	await create_timer(2.0).timeout   # (let the guardian's hurt finish: she goes back to the start)
	var B = load("res://scenes/objects/bat_flock.gd")
	var fl = load("res://scenes/objects/bat_flock.tscn").instantiate()
	fl.position = Vector2(5000, 900)
	fl.width = 3000.0
	cat.global_position = Vector2(4700, 895)
	level.get_node("Objects").add_child(fl)
	await _frames(10)
	_check("before the stretch: the bats wait", fl.state == B.State.WAIT, fl.state)
	cat.global_position = Vector2(5200, 895)
	await _frames(10)
	var h0: int = ghurts[0]
	_check("she starts it: the warning, no swarm yet", fl.state == B.State.WARN and not fl.active, fl.state)
	await create_timer(1.6).timeout
	_check("then the swarm sweeps in, behind her", fl.state == B.State.CHASE and fl.edge < cat.global_position.x, [fl.state, fl.edge])
	await create_timer(2.5).timeout
	_check("standing still: it reaches her", ghurts[0] > h0, ghurts[0])
	DirAccess.remove_absolute("user://twists_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])
