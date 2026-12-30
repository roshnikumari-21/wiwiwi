extends SceneTree
## World 10 (Spooky Manor) pieces, in the look-test levels dev/garden_demo.tscn (outdoors) and
## dev/manor_demo.tscn (indoors), built by tools/levels/build_world10.py demo.
## The look: each has its own background, World 10's music, its own ground kit; green pumpkin soup in the
## pits (falling in costs a heart); the thorny vines hurt; nothing from World 6 (no bats, no dark).
## Pumpkin slimes: hop along their path; squashed (stomp or yarn) they split into two little ones that jump
## apart and can't hurt at first; three coins in all; none of them ever hops off an edge; a play-through
## (stomp it on the run and carry on, fresh and tired) loses no heart.
## Spiders: asleep and shaking harmless, the thread shakes before the drop, touching it when it's down
## hurts, a stomp or yarn bonks it; play-throughs: wait and walk under, run straight under, jump on it.
## Chandeliers: swing on a steady rhythm and carry her standing still; neighbours meet; play-through across
## three of them, fresh and tired, from six different moments of the swing.
## Shy ghosts: freeze and hide while she looks, follow (slowly, after a peek) while she looks away, never
## leave their room, go home; yarn makes them vanish and come back; play-through: over it and on, 6 moments.
## Haunted books: rattle first (harmless), fly straight at one height and speed, go home and sleep; hurt on
## the ground, stomp and yarn work; play-throughs past two of them: jump over, and land on them.
## Magic mirrors: walking past one does nothing, jumping in takes her to its pair (and back), standing safe;
## play-throughs: up to the secret room for the Golden Yarn and back; up the mirror cliff, tired too.
## Ghost floorboards: two teams taking turns, a flicker first, she falls through a gone one, neighbours share
## a moment; play-throughs across a row and up and down a stair of them, fresh and tired, 6 moments each.
## The giant ghost chase: peeks in first, reaches a cat who stands still, then waits again; slower when she's
## tired; yarn stops it for a moment; play-through of the whole hallway, fresh and tired; it waves and goes.
## The Pumpkin King: two jumps (there and back), one wave at a time, then dizzy; harmless and hittable only then;
## 3 hits; the arena shuts and opens; losing a heart starts the fight over; whole fights, fresh and tired.
## Run: godot --headless --path . --fixed-fps 60 --script res://dev/m18_manor_test.gd
## (only some parts: add  -- looks pumpkins spiders chandeliers ghosts books mirrors boards chase king ; dev/fast_manor.sh runs them side by side)

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var save = root.get_node("SaveManager")
	save.settings_path = "user://manor_test.cfg"
	save.load_settings()
	save.set_setting("hints_done", true)
	var hurts := [0]
	var soups := [0]
	root.get_node("Events").player_hurt.connect(func(): hurts[0] += 1)
	root.get_node("Events").player_fell_in_water.connect(func(): soups[0] += 1)
	var only := OS.get_cmdline_user_args()
	for look in ([["garden", "GardenBackground"], ["manor", "ManorBackground"]] if only.is_empty() or "looks" in only else []):
		var t: String = look[0]
		change_scene_to_file("res://dev/%s_demo.tscn" % t)
		for i in 10:
			await process_frame
		var level = current_scene
		var cat = level.player
		root.get_node("GameState").hearts = 9
		_check(t + ": its own theme", level.theme == t, level.theme)
		var bg: String = level.get_node("Background").get_child(1).texture.resource_path
		_check(t + ": its own background", bg.contains("/backgrounds/%s/" % t), bg)
		_check(t + ": World 10's music", level.THEMES[t].music == "mus_world10" and ResourceLoader.exists("res://assets/audio/music/mus_world10.ogg"), level.THEMES[t].music)
		var wrong: Array = level.get_node("Terrain").get_children().filter(func(b): return b.theme != t)
		_check(t + ": every ground piece in its look", wrong.is_empty(), wrong)
		_check(t + ": full milk at the start", cat.energy > 0.97, cat.energy)
		var soup
		var vines
		var other := []
		for o in level.get_node("Objects").get_children():
			var f: String = o.scene_file_path
			if f.ends_with("water.tscn") and soup == null:
				soup = o
			elif f.ends_with("spikes.tscn") and vines == null:
				vines = o
			elif f.ends_with("slime.tscn"):
				o.process_mode = Node.PROCESS_MODE_DISABLED
				o.position.y += 5000.0
			for no in ["bat", "dark_zone", "firefly", "moonbeam", "hedgehog"]:
				if f.get_file().begins_with(no):
					other.append(f)
		_check(t + ": nothing of World 6's", other.is_empty(), other)
		_check(t + ": the spikes are thorny vines", vines.look == "vines", vines.look)
		await create_timer(2.5).timeout   # (just after appearing she is protected)
		var h0: int = hurts[0]
		await _place(cat, vines.global_position + Vector2(0, -10))
		_check(t + ": the vines hurt", hurts[0] == h0 + 1, hurts[0] - h0)
		await create_timer(2.5).timeout
		var s0: int = soups[0]
		await _place(cat, soup.global_position + Vector2(soup.width * 0.5, 0))
		await _frames(30)
		_check(t + ": falling in the soup costs a heart", soups[0] == s0 + 1, soups[0] - s0)
		await create_timer(2.0).timeout
	if only.is_empty() or "pumpkins" in only:
		await _pumpkins(hurts)
	if only.is_empty() or "spiders" in only:
		await _spiders(hurts)
	if only.is_empty() or "chandeliers" in only:
		await _chandeliers(hurts, soups)
	if only.is_empty() or "ghosts" in only:
		await _ghosts(hurts)
	if only.is_empty() or "books" in only:
		await _books(hurts)
	if only.is_empty() or "boards" in only:
		await _boards(hurts, soups)
	if only.is_empty() or "chase" in only:
		await _chase(hurts, soups)
	if only.is_empty() or "king" in only:
		await _king(hurts)
	if only.is_empty() or "mirrors" in only:
		await _mirrors(hurts)
	DirAccess.remove_absolute("user://manor_test.cfg")
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _pumpkins(hurts: Array) -> void:
	var stomps := [0]
	root.get_node("Events").enemy_stomped.connect(func(): stomps[0] += 1)
	# it hops, and stays on its path
	var level = await _fresh()
	var cat = level.player
	var p = _all("pumpkin_slime.tscn")[0]
	var home: Vector2 = p.global_position
	var top := home.y
	var far := 0.0
	for i in 600:
		await physics_frame
		top = minf(top, p.global_position.y)
		far = maxf(far, absf(p.global_position.x - home.x))
	_check("pumpkin: it hops", home.y - top > 120.0, home.y - top)
	_check("pumpkin: it stays on its path", far > 80.0 and far < p.patrol_distance + p.hop_length + 5.0, far)
	# stomped: two little ones jump apart; she lands between them, unhurt
	var coins0: int = root.get_node("GameState").coin_total
	var h0: int = hurts[0]
	await _drop_on(cat, p, stomps)
	_check("pumpkin: a stomp squashes it", stomps[0] == 1, stomps[0])
	var mid: float = cat.global_position.x
	await _frames(20)
	var halves := _littles()
	_check("pumpkin: it splits into two little ones", halves.size() == 2, halves.size())
	var gap := 0.0
	for i in 75:
		await physics_frame
		if i == 30:
			gap = absf(halves[0].global_position.x - halves[1].global_position.x)
	_check("pumpkin: they jump apart, either side of her", gap > 250.0 and (halves[0].global_position.x - mid) * (halves[1].global_position.x - mid) < 0.0, gap)
	_check("pumpkin: she isn't hurt landing between them", hurts[0] == h0, hurts[0] - h0)
	for half in halves:
		await _drop_on(cat, half, stomps)
	await _frames(40)
	_check("pumpkin: the little ones are squashed for good", stomps[0] == 3 and _littles().filter(func(l): return not l._squashed).is_empty(), stomps[0])
	_check("pumpkin: a coin for each: three", root.get_node("GameState").coin_total == coins0 + 3, root.get_node("GameState").coin_total - coins0)
	# yarn splits it too, and a settled little one hurts when walked into
	level = await _fresh()
	cat = level.player
	p = _all("pumpkin_slime.tscn")[0]
	_check("pumpkin: yarn hits it", p.hit_by_yarn(), false)
	await _frames(10)
	halves = _littles()
	_check("pumpkin: yarn splits it too", halves.size() == 2, halves.size())
	_check("pumpkin: a fresh little one can't hurt or be hit yet", not halves[0].hit_by_yarn(), true)
	await _frames(150)
	h0 = hurts[0]
	var hurt := false
	for i in 200:   # walk into it on the ground
		if halves[0].is_on_floor() and hurts[0] == h0:
			cat.global_position = halves[0].global_position + Vector2(-30, -1)
			cat.velocity = Vector2.ZERO
		await physics_frame
		hurt = hurt or hurts[0] > h0
	_check("pumpkin: walking into a settled little one hurts", hurt, hurts[0] - h0)
	# beside an edge: nobody hops into the soup
	level = await _fresh()
	level.player.global_position.x = 600.0
	p = _all("pumpkin_slime.tscn")[0]
	var ground = level.get_node("Terrain").get_children().filter(func(b): return not b.one_way and b.global_position.x < p.global_position.x and b.global_position.x + b.size.x > p.global_position.x)[0]
	var edge: float = ground.global_position.x + ground.size.x
	p.global_position.x = edge - 90.0
	p._home_x = edge - 90.0
	var lowest := 0.0
	for i in 420:
		await physics_frame
		lowest = maxf(lowest, p.global_position.y)
	_check("pumpkin: it never hops off an edge", lowest < ground.global_position.y + 5.0, lowest)
	p.global_position = Vector2(edge - 70.0, ground.global_position.y - 2.0)
	await _frames(3)
	p.hit_by_yarn()
	await _frames(8)
	halves = _littles()
	lowest = 0.0
	for i in 600:
		await physics_frame
		for half in halves:
			lowest = maxf(lowest, half.global_position.y)
	_check("pumpkin: nor do its halves", lowest < ground.global_position.y + 5.0 and halves.size() == 2, lowest)
	# play-through: run in, stomp it, carry on past the halves; six different moments of its hop
	for tired in [false, true]:
		var clean := 0
		for k in 6:
			level = await _fresh()
			cat = level.player
			root.get_node("GameState").hearts = 3
			p = _all("pumpkin_slime.tscn")[0]
			cat.global_position = Vector2(p.global_position.x - 750.0, p.global_position.y - 2.0)
			cat.velocity = Vector2.ZERO
			if tired:
				cat.energy = 0.02
			await _frames(140 + k * 13)
			h0 = hurts[0]
			var goal: float = p.global_position.x + 600.0
			Input.action_press("move_right")
			for i in 1500:
				await physics_frame
				if cat.global_position.x > goal or hurts[0] > h0:
					break
				var ahead := 9999.0
				for o in _all("pumpkin_slime.tscn"):
					if not o._squashed and o.global_position.x > cat.global_position.x - 20.0:
						ahead = minf(ahead, o.global_position.x - cat.global_position.x)
				if cat.is_on_floor() and ahead < (190.0 if tired else 260.0):
					Input.action_press("jump")
				elif not cat.is_on_floor() and cat.velocity.y > 0.0:
					Input.action_release("jump")
			Input.action_release("move_right")
			Input.action_release("jump")
			if hurts[0] == h0 and cat.global_position.x > goal:
				clean += 1
		_check("pumpkin: play-through past it, %s: 6 of 6 clean" % ("tired" if tired else "fresh"), clean == 6, clean)

func _spiders(hurts: Array) -> void:
	var stomps := [0]
	root.get_node("Events").enemy_stomped.connect(func(): stomps[0] += 1)
	var S = load("res://scenes/actors/enemies/spider.gd").Mode
	# she stands right under it: asleep -> shakes (harmless) -> drops (hurts) -> climbs -> asleep
	var level = await _fresh()
	var cat = level.player
	var s = _all("spider.tscn")[0]
	var seen := []
	await _frames(150)
	_check("spider: far away it sleeps", s.mode == S.SLEEP, s.mode)
	var h0: int = hurts[0]
	cat.global_position = s.global_position + Vector2(10, -2)
	cat.velocity = Vector2.ZERO
	var warned := 0
	var early := false
	for i in 330:
		await physics_frame
		if seen.is_empty() or seen[-1] != s.mode:
			seen.append(s.mode)
		if s.mode == S.SHAKE:
			warned += 1
			early = early or hurts[0] > h0
	_check("spider: sleeps, shakes, drops, dangles, climbs, sleeps", seen.slice(seen.find(S.SHAKE), seen.find(S.SHAKE) + 5) == [S.SHAKE, S.DROP, S.LOW, S.CLIMB, S.SLEEP], seen)
	_check("spider: its thread shakes 0.7 s first, harmless", warned >= 42 and not early, [warned, early])
	_check("spider: standing under it hurts", hurts[0] > h0, hurts[0] - h0)
	# yarn
	var n: int = stomps[0]
	_check("spider: yarn bonks it", s.hit_by_yarn() and stomps[0] == n + 1, stomps[0] - n)
	await _frames(80)
	_check("spider: and it's gone", _all("spider.tscn").size() == 1, _all("spider.tscn").size())
	# jumping up while it drops on her still hurts
	level = await _fresh()
	cat = level.player
	s = _all("spider.tscn")[0]
	await _frames(150)
	cat.global_position = s.global_position + Vector2(0, -2)
	cat.velocity = Vector2.ZERO
	h0 = hurts[0]
	for i in 120:
		await physics_frame
		if s.mode == S.DROP and cat.is_on_floor():
			Input.action_press("jump")
	Input.action_release("jump")
	_check("spider: jumping up into it as it drops hurts", hurts[0] > h0, hurts[0] - h0)
	# play-throughs, each from six different places (so the moments differ)
	for how in ["wait, then walk under", "wait, tired", "jump on it while it dangles"]:
		var clean := 0
		for k in 6:
			level = await _fresh()
			cat = level.player
			root.get_node("GameState").hearts = 3
			s = _all("spider.tscn")[0]
			_all("spider.tscn")[1].queue_free()
			cat.global_position = Vector2(s.global_position.x - 420.0 - k * 7.0, s.global_position.y - 2.0)
			cat.velocity = Vector2.ZERO
			if how == "wait, tired":
				cat.energy = 0.02
			await _frames(140)
			h0 = hurts[0]
			n = stomps[0]
			var gone := false
			var goal: float = s.global_position.x + 260.0
			for i in 1200:
				await physics_frame
				gone = not is_instance_valid(s) or s.mode == S.BONKED
				var ahead: float = 0.0 if gone else s.global_position.x - cat.global_position.x
				var go := true
				if not gone and ahead > 100.0:
					if how.begins_with("jump"):
						go = ahead > 190.0 or s.mode == S.LOW or not cat.is_on_floor()
					else:   # stop when it shakes; go once it has climbed over her head
						go = s.mode == S.SLEEP or (s.mode == S.CLIMB and s._y < -230.0)
				if how.begins_with("jump") and not gone and not cat.is_on_floor():
					go = ahead > 25.0   # steer in the air to come down on it
				if go:
					Input.action_press("move_right")
				else:
					Input.action_release("move_right")
				if how.begins_with("jump") and not gone and cat.is_on_floor() and ahead < 190.0 and s.mode == S.LOW:
					Input.action_press("jump")
				elif cat.velocity.y > 0.0:
					Input.action_release("jump")
				if cat.global_position.x > goal or hurts[0] > h0:
					break
			Input.action_release("move_right")
			Input.action_release("jump")
			await _frames(3)
			if hurts[0] > h0 or cat.global_position.x <= goal or (stomps[0] == n and how.begins_with("jump")):
				print("      %s %d: hurt %d, stomps %d, x %d of %d" % [how, k, hurts[0] - h0, stomps[0] - n, cat.global_position.x, goal])
			if hurts[0] == h0 and cat.global_position.x > goal and (stomps[0] > n or not how.begins_with("jump")):
				clean += 1
		_check("spider: play-through, %s: 6 of 6 clean" % how, clean == 6, clean)

func _chandeliers(hurts: Array, soups: Array) -> void:
	var level = await _fresh("manor")
	var cat = level.player
	var lamps := _all("chandelier.tscn")
	var a = lamps[0]
	await _frames(90)
	cat.global_position = a.global_position + Vector2(0, -4)
	cat.velocity = Vector2.ZERO
	await _frames(20)
	var rel: float = cat.global_position.x - a.global_position.x
	var on := true
	var drift := 0.0
	var xs := []
	var closest := 9999.0
	for i in 320:
		await physics_frame
		xs.append(a.global_position.x - a._home.x)
		on = on and cat.is_on_floor()
		drift = maxf(drift, absf(cat.global_position.x - a.global_position.x - rel))
		closest = minf(closest, lamps[1].global_position.x - a.global_position.x - a.DECK)
	_check("chandelier: it swings both ways", xs.min() < -a.swing + 3.0 and xs.max() > a.swing - 3.0, [xs.min(), xs.max()])
	_check("chandelier: it carries her standing still", on and drift < 12.0, [on, drift])
	_check("chandelier: neighbours meet", closest > 20.0 and closest < 80.0, closest)
	for tired in [false, true]:
		var clean := 0
		for k in 6:
			level = await _fresh("manor")
			cat = level.player
			root.get_node("GameState").hearts = 3
			lamps = _all("chandelier.tscn")
			for o in _all("slime.tscn"):
				o.queue_free()
			if tired:
				cat.energy = 0.02
			await _frames(90 + k * 47)
			var h0: int = hurts[0] + soups[0]
			if await _cross(cat, lamps) and hurts[0] + soups[0] == h0:
				clean += 1
		_check("chandelier: play-through across three, %s: 6 of 6 clean" % ("tired" if tired else "fresh"), clean == 6, clean)

## (the same bot as _chandelier_crossing in m1_levels_test.gd)
func _cross(cat, lamps: Array) -> bool:
	var shore: float = lamps[0]._home.x - lamps[0].swing - 175.0
	var x1: float = lamps[-1]._home.x + lamps[-1].swing + 175.0
	cat.global_position = Vector2(shore - 100.0, lamps[0]._home.y - 5.0)
	cat.velocity = Vector2.ZERO
	await _frames(12)
	for k in lamps.size() + 1:
		var on = lamps[k - 1] if k > 0 else null
		var to = lamps[k] if k < lamps.size() else null
		for i in 900:
			var stand: float = on.global_position.x + 80.0 if on else shore - 35.0
			var near: float = to.global_position.x - 115.0 if to else x1
			var here: float = on.global_position.x + 115.0 if on else shore
			if absf(cat.global_position.x - stand) < 25.0 and near - here < 140.0 and cat.is_on_floor():
				break
			_steer(cat, stand)
			await physics_frame
		Input.action_press("jump")
		for i in 120:
			_steer(cat, to.global_position.x if to else x1 + 90.0)
			await physics_frame
			if i == 25:
				Input.action_release("jump")
			if i > 6 and cat.is_on_floor():
				break
		Input.action_release("jump")
		_steer(cat, cat.global_position.x)
		await _frames(2)
		if not cat.is_on_floor() or (to and absf(cat.global_position.x - to.global_position.x) > 135.0):
			print("      chandelier hop %d missed at %s" % [k, cat.global_position])
			return false
	return cat.global_position.x > x1

func _steer(cat, x: float) -> void:
	var d: float = x - cat.global_position.x
	if d > 18.0:
		Input.action_release("move_left")
		Input.action_press("move_right")
	elif d < -18.0:
		Input.action_release("move_right")
		Input.action_press("move_left")
	else:
		Input.action_release("move_right")
		Input.action_release("move_left")

func _ghosts(hurts: Array) -> void:
	var stomps := [0]
	root.get_node("Events").enemy_stomped.connect(func(): stomps[0] += 1)
	var level = await _fresh("manor")
	var cat = level.player
	var g = _all("shy_ghost.tscn")[0]
	await _frames(90)
	# she looks at it: it hides, and doesn't come
	cat.global_position = g.global_position + Vector2(-300, -2)
	cat.velocity = Vector2.ZERO
	cat.sprite.flip_h = false
	await _frames(240)
	_check("ghost: looked at, it hides its face and stays", g.mode == g.Mode.HIDE and absf(g._x) < 30.0, [g.mode, g._x])
	# she turns her back: it peeks first, then follows, slower than a tired cat, and gets her
	cat.sprite.flip_h = true
	var h0: int = hurts[0]
	var x0: float = g._x
	await _frames(20)
	_check("ghost: it waits a moment before it dares", absf(g._x - x0) < 1.0, g._x - x0)
	var fastest := 0.0
	for i in 200:
		var was: float = g._x
		await physics_frame
		fastest = maxf(fastest, absf(g._x - was) * 60.0)
		if hurts[0] > h0:
			break
	_check("ghost: looked away from, it follows her and its touch hurts", hurts[0] > h0, g._x)
	_check("ghost: always slower than a tired cat", fastest > 150.0 and fastest < cat.run_speed * cat.tired_speed - 80.0, fastest)
	# out of its room: it stops at the end, then floats home once she has gone
	level = await _fresh("manor")
	cat = level.player
	g = _all("shy_ghost.tscn")[0]
	await _frames(90)
	cat.global_position = g.global_position + Vector2(g.room_right + 220.0, -2)
	cat.velocity = Vector2.ZERO
	cat.sprite.flip_h = false
	h0 = hurts[0]
	await _frames(420)
	_check("ghost: it never leaves its room", absf(g._x - g.room_right) < 5.0 and hurts[0] == h0, [g._x, g.room_right])
	cat.global_position = Vector2(600, 890)
	await _frames(360)
	_check("ghost: it floats home when she's gone", absf(g._x) < 5.0, g._x)
	# yarn
	var n: int = stomps[0]
	_check("ghost: yarn makes it giggle and go (a coin)", g.hit_by_yarn() and not g.hit_by_yarn() and stomps[0] == n + 1, stomps[0] - n)
	await _frames(90)
	cat.global_position = g.global_position + Vector2(-40, -2)
	h0 = hurts[0]
	await _frames(420)
	_check("ghost: gone, it can't hurt, and it won't come back on top of her", hurts[0] == h0 and g.mode == g.Mode.GONE, [hurts[0] - h0, g.mode])
	cat.global_position = Vector2(600, 890)
	await _frames(120)
	_check("ghost: then it's back", g.mode != g.Mode.GONE and g._sprite.modulate.a > 0.8, g.mode)
	# play-through: run up, jump over it, run on (it follows), stop at the end and turn to look at it
	for tired in [false, true]:
		var clean := 0
		for k in 6:
			level = await _fresh("manor")
			cat = level.player
			root.get_node("GameState").hearts = 3
			g = _all("shy_ghost.tscn")[0]
			cat.global_position = g.global_position + Vector2(-640.0 - k * 9.0, -2)
			cat.velocity = Vector2.ZERO
			if tired:
				cat.energy = 0.02
			await _frames(100 + k * 23)
			h0 = hurts[0]
			var goal: float = g.global_position.x + g.room_right - 60.0
			Input.action_press("move_right")
			for i in 900:
				await physics_frame
				var ahead: float = g.global_position.x + g._x - cat.global_position.x
				if cat.is_on_floor() and ahead > 0.0 and ahead < (175.0 if tired else 230.0):
					Input.action_press("jump")
				elif cat.velocity.y > 0.0:
					Input.action_release("jump")
				if cat.global_position.x > goal or hurts[0] > h0:
					break
			Input.action_release("move_right")
			Input.action_release("jump")
			Input.action_press("move_left")
			await _frames(3)
			Input.action_release("move_left")
			await _frames(150)
			if hurts[0] == h0 and cat.global_position.x > goal - 120.0:
				clean += 1
			else:
				print("      ghost, tired %s, %d: hurt %d, x %d of %d" % [tired, k, hurts[0] - h0, cat.global_position.x, goal])
		_check("ghost: play-through over it, on, then turn and look, %s: 6 of 6 clean" % ("tired" if tired else "fresh"), clean == 6, clean)

func _books(hurts: Array) -> void:
	var stomps := [0]
	root.get_node("Events").enemy_stomped.connect(func(): stomps[0] += 1)
	var level = await _fresh("manor")
	var cat = level.player
	var b = _all("haunted_book.tscn")[0]
	_all("haunted_book.tscn")[1].queue_free()
	var M = b.Mode
	await _frames(100)
	_check("book: far away it sleeps", b.mode == M.SLEEP, b.mode)
	cat.global_position = b.global_position + Vector2(-500, -2)
	cat.velocity = Vector2.ZERO
	var h0: int = hurts[0]
	var rattled := 0
	var early := false
	var ys := []
	var seen := []
	for i in 700:
		await physics_frame
		if seen.is_empty() or seen[-1] != b.mode:
			seen.append(b.mode)
		if b.mode == M.RATTLE and seen.count(M.RATTLE) == 1:
			rattled += 1
			early = early or hurts[0] > h0
		if b.mode == M.FLY and b._t > 0.2:
			ys.append(b._at.y)
	_check("book: it rattles 0.8 s first, harmless", rattled >= 46 and not early, [rattled, early])
	_check("book: it flies at one height", not ys.is_empty() and ys.max() - ys.min() < 3.0, [ys.min(), ys.max()])
	_check("book: it hurts her on the ground", hurts[0] == h0 + 1, hurts[0] - h0)
	_check("book: then home and asleep", seen.slice(seen.find(M.RATTLE), seen.find(M.RATTLE) + 4) == [M.RATTLE, M.FLY, M.HOME, M.SLEEP], seen)
	var n: int = stomps[0]
	_check("book: yarn bonks it", b.hit_by_yarn() and stomps[0] == n + 1, stomps[0] - n)
	for how in ["jump over them", "jump over them, tired", "land on them"]:
		var clean := 0
		for k in 6:
			level = await _fresh("manor")
			cat = level.player
			root.get_node("GameState").hearts = 3
			var books := _all("haunted_book.tscn")
			cat.global_position = books[0].global_position + Vector2(-1080.0 - k * 17.0, -2)
			cat.velocity = Vector2.ZERO
			if how.ends_with("tired"):
				cat.energy = 0.02
			await _frames(100)
			h0 = hurts[0]
			n = stomps[0]
			var goal: float = books[1].global_position.x + 200.0
			Input.action_press("move_right")
			for i in 1500:
				await physics_frame
				var ahead := 9999.0
				var pick = null
				for o in books:
					if is_instance_valid(o) and o.mode != M.BONKED and o.mode != M.HOME:
						var d: float = o.global_position.x + o._at.x - cat.global_position.x
						if d > -30.0 and d < ahead:
							ahead = d
							pick = o
				var flying: bool = pick != null and pick.mode == M.FLY
				# it comes at her at 380 px/s: jump earlier than for something standing still
				var jump_at := 330.0 if flying else 200.0
				if how.begins_with("land") and pick != null and pick.mode != M.SLEEP:
					jump_at = 270.0 if flying else 0.0   # she stands and waits for it, then jumps up to land on it
				if cat.is_on_floor() and ahead < jump_at:
					Input.action_press("jump")
				elif cat.velocity.y > 0.0:
					Input.action_release("jump")
				if how.begins_with("land") and pick != null and pick.mode != M.SLEEP:
					if not cat.is_on_floor() and ahead > 60.0 and cat.velocity.y > 0.0:   # steer to come down on it
						Input.action_press("move_right")
					else:
						Input.action_release("move_right")
				else:
					Input.action_press("move_right")
				if cat.global_position.x > goal or hurts[0] > h0:
					break
			Input.action_release("move_right")
			Input.action_release("jump")
			await _frames(2)
			if hurts[0] == h0 and cat.global_position.x > goal and (stomps[0] > n or not how.begins_with("land")):
				clean += 1
			else:
				print("      books, %s, %d: hurt %d, stomps %d, x %d of %d" % [how, k, hurts[0] - h0, stomps[0] - n, cat.global_position.x, goal])
		_check("book: play-through past two, %s: 6 of 6 clean" % how, clean == 6, clean)

func _mirrors(hurts: Array) -> void:
	var level = await _fresh("manor")
	var cat = level.player
	var ms := _all("magic_mirror.tscn")
	_check("mirror: a room pair and a cliff pair", ms.size() == 4 and ms[0].partner() == ms[1] and ms[2].partner() == ms[3], ms.size())
	await _frames(90)
	var h0: int = hurts[0]
	cat.global_position = ms[0].global_position + Vector2(-200, -2)
	cat.velocity = Vector2.ZERO
	Input.action_press("move_right")
	await _frames(45)
	Input.action_release("move_right")
	await _frames(10)
	_check("mirror: walking past it does nothing", cat.global_position.x > ms[0].global_position.x + 60.0 and cat.global_position.y > 800.0, cat.global_position)
	# jump in from the side, like a player; up to the secret room
	await _jump_into(cat, ms[0])
	_check("mirror: jumping in takes her to the secret room", _at_mirror(cat, ms[1]), cat.global_position)
	await _frames(100)
	_check("mirror: she stays there, seen and free to move", _at_mirror(cat, ms[1]) and cat.modulate.a > 0.99 and not cat.frozen and cat.is_physics_processing(), cat.global_position)
	Input.action_press("move_right")   # along the shelf to the Golden Yarn
	for i in 200:
		await physics_frame
		if cat.global_position.x > ms[1].global_position.x + 780.0:
			break
	Input.action_release("move_right")
	Input.action_press("jump")
	await _frames(20)
	Input.action_release("jump")
	await _frames(50)
	_check("mirror: the Golden Yarn up there can be reached", root.get_node("GameState").has_yarn, cat.global_position)
	await _jump_into(cat, ms[1])
	_check("mirror: and the mirror leads back down", _at_mirror(cat, ms[0]), cat.global_position)
	# off the end of the shelf: she lands safely below
	await _frames(60)
	await _jump_into(cat, ms[0])
	Input.action_press("move_right")
	for i in 400:
		await physics_frame
		if cat.global_position.y > 890.0:
			break
	Input.action_release("move_right")
	await _frames(20)
	_check("mirror: hopping off the shelf lands her below, unhurt", cat.is_on_floor() and cat.global_position.y > 890.0 and hurts[0] == h0, cat.global_position)
	for tired in [false, true]:
		level = await _fresh("manor")
		cat = level.player
		ms = _all("magic_mirror.tscn")
		await _frames(90)
		if tired:
			cat.energy = 0.02
		cat.global_position = ms[2].global_position + Vector2(-380, -2)
		cat.velocity = Vector2.ZERO
		await _frames(10)
		await _jump_into(cat, ms[2])
		var up := _at_mirror(cat, ms[3])
		Input.action_press("move_right")
		await _frames(60)
		Input.action_release("move_right")
		_check("mirror: play-through up the mirror cliff, %s" % ("tired" if tired else "fresh"), up and cat.is_on_floor() and cat.global_position.y < 500.0 and hurts[0] == h0, cat.global_position)

func _at_mirror(cat, m) -> bool:
	return cat.is_on_floor() and cat.global_position.distance_to(m.global_position) < 30.0

## Walk up to a mirror and jump into it.
func _jump_into(cat, m) -> void:
	for i in 400:
		await physics_frame
		var d: float = m.global_position.x - cat.global_position.x
		if absf(d) < 150.0 and cat.is_on_floor():
			break
		_steer(cat, m.global_position.x)
	Input.action_press("jump")
	for i in 60:
		_steer(cat, m.global_position.x)
		await physics_frame
		if cat.frozen:
			break
	_steer(cat, cat.global_position.x)
	Input.action_release("jump")
	await _frames(50)

func _boards(hurts: Array, soups: Array) -> void:
	var level = await _fresh("manor")
	var cat = level.player
	var all := _all("ghost_board.tscn")
	all.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var a = all[0]
	var b = all[1]
	var both := 0
	var none := 0
	var bare := 0
	var gone := 0
	for i in int(a.cycle() * 60.0) * 2:
		await physics_frame
		both += int(a.solid and b.solid)
		none += int(not a.solid and not b.solid)
		gone += int(not a.solid)
		bare += int(a.solid and a.left() > a.warn_time and a._time > 0.2 and a._boards.modulate.a < 0.99)
	_check("board: neighbours take turns, never both gone, and share a moment", none == 0 and both >= 100, [none, both])
	_check("board: it goes on a steady beat", absi(gone - int(a.off_time * 120.0)) <= 3, gone)
	_check("board: it only flickers before it goes", bare == 0, bare)
	# standing on one until it goes: she falls into the soup, after the flicker
	for i in 300:
		await physics_frame
		if a.solid and a._time < 0.05:
			break
	cat.global_position = a.global_position + Vector2(0, -3)
	cat.velocity = Vector2.ZERO
	var stood := 0
	var s0: int = soups[0]
	for i in 260:
		await physics_frame
		stood += int(cat.is_on_floor() and soups[0] == s0)
		if soups[0] > s0:
			break
	_check("board: it holds her until it's gone, then she falls through", soups[0] == s0 + 1 and stood > int(a.on_time * 60.0) - 15, [soups[0] - s0, stood])
	for part in [["a row of four", 0, 4], ["a stair up and down", 4, 9]]:
		for tired in [false, true]:
			var clean := 0
			for k in 6:
				level = await _fresh("manor")
				cat = level.player
				root.get_node("GameState").hearts = 3
				all = _all("ghost_board.tscn")
				all.sort_custom(func(p, q): return p.global_position.x < q.global_position.x)
				var row: Array = all.slice(part[1], part[2])
				await _frames(80 + k * 41)
				if tired:
					cat.energy = 0.02
				cat.global_position = Vector2(row[0].global_position.x - 310.0, 895.0)
				cat.velocity = Vector2.ZERO
				await _frames(12)
				var h0: int = hurts[0] + soups[0]
				if await _board_crossing(cat, row) and hurts[0] + soups[0] == h0:
					clean += 1
			_check("board: play-through over %s, %s: 6 of 6 clean" % [part[0], "tired" if tired else "fresh"], clean == 6, clean)

## (the same bot as in m1_levels_test.gd) ghost floorboards: like a player, wait until the next one is solid (with time left), hop onto
## its middle, wait there for the next; last, onto the far shore. `tired` is up to the caller.
func _board_crossing(player, boards: Array) -> bool:
	boards.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var ok := true
	for b in boards:
		for i in 600:
			if b.left() > 1.5:
				break
			await physics_frame
		await _hop_onto(player, b.global_position.x)
		if player.global_position.x < b.global_position.x and player.is_on_floor():   # a tired hop is short: step up to the middle
			Input.action_press("move_right")
			for i in 40:
				await physics_frame
				if player.global_position.x >= b.global_position.x:
					break
			Input.action_release("move_right")
			await _frames(3)
		ok = ok and player.is_on_floor() and absf(player.global_position.y - b.global_position.y) < 6.0
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 90:
		await physics_frame
		if i == 25:
			Input.action_release("jump")
		if i > 8 and player.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	await _frames(4)
	return ok and player.is_on_floor() and player.global_position.x > boards[-1].global_position.x + 180.0

func _hop_onto(player, x: float) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 120:
		await physics_frame
		if i == 25:
			Input.action_release("jump")
		if player.global_position.x >= x - 20.0:
			Input.action_release("move_right")
		if i > 6 and player.is_on_floor():
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	await _frames(4)

func _chase(hurts: Array, soups: Array) -> void:
	var G = load("res://scenes/actors/enemies/giant_ghost.gd")
	var level = await _fresh("manor")
	var cat = level.player
	var g = _all("giant_ghost.tscn")[0]
	await _frames(60)
	cat.global_position = g.global_position + Vector2(-200, -4)
	cat.velocity = Vector2.ZERO
	await _frames(30)
	_check("chase: it waits until she starts the hallway", g.state == G.State.WAIT and not g._ghost.visible, g.state)
	var h0: int = hurts[0]
	cat.global_position = g.global_position + Vector2(150, -4)
	await _frames(80)
	_check("chase: first it only peeks in, far behind", g.state == G.State.WARN and g._ghost.visible and g.edge < cat.global_position.x - 420.0 and hurts[0] == h0, [g.state, g.edge])
	var n := 0
	while hurts[0] == h0 and n < 400:
		await physics_frame
		n += 1
	_check("chase: the hug has its sound", root.get_node("AudioManager")._last_played.has("sfx_ghost_hug"), "")
	_check("chase: standing still, its hug reaches her after a fair while", hurts[0] == h0 + 1 and n > 60, [hurts[0] - h0, n])
	await _frames(220)
	_check("chase: then she's back and it waits again, one heart lost", hurts[0] == h0 + 1 and g.state == G.State.WAIT and not g._ghost.visible, [hurts[0] - h0, g.state])
	# yarn: she turns and throws
	cat.global_position = g.global_position + Vector2(300, -4)
	cat.velocity = Vector2.ZERO
	await _frames(110)
	var ball = load("res://scenes/objects/yarn_ball.tscn").instantiate()
	ball.dir = -1.0
	ball.position = cat.global_position + Vector2(-40, -60)
	level.get_node("Objects").add_child(ball)
	n = 0
	while g.state != G.State.SHY and n < 60:
		await physics_frame
		n += 1
	var at: float = g.edge
	await _frames(60)
	_check("chase: yarn makes it hide its face and stop a moment", g.state == G.State.SHY and absf(g.edge - at) < 2.0, [g.state, g.edge - at])
	await _frames(50)
	_check("chase: then it comes on again", g.state == G.State.CHASE, g.state)
	for tired in [false, true]:
		level = await _fresh("manor")
		cat = level.player
		g = _all("giant_ghost.tscn")[0]
		root.get_node("GameState").hearts = 3
		for s in _all("slime.tscn"):
			if s.global_position.x > g.global_position.x - 300.0:
				s.queue_free()
		await _frames(80)
		h0 = hurts[0] + soups[0]
		cat.energy = 0.001 if tired else 1.0
		cat.global_position = g.global_position + Vector2(-60, -4)
		cat.velocity = Vector2.ZERO
		var near := [INF]
		var ok := await _run_hall(cat, g, func():
			if g.active:
				near[0] = minf(near[0], cat.global_position.x - g.edge))
		_check("chase: play-through of the whole hallway, %s: no heart lost" % ("tired" if tired else "fresh"), ok and hurts[0] + soups[0] == h0, [cat.global_position, hurts[0] + soups[0] - h0])
		_check("chase: and it was after her the whole way, %s" % ("tired" if tired else "fresh"), near[0] > 0.0 and near[0] < 500.0, near)
		await _frames(20)
		var am = root.get_node("AudioManager")
		_check("chase: it called and said goodbye (its own sounds)", am._last_played.has("sfx_ghost_call") and am._last_played.has("sfx_ghost_bye"), am._last_played.keys())
		_check("chase: at the end it waves goodbye", g.state == G.State.AWAY and g._ghost.texture == G.WAVE, g.state)
		await _frames(130)
		_check("chase: and it's gone", g.state == G.State.DONE and not g._ghost.visible, g.state)

## Run right to the chase's end: jump at each edge, steering onto the next piece.
func _run_hall(cat, g, each: Callable) -> bool:
	var x1: float = g.global_position.x + g.width
	var tops := []   # [from x, to x]
	for b in current_scene.get_node("Terrain").get_children():
		if b.size.x > 200.0 and not b.one_way:
			tops.append([b.global_position.x, b.global_position.x + b.size.x])
	for f in _all("falling_platform.tscn"):
		tops.append([f.global_position.x - f.width * 0.5, f.global_position.x + f.width * 0.5])
	tops.sort_custom(func(a, b): return a[0] < b[0])
	var hold := 0
	var aim := INF
	for i in 2400:
		each.call()
		if cat.global_position.x > x1 + 60.0:
			Input.action_release("move_right")
			Input.action_release("jump")
			return true
		var x: float = cat.global_position.x
		hold -= 1
		if hold == 0:
			Input.action_release("jump")
		if cat.is_on_floor() and hold < 18:
			aim = INF
			for k in tops.size() - 1:
				if x >= tops[k][0] - 30.0 and x <= tops[k][1] + 30.0 and x > tops[k][1] - 18.0 and tops[k + 1][0] > tops[k][1] + 10.0:
					aim = minf(tops[k + 1][0] + 130.0, (tops[k + 1][0] + tops[k + 1][1]) * 0.5)
			if aim < INF:
				Input.action_press("jump")
				hold = 25
		if x < aim:
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
		await physics_frame
	Input.action_release("move_right")
	Input.action_release("jump")
	return false

func _king(hurts: Array) -> void:
	var G = load("res://scenes/actors/enemies/guardian.gd")
	var level = await _fresh("manor")
	var cat = level.player
	var g = _all("guardian.tscn")[0]
	await _frames(90)
	_check("king: he waits, the arena open", g.look == "king" and g.state == G.State.WAIT and not g._closed, g.state)
	cat.global_position = g.global_position + Vector2(-900, -3)
	cat.velocity = Vector2.ZERO
	# watch one round, keeping her out of it (just put back in the far corner, safe)
	var seen := []
	var two_waves := false
	var spots := []
	for i in 900:
		await physics_frame
		cat._safe_left = 0.5
		if seen.is_empty() or seen[-1] != g.state:
			seen.append(g.state)
			if g.state == G.State.LAND:
				spots.append(signf(g._body.x))
			if g.state == G.State.JUMP and not g._waves.is_empty() and g._waves[0] < 300.0:
				two_waves = true
		if g.state == G.State.DIZZY:
			break
	var S = G.State
	_check("king: he stands, then jumps there and back, then he's dizzy", seen.slice(-8) == [S.STAND, S.CROUCH, S.JUMP, S.LAND, S.CROUCH, S.JUMP, S.LAND, S.DIZZY] and spots.size() == 2 and spots[0] != spots[1], [seen, spots])
	_check("king: one wave is well away before the next jump", not two_waves, "")
	_check("king: the arena is shut", g._closed, g._closed)
	var h0: int = hurts[0]
	cat._safe_left = 0.0
	cat.global_position = g.global_position + g._body + Vector2(-60, -3)
	await _frames(20)
	_check("king: dizzy, touching him is harmless", hurts[0] == h0, hurts[0] - h0)
	_check("king: yarn counts as a hit then", g.hit_by_yarn() and g.hits == 1, g.hits)
	await _frames(70)
	cat.global_position = g.global_position + g._body + Vector2(-60, -3)
	cat._safe_left = 0.0
	await _frames(20)
	_check("king: any other time it hurts", hurts[0] == h0 + 1, hurts[0] - h0)
	await _frames(150)
	_check("king: back at the flag, the fight starts over, arena open", g.state == G.State.WAIT and g.hits == 0 and not g._closed, [g.state, g.hits])
	for tired in [false, true]:
		var clean := 0
		var open := 0
		for k in 6:   # from six places, at his two speeds (10-10's last fight: 0.85)
			level = await _fresh("manor")
			var player = level.player
			g = _all("guardian.tscn")[0]
			g.pace = 1.0 if k < 3 else 0.85
			root.get_node("GameState").hearts = 3
			await _frames(90)
			h0 = hurts[0]
			player.global_position = g.global_position + Vector2([-900, -500, -700, 400, -250, 800][k], -5)
			player.velocity = Vector2.ZERO
			player.energy = 0.0 if tired else 1.0
			await _fight(player, g, G)
			clean += int(g.state == G.State.BEATEN and hurts[0] == h0 and g.hits == 3)
			await _frames(10)
			open += int(not g._closed)
		_check("king: whole fights won, %s: 6 of 6 with no heart lost" % ("tired" if tired else "fresh"), clean == 6, clean)
		_check("king: and the way on is open", open == 6, open)

## (the same bot as in m1_levels_test.gd's _guardian_fight)
func _fight(player, g, G) -> void:
	var jump_left := 0
	for i in 7000:
		await physics_frame
		if g.state == G.State.BEATEN:
			break
		var rel: float = player.global_position.x - g.global_position.x
		var bx: float = g._body.x
		var move := 0.0
		var jump := false
		if g.state == G.State.DIZZY or g.state == G.State.LAND and (g.look != "king" or g._jumps == 1):   # (the king jumps twice)
			move = signf(bx - rel) if absf(bx - rel) > 15.0 else 0.0   # run to it
			if g.state == G.State.DIZZY and absf(bx - rel) < 230.0 and g.dizzy_left() > 0.5:
				jump = true                                            # and hop on top
		elif g.state == G.State.JUMP:
			if absf(rel - g._to.x) < 260.0:
				move = signf(rel - g._to.x)                            # out from under where it lands
		elif absf(rel - bx) < 200.0:
			move = signf(rel - bx) if rel != bx else 1.0               # don't stand against it
		if not g._waves.is_empty() and player.is_on_floor():
			var front: float = g._waves[0]
			for wx in [g._wave_at - front, g._wave_at + front]:
				var d: float = rel - wx
				if ((wx < g._wave_at and d < 0.0) or (wx > g._wave_at and d > 0.0)) and absf(d) < 110.0:
					jump = true                                        # hop the wave
		if jump and player.is_on_floor() and jump_left <= 0:
			jump_left = 22
		Input.action_release("move_left")
		Input.action_release("move_right")
		if move > 0.0:
			Input.action_press("move_right")
		elif move < 0.0:
			Input.action_press("move_left")
		if jump_left > 0:
			Input.action_press("jump")
			jump_left -= 1
		else:
			Input.action_release("jump")
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_release("jump")

func _fresh(look := "garden"):
	change_scene_to_file("res://dev/%s_demo.tscn" % look)
	await _frames(10)
	return current_scene

func _all(ending: String) -> Array:
	return current_scene.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with(ending) and not o.is_queued_for_deletion())

func _littles() -> Array:
	return _all("pumpkin_slime.tscn").filter(func(o): return o.little)

func _drop_on(cat, target, stomps: Array) -> void:
	var n: int = stomps[0]
	await _frames(70)
	cat.global_position = target.global_position + Vector2(0, -330)
	cat.velocity = Vector2.ZERO
	for i in 90:
		if stomps[0] > n or not is_instance_valid(target):
			return
		cat.global_position.x = target.global_position.x
		await physics_frame

func _place(cat, at: Vector2) -> void:
	cat.global_position = at
	cat.velocity = Vector2.ZERO
	cat.reset_physics_interpolation()
	await _frames(12)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(what: String, ok: bool, got) -> void:
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok else "  (got %s)" % str(got)))
	if not ok:
		_fails += 1
