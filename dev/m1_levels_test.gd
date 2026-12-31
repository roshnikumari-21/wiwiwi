extends SceneTree
const SeaAnchorState := {"SHAKE": 1, "FALL": 2}
## Plays every level in the catalog:
##  - it loads, counts its coins, has a checkpoint and the girl, can be finished at her
##    (Next level button, or a "World complete" card on each world's last level)
##  - every crossing is actually ridden or jumped like a player would, with no heart lost:
##    sliding-plank chains, bobbing planks over rivers, diagonal planks, lifts and mushroom cliffs,
##    and World 2's crumbling roof tiles (bridges over the canal, staircases up to a ledge).
## Run: godot --headless --path . --script res://dev/m1_levels_test.gd   [-- w4_01 ...  to check only some]

var _fails := 0
var _completed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs = root.get_node("GameState")
	root.get_node("Events").level_completed.connect(func(_s, _c, _t, _y): _completed = true)
	var levels: Array = gs.catalog.levels
	var only: Array = Array(OS.get_cmdline_user_args())   # e.g. `-- w4_01`: check just those levels (by id prefix)
	for data in levels:
		if not only.is_empty() and not only.any(func(p): return data.id.begins_with(p)):
			continue
		var level = await _load(data.scene_path)
		var coins: int = level.get_meta("coins")
		_check("%s: loads, %d coins counted" % [data.id, coins], gs.coin_total == coins and coins > 0 and gs.current_level_id == data.id, gs.coin_total)
		_check("%s: has a checkpoint and the girl" % data.id, level.find_children("*", "Area2D", true, false).filter(func(n): return n.is_in_group("goal")).size() == 1 and level.get_node("Objects").find_children("Checkpoint*", "", false).size() >= 1, "")
		level.queue_free()
		await _frames(2)
		await _crossings(data)

		level = await _load(data.scene_path)
		var girl: Node2D = level.get_node("Objects/GoalGirl")
		_completed = false
		await _place(level.get_node("Player"), girl.global_position + Vector2(-150, 0))
		for i in 900:   # the world finale's hug is longer
			if _completed:
				break
			await physics_frame
		_check("%s: finished at the girl" % data.id, _completed, "")
		var menu = level.get_node("Hud/SafeArea/Hud").menu
		var last: bool = data.is_reunion   # the world's last level
		if last:
			_check("%s: World %d complete card" % [data.id, data.world], menu.find_child("WorldStars", true, false) != null, "")
		elif gs.catalog.next_after(data.id) != null:
			_check("%s: Next level button" % data.id, menu.find_child("RESULT_NEXT", true, false) != null, "")
		else:   # the newest level built so far (its world is still being made): no Next yet
			_check("%s: no Next button yet (newest level)" % data.id, menu.find_child("RESULT_NEXT", true, false) == null, "")
		level.queue_free()
		await _frames(2)
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

## Finds each crossing in the level and tries it, each in a freshly loaded level (full hearts).
func _crossings(data) -> void:
	await _mirror_trips(data)
	var id: String = data.id
	var probe = await _load(data.scene_path)
	var waters := []
	var mushrooms := []
	var steams := []
	var tiles := []   # World 2 crumbling roof tiles (positions)
	for o in probe.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("crumble_tile.tscn"):
			tiles.append(o.global_position)
		elif o.scene_file_path.ends_with("water.tscn"):
			waters.append(String(o.name))
		elif o.scene_file_path.ends_with("mushroom.tscn"):
			mushrooms.append(String(o.name))
		elif o.scene_file_path.ends_with("steam_vent.tscn"):
			steams.append(String(o.name))
	probe.queue_free()
	await _frames(2)
	for water_name in waters:
		var level = await _load(data.scene_path)
		var gs = root.get_node("GameState")
		var player = level.get_node("Player")
		var objects: Array = level.get_node("Objects").get_children().filter(func(o): return not o.is_in_group("coins"))
		var water = level.get_node("Objects/" + water_name)
		await _frames(80)   # the start-of-level safe time runs out
		await _water_crossing(level, id, water, objects, player, gs)
		level.queue_free()
		await _frames(2)
	for m_name in mushrooms:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _mushroom_crossing(level, id, level.get_node("Objects/" + m_name), level.get_node("Player"))
		level.queue_free()
		await _frames(2)
	for s_name in steams:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _steam_crossing(level, id, level.get_node("Objects/" + s_name), level.get_node("Player"))
		level.queue_free()
		await _frames(2)
	tiles.sort_custom(func(a, b): return a.x < b.x)
	var chains := []   # tiles close together = one crossing (a bridge or a staircase)
	for t in tiles:
		if chains.is_empty() or t.x - chains[-1][-1].x > 450.0:
			chains.append([])
		chains[-1].append(t)
	for chain in chains:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _crumble_crossing(id, chain, level.get_node("Player"))
		level.queue_free()
		await _frames(2)
	# World 4 ledge hops: narrow ledges across a wide river
	var hop_probe = load(data.scene_path).instantiate()
	var hops := {}
	for b in hop_probe.get_node("Terrain").get_children():
		if String(b.name).begins_with("Hop"):
			var tag := String(b.name).get_slice("_", 0)
			if not hops.has(tag):
				hops[tag] = []
			hops[tag].append(Rect2(b.global_position, b.size))
	hop_probe.free()
	for tag in hops:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _hop_crossing(id, hops[tag], level.get_node("Player"))
		level.queue_free()
		await _frames(2)
	# World 4 icicle arches: run the floor route below like a player who watches the shadows
	var arch_probe = load(data.scene_path).instantiate()
	var arches := []   # [from x, to x, floor y]
	for b in arch_probe.get_node("Terrain").get_children():
		var bn := String(b.name)
		if bn.begins_with("Canopy") and bn.ends_with("_Step"):
			var tag := bn.get_slice("_", 0)
			var last_end := 0.0
			for w in arch_probe.get_node("Terrain").get_children():
				if String(w.name).begins_with(tag + "_Walk"):
					last_end = maxf(last_end, w.global_position.x + w.size.x)
			var has_icicles := false
			for o in arch_probe.get_node("Objects").get_children():
				if o.scene_file_path.ends_with("pinecone.tscn") and o.look == "icicle" and o.global_position.x > b.global_position.x and o.global_position.x < last_end:
					has_icicles = true
			if has_icicles:
				arches.append([b.global_position.x - 150.0, last_end + 250.0, b.global_position.y + 180.0])
	# World 5 palm groves: coconuts close together (within 700 px) form one run along the ground below them
	var nuts: Array = arch_probe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("pinecone.tscn") and (o.look in ["coconut", "rock"] or (o.look == "cone" and data.world >= 6)))
	nuts.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var ground_start := func(n) -> float:   # start of the ground the coconut stands on (never in water before it)
		for b in arch_probe.get_node("Terrain").get_children():
			if b is GroundBlock and not b.one_way and absf(b.global_position.y - n.global_position.y) < 2.0 					and n.global_position.x >= b.global_position.x and n.global_position.x <= b.global_position.x + b.size.x:
				return b.global_position.x + 40.0
		return -INF
	var grove := []
	for n in nuts + [null]:
		if not grove.is_empty() and (n == null or n.global_position.x - grove[-1].global_position.x > 700.0):
			var from: float = maxf(grove[0].global_position.x - 450.0, ground_start.call(grove[0]))
			arches.append([from, grove[-1].global_position.x + 300.0, grove[0].global_position.y])
			grove = []
		if n != null:
			grove.append(n)
	arch_probe.free()
	for arch in arches:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _icicle_run(id, arch, level)
		level.queue_free()
		await _frames(2)
	var probe2 = load(data.scene_path).instantiate()
	var ices: Array = probe2.get_node("Terrain").get_children().filter(func(b): return b is GroundBlock and b.theme == "ice" and not b.one_way)
	var ice_names: Array = ices.map(func(b): return String(b.name))
	var quick_names: Array = probe2.get_node("Terrain").get_children().filter(func(b): return b is GroundBlock and b.theme == "quicksand" and not b.one_way).map(func(b): return String(b.name))
	var penguins: Array = probe2.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("penguin.tscn")).map(func(o): return String(o.name))
	var moles: Array = probe2.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("mole.tscn")).map(func(o): return String(o.name))
	var bats: Array = probe2.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("bat.tscn")).map(func(o): return String(o.name))
	var embers: Array = probe2.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("ember_hopper.tscn")).map(func(o): return String(o.name))
	probe2.free()
	for b_name in bats:
		await _bat_pass(id, data.scene_path, b_name)
	for e_name in embers:
		await _ember_pass(id, data.scene_path, e_name)
	# World 7 fire vents: vents close together on one stretch = a row, run behind its wave of fire
	var vprobe = load(data.scene_path).instantiate()
	var vents: Array = vprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("fire_vent.tscn"))
	vents.sort_custom(func(a, b): return a.position.x < b.position.x)
	var rows := []
	for v in vents:
		if rows.is_empty() or v.position.x - rows[-1][-1].position.x > 700.0 or absf(v.position.y - rows[-1][-1].position.y) > 2.0:
			rows.append([])
		rows[-1].append(v)
	var row_names: Array = rows.map(func(r): return r.map(func(v): return String(v.name)))
	vprobe.free()
	for names in row_names:
		await _vent_run(id, data.scene_path, names)
	var wprobe = load(data.scene_path).instantiate()
	var winds: Array = wprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("wind_zone.tscn")).map(func(o): return String(o.name))
	wprobe.free()
	for w_name in winds:
		await _wind_run(id, data.scene_path, w_name)
	var cprobe = load(data.scene_path).instantiate()
	var crushers: Array = cprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("crusher.tscn")).map(func(o): return String(o.name))
	cprobe.free()
	for c_name in crushers:
		await _crusher_pass(id, data.scene_path, c_name)
	var hprobe = load(data.scene_path).instantiate()
	var holes: Array = hprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("black_hole.tscn")).map(func(o): return String(o.name))
	hprobe.free()
	for h_name in holes:
		await _hole_pass(id, data.scene_path, h_name)
	var uprobe = load(data.scene_path).instantiate()
	var saucers: Array = uprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("saucer.tscn")).map(func(o): return String(o.name))
	uprobe.free()
	for u_name in saucers:
		await _saucer_pass(id, data.scene_path, u_name)
	var ringprobe = load(data.scene_path).instantiate()
	var robjs: Array = ringprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("boost_ring.tscn"))
	var firsts: Array = robjs.filter(func(o): return not robjs.any(func(q): return (q.position + q.target).distance_to(o.position) < 60.0)).map(func(o): return String(o.name))
	ringprobe.free()
	for r_name in firsts:
		await _ring_pass(id, data.scene_path, r_name)
	var sprobe = load(data.scene_path).instantiate()
	var swims: Array = sprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("swim_zone.tscn")).map(func(o): return String(o.name))
	sprobe.free()
	for z_name in swims:
		await _swim_pass(id, data.scene_path, z_name)
	var gprobe = load(data.scene_path).instantiate()
	var gates: Array = gprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("gate.tscn")).map(func(o): return String(o.name))
	gprobe.free()
	for g_name in gates:
		await _gate_pass(id, data.scene_path, g_name)
	var bprobe = load(data.scene_path).instantiate()
	var belts: Array = bprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("conveyor.tscn")).map(func(o): return String(o.name))
	bprobe.free()
	for b_name in belts:
		await _belt_run(id, data.scene_path, b_name)
	var rprobe = load(data.scene_path).instantiate()
	var chases: Array = rprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("rising_liquid.tscn")).map(func(o): return String(o.name))
	rprobe.free()
	for r_name in chases:
		await _chase_run(id, data.scene_path, r_name)
	var aprobe = load(data.scene_path).instantiate()
	var scrolls: Array = aprobe.get_node("Objects").get_children().filter(func(o): return (o.scene_file_path.ends_with("auto_scroll.tscn") or o.scene_file_path.ends_with("bat_flock.tscn") or o.scene_file_path.ends_with("giant_ghost.tscn"))).map(func(o): return String(o.name))
	aprobe.free()
	for a_name in scrolls:
		await _scroll_run(id, data.scene_path, a_name)
	var gdprobe = load(data.scene_path).instantiate()
	var guards: Array = gdprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("guardian.tscn")).map(func(o): return String(o.name))
	gdprobe.free()
	for gd_name in guards:
		await _guardian_fight(id, data.scene_path, gd_name)
	for p_name in penguins:
		await _penguin_pass(id, data.scene_path, p_name)
	for m_name in moles:
		await _mole_pass(id, data.scene_path, m_name)
	for ice_name in ice_names:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _ice_crossing(id, level.get_node("Terrain/" + ice_name), level.get_node("Player"))
		level.queue_free()
		await _frames(2)
	# World 10 haunted books: past each floor's books like a player, fresh and tired
	var hbprobe = load(data.scene_path).instantiate()
	var books: Array = hbprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("haunted_book.tscn"))
	var first_books: Array = []   # the first one on each floor
	var prev_book := Vector2(-9999, 0)
	for hb in books:
		if hb.global_position.x - prev_book.x > 900.0 or absf(hb.global_position.y - prev_book.y) > 4.0:
			first_books.append(String(hb.name))
		prev_book = hb.global_position
	hbprobe.free()
	for book_name in first_books:
		await _book_pass(id, data.scene_path, book_name)
	# World 10 shy ghosts: run past each one like a player, fresh and tired
	var ghprobe = load(data.scene_path).instantiate()
	var ghosts: Array = ghprobe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("shy_ghost.tscn")).map(func(o): return String(o.name))
	ghprobe.free()
	for ghost_name in ghosts:
		await _ghost_pass(id, data.scene_path, ghost_name)
	for quick_name in quick_names:
		var level = await _load(data.scene_path)
		await _frames(80)
		await _quicksand_crossing(id, level.get_node("Terrain/" + quick_name), level.get_node("Player"))
		level.queue_free()
		await _frames(2)
	for quick_name in quick_names:   # pools with stepping pots: also hop across pot to pot
		var level = await _load(data.scene_path)
		var pool = level.get_node("Terrain/" + quick_name)
		var pots: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("bump_crate.tscn") 			and o.global_position.x > pool.global_position.x and o.global_position.x < pool.global_position.x + pool.size.x and o.global_position.y < pool.global_position.y)
		if not pots.is_empty():
			await _frames(80)
			await _pot_hop(id, pool, pots, level.get_node("Player"))
		level.queue_free()
		await _frames(2)

## World 4: run at a penguin like a player, from before its path, and jump it when it's 150-260 px
## ahead (whether it waddles, warns or slides at her). Tried at 3 moments of its rhythm; she must get
## past its path with no heart lost (stomping it on the way is fine).
func _penguin_pass(id: String, path: String, name: String) -> void:
	var fails := []
	for wait in [10, 70, 130]:
		var level = await _load(path)
		await _frames(80 + wait)
		var player = level.get_node("Player")
		var pg = level.get_node("Objects/" + name)
		var gs = root.get_node("GameState")
		gs.hearts = 3
		var home: float = pg._home_x
		var reach: float = pg.patrol_distance + 100.0
		await _place(player, Vector2(home - reach - 350.0, pg.global_position.y - 5.0))
		Input.action_press("move_right")
		for i in 600:
			await physics_frame
			if player.global_position.x > home + reach + 150.0:
				break
			if is_instance_valid(pg) and not pg._squashed and player.is_on_floor():
				var ahead: float = pg.global_position.x - player.global_position.x
				if ahead > 150.0 and ahead < 260.0:
					Input.action_press("jump")
					await _frames(22)
					Input.action_release("jump")
		Input.action_release("move_right")
		await _frames(10)
		if gs.hearts < 3:
			fails.append(wait)
		level.queue_free()
		await _frames(2)
	_check("%s: past %s (3 timings), no heart lost" % [id, name], fails.is_empty(), fails)

## World 6: walk along the floor under a sleeping bat like a player: when it wakes (eyes glow), step back,
## let it swoop past, and run on under its perch while it flies home. No heart lost.
func _bat_pass(id: String, path: String, name: String) -> void:
	var probe = load(path).instantiate()
	var flyer: bool = probe.get_node("Objects/" + name).patrol_range > 0.0
	probe.free()
	if flyer:
		await _flyer_pass(id, path, name)
		return
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var bat = level.get_node("Objects/" + name)
	await _frames(80)
	gs.hearts = 3
	var perch: Vector2 = bat.global_position
	var floor_y: float = perch.y + 340.0
	await _place(player, Vector2(perch.x - 700.0, floor_y - 5.0))
	await _frames(10)
	var B = load("res://scenes/actors/enemies/bat.gd")
	var stepped_back := false
	Input.action_press("move_right")
	for i in 900:
		await physics_frame
		if not stepped_back and is_instance_valid(bat) and bat.mode == B.Mode.WAKE:
			stepped_back = true
			Input.action_release("move_right")
			Input.action_press("move_left")
			await _frames(30)
			Input.action_release("move_left")
			for j in 300:   # wait until it has swooped past and is flying home
				if not is_instance_valid(bat) or bat.mode == B.Mode.RETURN:
					break
				await physics_frame
			Input.action_press("move_right")
		if player.global_position.x > perch.x + 250.0:
			break
	Input.action_release("move_right")
	Input.action_release("move_left")
	await _frames(4)
	var ok: bool = player.global_position.x > perch.x + 250.0 and gs.hearts == 3
	_check("%s: under the bat at x %d (woke: %s), stepped back and ran on, no heart lost" % [id, int(perch.x), stepped_back], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## World 7: a row of fire vents (or one alone): like a player, wait a little before the first one until
## its fire has just gone out, then run along the row behind the wave of fire. No heart lost.
func _vent_run(id: String, path: String, names: Array) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var row: Array = names.map(func(n): return level.get_node("Objects/" + n))
	var V = load("res://scenes/objects/fire_vent.gd")
	await _frames(80)
	gs.hearts = 3
	var first = row[0]
	var last = row[-1]
	await _place(player, Vector2(first.global_position.x - 260.0, first.global_position.y - 5.0))
	for i in 600:
		if first.state == V.State.REST and first._time < 0.08:
			break
		await physics_frame
	Input.action_press("move_right")
	for i in 600:
		await physics_frame
		if player.global_position.x > last.global_position.x + 200.0:
			break
	Input.action_release("move_right")
	await _frames(4)
	var ok: bool = player.global_position.x > last.global_position.x + 200.0 and gs.hearts == 3
	_check("%s: %d fire vent%s at x %d, run behind the fire, no heart lost" % [id, row.size(), "" if row.size() == 1 else "s", int(first.global_position.x)], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## Worlds 6+: a wind-gust stretch: like a player, wait at its start for the calm, then run across it
## (gusts push her back or on; the stretch's enemies have their own checks and are taken away here).
func _wind_run(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var zone = level.get_node("Objects/" + name)
	var x0: float = zone.global_position.x
	var x1: float = x0 + zone.width
	for o in level.get_node("Objects").get_children():
		if (o.scene_file_path.ends_with("slime.tscn") or _haunts(o) or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn")) or o.scene_file_path.ends_with("bat.tscn")) \
				and o.global_position.x > x0 - 300.0 and o.global_position.x < x1 + 300.0:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(x0 + 60.0, zone.global_position.y - 5.0))
	var W = load("res://scenes/objects/wind_zone.gd")
	for i in 600:
		if zone.state == W.State.CALM and zone._time < 0.1:
			break
		await physics_frame
	Input.action_press("move_right")
	for i in 900:
		await physics_frame
		if player.global_position.x > x1 - 60.0:
			break
	Input.action_release("move_right")
	_check("%s: across the windy stretch at x %d (%s), no heart lost" % [id, int(x0), "headwind" if zone.strength < 0.0 else "tailwind"], player.global_position.x > x1 - 60.0 and gs.hearts == 3, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## A crusher (a twist): like a player, walk up to it; when it gets angry, stop and wait for the slam,
## then run on past while it sits and winds back up. No heart lost.
## World 9: a reef basin: like a player, walk in, swim across near the top (a stroke whenever she sinks
## too deep, picking up the air bubbles on the way), and jump out onto the far shore. No heart lost.
func _swim_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var z = level.get_node("Objects/" + name)
	var x0: float = z.global_position.x
	var x1: float = x0 + z.width
	var surface: float = z.surface_y()
	await _frames(80)
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("_slime.tscn") and o.global_position.x < x0:
			o.queue_free()   # (the slimes on the beach have their own checks)
	gs.hearts = 3
	await _place(player, Vector2(x0 - 250.0, surface - 65.0))
	Input.action_press("move_right")
	var bubbles: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("air_bubble.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
	var jellies: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("jellyfish.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
	var puffers: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("pufferfish.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
	var arches: Array = level.get_node("Terrain").get_children().filter(func(b): return b is GroundBlock and not b.one_way \
		and b.global_position.y < surface and b.global_position.y + b.size.y > surface + 40.0 and b.global_position.x > x0 and b.global_position.x < x1)
	if OS.has_environment("DBG"):
		root.get_node("Events").player_hurt.connect(func():
			print("DBG HURT at ", player.global_position, " air ", player.air, " swim ", player.swimming, " v ", player.velocity)
			for jf in level.get_tree().get_nodes_in_group("jellyfish"):
				if absf(jf.global_position.x - player.global_position.x) < 200.0:
					print("DBG   jelly ", jf.global_position, " drift ", jf.drift(), " t ", jf._t, " rise ", jf.rise))
		root.get_node("Events").checkpoint_reached.connect(func(p): print("DBG FLAG at ", p))
	for g in level.get_tree().get_nodes_in_group("guardians"):
		g.queue_free()   # (the fight has its own check)
	var leg := {}   # trench -> the point of its route she's swimming to
	var tap := 0
	for i in int(z.width / 300.0 * 60.0) * 2 + 3600:   # (a whole-level sea is long, with waits)
		await physics_frame
		var in_trench := false   # a trench: follow its route down, under the rock, and up the bubble stream
		for tr in level.get_tree().get_nodes_in_group("trenches"):
			var pts: Array = tr.route()
			var n: int = leg.get(tr, 0)
			var tx: float = player.global_position.x - tr.global_position.x
			if tx < 60.0:
				leg.erase(tr)
			if tx < 60.0 or tx > tr.length() or n >= pts.size() or not player.swimming:
				continue
			in_trench = true
			var to: Vector2 = pts[n] - player.global_position
			if absf(to.x) < 45.0 and (to.y > -60.0 if n == pts.size() - 1 else absf(to.y) < 60.0 if n == 0 else to.y < 30.0):
				leg[tr] = n + 1
			Input.action_release("move_left")
			Input.action_release("move_right")
			if absf(to.x) > 25.0:
				Input.action_press("move_right" if to.x > 0.0 else "move_left")
			tap = maxi(tap - 1, 0)
			if tap == 0:
				Input.action_release("jump")
				if to.y < -10.0 and player.velocity.y > -50.0:
					Input.action_press("jump")
					tap = 4
		if in_trench:
			continue
		Input.action_release("move_left")
		var wait := false   # a jellyfish just ahead, its stinging part level with her: wait for the gap
		var lane_aim := -1.0   # a jellyfish just ahead: like a player, pick the lane (top or bottom) it will stay clear of
		# jellyfish and pufferfish: sink and swim along the sea floor under them, first waiting out of their
		# reach until she's low enough (the safe way a careful player always has)
		for foe in jellies + puffers:
			if not is_instance_valid(foe):
				continue
			var dx: float = foe.global_position.x - player.global_position.x
			if dx < -170.0 or dx > 560.0:
				continue
			lane_aim = INF   # no strokes: down to the floor
			var reach: float = foe.rise * 0.5 + 90.0 if foe in jellies else 125.0   # how low it can hurt her
			if dx > 130.0 and dx < 380.0 and player.global_position.y - 55.0 < foe.global_position.y + reach and not player.is_on_floor():
				wait = true
		var fetch: Node2D = null   # short of air with a bubble just ahead: up to it first (they're never right beside a foe)
		if player.air < 0.6:
			for bb in bubbles:
				var bx: float = bb.global_position.x - player.global_position.x
				if bb._gone <= 0.0 and bx > -20.0 and bx < 420.0:
					fetch = bb
		if fetch and not (jellies + puffers).any(func(f): return is_instance_valid(f) and f.global_position.x - player.global_position.x > -150.0 and f.global_position.x < fetch.global_position.x):
			lane_aim = fetch.global_position.y + 40.0
			wait = fetch.global_position.x - player.global_position.x < 30.0   # rise beside it if she's still below
		for an in level.get_tree().get_nodes_in_group("sea_anchors"):   # an anchor: it shakes / falls just ahead: wait for the drop
			var adx: float = an.global_position.x - player.global_position.x
			if adx > 125.0 and adx < 330.0 and an.state in [SeaAnchorState.SHAKE, SeaAnchorState.FALL]:
				wait = true
				lane_aim = surface + 260.0   # (deep enough that a stroke doesn't pop her out of the water)
		for pe in level.get_tree().get_nodes_in_group("pearls"):   # a clam's pearl: swim into it
			var pdx: float = pe.global_position.x - player.global_position.x
			if not pe.is_on and pdx > -60.0 and pdx < 600.0:
				lane_aim = pe.global_position.y - 30.0
				wait = pdx < 20.0
		var gate_x := INF   # a ride's next gate of sea urchins: steer for the biggest gap in its column
		for ur in level.get_tree().get_nodes_in_group("urchins"):
			if level.get_tree().get_nodes_in_group("trenches").any(func(tr): return ur.global_position.x > tr.global_position.x and ur.global_position.x < tr.global_position.x + tr.length()):
				continue   # (a trench has its own route)
			if ur.global_position.x - player.global_position.x > -70.0 and ur.global_position.x - player.global_position.x < 1250.0:
				gate_x = minf(gate_x, ur.global_position.x)
		if gate_x < INF:
			var ys: Array = [surface - 30.0]
			var floor_y := surface + 580.0
			for ur in level.get_tree().get_nodes_in_group("urchins"):
				if absf(ur.global_position.x - gate_x) < 5.0:
					ys.append(ur.global_position.y)
			for b in level.get_node("Terrain").get_children():
				if b is GroundBlock and b.global_position.y > surface + 300.0 and b.global_position.x <= gate_x and b.global_position.x + b.size.x > gate_x:
					floor_y = b.global_position.y
			ys.append(floor_y + 10.0)
			ys.sort()
			var best := 0
			for k in ys.size() - 1:
				if ys[k + 1] - ys[k] > ys[best + 1] - ys[best]:
					best = k
			lane_aim = ys[best + 1] - 100.0
		if player.is_on_wall() and not wait:
			lane_aim = -1.0   # a step in the floor: up and over it
		if OS.has_environment("TRACE") and i % 10 == 0 and player.global_position.x > float(OS.get_environment("TRACE")) and player.global_position.x < float(OS.get_environment("TRACE")) + 900.0:
			print("DBG ", i, " ", player.global_position.round(), " v ", player.velocity.round(), " wait ", wait, " lane ", lane_aim, " sf ", player._speed_factor())
		if wait and player.swimming:
			Input.action_release("move_right")
		else:
			Input.action_press("move_right")
		if tap > 0:
			tap -= 1
			if tap == 0:
				Input.action_release("jump")
		if player.swimming:
			var mid_y: float = player.global_position.y - 60.0
			var aim: float = surface + 120.0   # (not so near the top that a stroke leaps her out)
			for bb in bubbles:   # dip down to a bubble just ahead (not while waiting for a jellyfish)
				if not wait and is_instance_valid(bb) and bb._gone <= 0.0 and player.air < 0.85 \
						and bb.global_position.x - player.global_position.x > 0.0 and bb.global_position.x - player.global_position.x < 500.0:
					aim = bb.global_position.y
			for ar in arches:   # a coral arch just ahead (or over her): dive under it
				var adx: float = ar.global_position.x - player.global_position.x
				if adx < 450.0 and adx + ar.size.x > -60.0:
					aim = maxf(aim, ar.global_position.y + ar.size.y + 110.0)
			if lane_aim >= 0.0:
				aim = lane_aim
			if player.global_position.x > x1 - 260.0:
				aim = surface + 40.0   # up to the top at the end...
				if tap == 0 and (mid_y - surface < 90.0 or player.velocity.y > -50.0):
					Input.action_press("jump")   # ...and out
					tap = 4
			elif mid_y > aim and tap == 0 and player.velocity.y > -50.0:
				Input.action_press("jump")
				tap = 4
		if player.global_position.x > x1 + 300.0 and player.is_on_floor():
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	var ok: bool = player.global_position.x > x1 + 200.0 and not player.swimming and gs.hearts == 3
	_check("%s: swam across the basin at x %d and climbed out, no heart lost" % [id, int(x0)], ok, [player.global_position, player.swimming, gs.hearts, player.air])
	level.queue_free()
	await _frames(2)

## World 8: a chain of boost rings: like a player, run to the edge and jump into the first ring; she
## must fly the whole chain and land on the far shore, no heart lost.
func _ring_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var r0 = level.get_node("Objects/" + name)
	var ground_y: float = r0.global_position.y + 230.0
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(r0.global_position.x - 120.0, ground_y - 5.0))
	Input.action_press("jump")
	Input.action_press("move_right")
	var boosted := false
	for i in 500:
		await physics_frame
		boosted = boosted or player.is_boosting()
		if i == 25:
			Input.action_release("jump")
		if i > 40 and player.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	var ok: bool = boosted and player.is_on_floor() and player.global_position.x > r0.global_position.x + 1000.0 and gs.hearts == 3
	_check("%s: flew the boost-ring chain at x %d to the far shore, no heart lost" % [id, int(r0.global_position.x)], ok, [boosted, player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## World 8: a saucer alien: like a player, walk on under it, waiting while it glows just ahead of her
## or a blob is falling in front of her; a glow right over her or behind her: keep running.
func _saucer_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var sc = level.get_node("Objects/" + name)
	var U = load("res://scenes/actors/enemies/saucer.gd")
	var x0: float = sc._home.x
	var reach: float = sc.patrol_range
	for o in level.get_node("Objects").get_children():
		if (o.scene_file_path.ends_with("slime.tscn") or _haunts(o) or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn")) \
				or o.scene_file_path.ends_with("gate.tscn")) and absf(o.global_position.x - x0) < reach + 700.0:
			o.queue_free()   # (enemies and gates in its stretch have their own checks)
	await _frames(80)
	gs.hearts = 3
	# start just before its path (its path is always over ground, with room: the fairness test)
	await _place(player, Vector2(x0 - reach - 150.0, sc._ground_y - 5.0))
	var waited := 0
	for i in 1500:
		await physics_frame
		var px: float = player.global_position.x
		var stop := false
		var ahead: float = sc.global_position.x - px
		if sc.mode == U.Mode.GLOW and ahead > 110.0 and ahead < 320.0 and sc._until_drop > 0.0:
			stop = true   # it's about to drop just ahead: wait (right over her or nearer: run on, she's past it in time)
		for b in sc._blobs:
			if is_instance_valid(b) and b.global_position.x - px > -60.0 and b.global_position.x - px < 220.0:
				stop = true   # a blob falling in front of her: let it land
		if stop:
			Input.action_release("move_right")
			waited += 1
		else:
			Input.action_press("move_right")
		if px > x0 + reach + 150.0:
			break
	Input.action_release("move_right")
	var ok: bool = player.global_position.x > x0 + reach + 150.0 and gs.hearts == 3
	_check("%s: walked under the saucer at x %d (waited %d frames), no heart lost" % [id, int(x0), waited], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## World 8: a black hole: like a player, walk the line under it at full speed (no jump near it).
func _hole_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var bh = level.get_node("Objects/" + name)
	var x0: float = bh.global_position.x
	for o in level.get_node("Objects").get_children():   # the stretch's other enemies have their own checks
		if (o.scene_file_path.ends_with("slime.tscn") or _haunts(o) or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn"))) and absf(o.global_position.x - x0) < 700.0:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(x0 - 450.0, bh.global_position.y + bh.above - 5.0))
	Input.action_press("move_right")
	for i in 300:
		await physics_frame
		if player.global_position.x > x0 + 450.0:
			break
	Input.action_release("move_right")
	var ok: bool = player.global_position.x > x0 + 450.0 and gs.hearts == 3
	_check("%s: walked under the black hole at x %d, no heart lost" % [id, int(x0)], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

func _crusher_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var cr = level.get_node("Objects/" + name)
	var C = load("res://scenes/objects/crusher.gd")
	var x0: float = cr.global_position.x
	for o in level.get_node("Objects").get_children():   # the stretch's other enemies have their own checks
		if (o.scene_file_path.ends_with("slime.tscn") or _haunts(o) or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn")) or o.scene_file_path.ends_with("bat.tscn")) \
				and absf(o.global_position.x - x0) < 700.0:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(x0 - 400.0, cr.global_position.y - 5.0))
	Input.action_press("move_right")
	var waited := false
	for i in 900:
		await physics_frame
		if cr.state == C.State.ANGRY or cr.state == C.State.FALL:
			if not waited:
				Input.action_release("move_right")
				waited = true
		elif waited and cr.state in [C.State.SLAM, C.State.RISE]:
			Input.action_press("move_right")
		if player.global_position.x > x0 + 250.0:
			break
	Input.action_release("move_right")
	var ok: bool = player.global_position.x > x0 + 250.0 and gs.hearts == 3
	_check("%s: past the crusher at x %d (waited for the slam: %s), no heart lost" % [id, int(x0), waited], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## A switch gate (a twist): like a player, land on its switch, then run straight to the gate and through
## before it shuts (the stretch's enemies have their own checks and are taken away here).
func _gate_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var gate = level.get_node("Objects/" + name)
	var sw: Node2D
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("gate_switch.tscn") and o.link == gate.link:
			sw = o
		elif (o.scene_file_path.ends_with("slime.tscn") or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn")) or o.scene_file_path.ends_with("bat.tscn") \
				or o.scene_file_path.ends_with("fire_vent.tscn")) and o.global_position.x > sw_x(level, gate) - 300.0 and o.global_position.x < gate.global_position.x + 300.0:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	await _place(player, sw.global_position + Vector2(0, -sw.TOP - 30.0))
	await _frames(20)
	var opened: bool = gate.is_open
	Input.action_press("move_right")
	for i in 900:
		await physics_frame
		if player.global_position.x > gate.global_position.x + 150.0:
			break
	Input.action_release("move_right")
	var ok: bool = opened and player.global_position.x > gate.global_position.x + 150.0 and gs.hearts == 3
	_check("%s: switch pressed, through the gate at x %d before it shut, no heart lost" % [id, int(gate.global_position.x)], ok, [opened, player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

func sw_x(level, gate) -> float:
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("gate_switch.tscn") and o.link == gate.link:
			return o.global_position.x
	return gate.global_position.x

## Conveyor ground (a twist): walk along the belt to its end (slow against it, fast with it) — she gets
## there, the belt doesn't stop her for good (its enemies / hazards have their own checks).
func _belt_run(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var belt = level.get_node("Objects/" + name)
	var x0: float = belt.global_position.x
	var x1: float = x0 + belt.width
	for o in level.get_node("Objects").get_children():
		if (o.scene_file_path.ends_with("slime.tscn") or _haunts(o) or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn")) or o.scene_file_path.ends_with("bat.tscn") \
				or o.scene_file_path.ends_with("spikes.tscn") or o.scene_file_path.ends_with("pinecone.tscn")) and o.global_position.x > x0 - 300.0 and o.global_position.x < x1 + 300.0:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(x0 + 40.0, belt.global_position.y - 5.0))
	Input.action_press("move_right")
	var frames := 0
	for i in 900:
		await physics_frame
		frames += 1
		if player.global_position.x > x1 - 30.0:
			break
	Input.action_release("move_right")
	var ok: bool = player.global_position.x > x1 - 30.0 and gs.hearts == 3
	_check("%s: along the %s conveyor at x %d (%.1f s), no heart lost" % [id, "backward" if belt.speed < 0.0 else "forward", int(x0), frames / 60.0], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## The chase (a twist): like a player, climb straight up ahead of the rising lava / water — hop up the
## tree's ledges, or float up each steam vent and steer onto its cliff — and reach the top, no heart lost.
func _chase_run(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var liq = level.get_node("Objects/" + name)
	var x0: float = liq.global_position.x
	var x1: float = x0 + liq.width
	for o in level.get_node("Objects").get_children():   # its enemies / rocks have their own checks
		if (o.scene_file_path.ends_with("slime.tscn") or _haunts(o) or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn")) or o.scene_file_path.ends_with("bat.tscn") \
				or o.scene_file_path.ends_with("pinecone.tscn") or o.scene_file_path.ends_with("fire_vent.tscn")) and o.global_position.x > x0 and o.global_position.x < x1:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(x0 + 20.0, liq.global_position.y - 5.0))
	var steams: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("steam_vent.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
	steams.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	if not steams.is_empty():
		for st in steams:
			var cliff = _cliff_after(level, st)
			await _walk_to(player, st.global_position.x)
			for i in 400:
				await physics_frame
				if player.global_position.y < cliff.global_position.y - 40.0:
					break
			Input.action_press("move_right")
			for i in 200:
				await physics_frame
				if player.is_on_floor() and player.global_position.x > cliff.global_position.x + 40.0:
					break
			Input.action_release("move_right")
	else:
		var ledges: Array = level.get_node("Terrain").get_children().filter(func(b): return b is GroundBlock and String(b.name).begins_with("Climb") \
			and b.global_position.x > x0 and b.global_position.x < x1)
		var climbs := {}
		for b in ledges:
			var tag := String(b.name).get_slice("_", 0)
			if not climbs.has(tag):
				climbs[tag] = []
			climbs[tag].append(b)
		var tags: Array = climbs.keys()
		tags.sort_custom(func(a, b): return climbs[a][0].global_position.x < climbs[b][0].global_position.x)
		for tag in tags:
			var steps: Array = climbs[tag]
			steps.sort_custom(func(a, b): return a.global_position.y > b.global_position.y)   # lowest first
			await _walk_to(player, steps[0].global_position.x - 120.0)
			for b in steps:
				await _hop_to(player, b.global_position.x + b.size.x * 0.5)
			var top_x: float = steps[-1].global_position.x + steps[-1].size.x + 120.0   # onto the cliff, beside the top ledge
			await _hop_to(player, top_x)
	await _walk_to(player, x1 - 60.0)
	var top_ok: bool = player.global_position.y < liq.top
	_check("%s: climbed ahead of the rising %s at x %d, no heart lost" % [id, liq.look, int(x0)], top_ok and gs.hearts == 3, [player.global_position, liq.level, gs.hearts])
	level.queue_free()
	await _frames(2)

## The auto-scroll ride (a twist): like a player, keep running right and jump at the end of each piece of
## ground (crumbling / falling rows included) — the moving edge never catches her, no heart lost.
func _scroll_run(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var sc = level.get_node("Objects/" + name)
	var x0: float = sc.global_position.x
	var x1: float = x0 + sc.width
	var surfaces := []   # [from x, to x]
	for b in level.get_node("Terrain").get_children():
		if b is GroundBlock and not b.one_way and b.global_position.x < x1 + 400.0 and b.global_position.x + b.size.x > x0 - 400.0:
			surfaces.append([b.global_position.x, b.global_position.x + b.size.x, false])
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("crumble_tile.tscn") and o.global_position.x > x0 and o.global_position.x < x1:
			surfaces.append([o.global_position.x - 153.0, o.global_position.x + 153.0, true])
		elif o.scene_file_path.ends_with("falling_platform.tscn") and o.global_position.x > x0 and o.global_position.x < x1:
			surfaces.append([o.global_position.x - o.width * 0.5, o.global_position.x + o.width * 0.5, true])
		elif (o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("bat.tscn")) and o.global_position.x > x0 - 300.0 and o.global_position.x < x1 + 300.0:
			o.queue_free()   # its enemies have their own checks
	surfaces.sort_custom(func(a, b): return a[0] < b[0])
	var tiles: Array = surfaces.filter(func(t): return t[2])
	var jumps := []
	for i in surfaces.size() - 1:
		if surfaces[i + 1][0] > surfaces[i][1] + 10.0 and surfaces[i][1] > x0 and surfaces[i][1] < x1 and not surfaces[i][2]:
			jumps.append(surfaces[i][1] - 40.0)
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(x0 + 60.0, sc.global_position.y - 5.0))
	var pushed := false
	Input.action_press("move_right")
	var jump_left := 0
	var aim := INF   # while in the air: the middle of the piece of ground she's jumping to
	for i in 2400:
		await physics_frame
		pushed = pushed or sc.active
		if player.is_on_floor() and jump_left < 20:   # (not the frames right after a jump: she's still leaving)
			aim = INF
			Input.action_press("move_right")
		elif aim < INF and player.global_position.x >= aim - 20.0:
			Input.action_release("move_right")   # steer: drop down onto its middle, like a player
		if OS.has_environment("DBG") and i % 15 == 0:
			print("DBG t=%d x=%d y=%d floor=%s edge=%d hearts=%d jumps=%s" % [i, player.global_position.x, player.global_position.y, player.is_on_floor(), sc.edge, gs.hearts, str(jumps.slice(0, 2))])
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				Input.action_release("jump")
		elif player.is_on_floor() and ((not jumps.is_empty() and player.global_position.x >= jumps[0]) \
				or tiles.any(func(t): return player.global_position.x > t[0] - 10.0 and player.global_position.x < t[1] + 10.0)):
			if not jumps.is_empty() and player.global_position.x >= jumps[0] - 400.0:
				jumps.pop_front()   # (on a crumbling / falling tile: hop on at once, like a player)
			Input.action_press("jump")
			jump_left = 25
			var px: float = player.global_position.x
			for sfc in surfaces:   # the next piece of ground ahead
				if sfc[0] > px + 20.0:
					aim = (sfc[0] + sfc[1]) * 0.5 if sfc[2] else sfc[0] + 120.0
					break
		while not jumps.is_empty() and player.global_position.x > jumps[0] + 120.0:
			jumps.pop_front()
		if player.global_position.x > x1 + 100.0:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	var ok: bool = pushed and player.global_position.x > x1 + 100.0 and gs.hearts == 3
	_check("%s: %s at x %d: ran it to its end, no heart lost" % [id, "outran the giant ghost" if sc.scene_file_path.ends_with("giant_ghost.tscn") else "outran the bat flock" if sc.scene_file_path.ends_with("bat_flock.tscn") else "rode the auto-scroll", int(x0)], ok, [pushed, player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## The guardian (level 9): like a player — wait, jump each shockwave as it comes, and when it's dizzy hop
## onto it; three hits beat it. No heart lost.
func _guardian_fight(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var g = level.get_node("Objects/" + name)
	var G = load("res://scenes/actors/enemies/guardian.gd")
	await _frames(80)
	gs.hearts = 3
	if g.look == "pearl":
		await _pearl_fight(id, level, player, g)
		return
	await _place(player, g.global_position + Vector2(-250, -5))
	if OS.has_environment("DBG"):
		root.get_node("Events").player_hurt.connect(func(): print("DBG HURT state=%d rel=%d y=%d vy=%d body=%s waves=%s at=%s" % [g.state, player.global_position.x - g.global_position.x, player.global_position.y - g.global_position.y, player.velocity.y, str(g._body), str(g._waves), str(g._wave_at)]))
	var jump_left := 0
	for i in 7000:
		await physics_frame
		if g.state == G.State.BEATEN:
			break
		var rel: float = player.global_position.x - g.global_position.x
		var bx: float = g._body.x
		if OS.has_environment("DBG") and (i % 20 == 0 or g.state == G.State.DIZZY and i % 3 == 0):
			print("DBG i=%d state=%d hits=%d rel=%d y=%d vy=%d floor=%s body=%s waves=%s hearts=%d" % [i, g.state, g.hits, rel, player.global_position.y - g.global_position.y, player.velocity.y, player.is_on_floor(), str(g._body), str(g._waves), gs.hearts])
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
	var ok: bool = g.state == G.State.BEATEN and gs.hearts == 3
	_check("%s: beat the %s guardian (%d hits), no heart lost" % [id, g.look, g.hits], ok, [g.state, g.hits, gs.hearts])
	level.queue_free()
	await _frames(2)

## World 9's Pearl Slime, underwater: like a player, keep up over its bubble waves out at the side it's on,
## and when it's dizzy swim over it and sink onto its head.
func _pearl_fight(id: String, level, player, g) -> void:
	var gs = root.get_node("GameState")
	var G = load("res://scenes/actors/enemies/guardian.gd")
	await _place(player, g.global_position + Vector2(-900, -350))
	if OS.has_environment("DBG"):
		root.get_node("Events").player_hurt.connect(func(): print("DBG HURT state=%d t=%.2f hits=%d cat=%s body=%s waves=%s air=%.2f" % [g.state, g._t, g.hits, str(player.global_position - g.global_position), str(g._body), str(g._waves), player.air]))
	var tap := 0
	for i in 7000:
		await physics_frame
		if g.state == G.State.BEATEN:
			break
		var rel: Vector2 = player.global_position - g.global_position
		var over := false
		var to_x: float = (signf(g._body.x) if g._body.x != 0.0 else -1.0) * 780.0
		if g.state == G.State.LAND or g.state == G.State.DIZZY and g.dizzy_left() > 0.5:
			to_x = g._body.x
			over = g.state == G.State.DIZZY and absf(rel.x - to_x) < 70.0
		elif g.state == G.State.JUMP:
			to_x = signf(rel.x) * 780.0
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(rel.x - to_x) > 20.0:
			Input.action_press("move_right" if rel.x < to_x else "move_left")
		tap -= 1
		if tap <= 0:
			Input.action_release("jump")
			if not over and rel.y > -290.0 and player.velocity.y > -50.0:
				Input.action_press("jump")
				tap = 4
	for a in ["move_left", "move_right", "jump"]:
		Input.action_release(a)
	_check("%s: beat the pearl guardian underwater (%d hits), no heart lost" % [id, g.hits], g.state == G.State.BEATEN and gs.hearts == 3, [g.state, g.hits, gs.hearts])
	level.queue_free()
	await _frames(2)

func _walk_to(player, x: float) -> void:
	var dir := "move_right" if x > player.global_position.x else "move_left"
	Input.action_press(dir)
	for i in 600:
		await physics_frame
		if (dir == "move_right" and player.global_position.x >= x) or (dir == "move_left" and player.global_position.x <= x):
			break
	Input.action_release(dir)
	await _frames(4)

## A full jump towards x (either way), letting go of the arrow once she's above it.
func _hop_to(player, x: float) -> void:
	var right: bool = x > player.global_position.x
	var dir := "move_right" if right else "move_left"
	Input.action_press(dir)
	Input.action_press("jump")
	for i in 120:
		await physics_frame
		if i == 25:
			Input.action_release("jump")
		if (right and player.global_position.x >= x - 20.0) or (not right and player.global_position.x <= x + 20.0):
			Input.action_release(dir)
		if i > 6 and player.is_on_floor():
			break
	Input.action_release(dir)
	Input.action_release("jump")
	await _frames(4)

## World 7: an ember hopper in a lava pit: like a player, wait at the edge for it to splash back in,
## then jump the pit. No heart lost.
func _ember_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var hop = level.get_node("Objects/" + name)
	var pit: Node2D
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("water.tscn") and hop.global_position.x > o.global_position.x and hop.global_position.x < o.global_position.x + o.width:
			pit = o
	await _frames(80)
	gs.hearts = 3
	await _place(player, Vector2(pit.global_position.x - 150.0, pit.global_position.y - 105.0))
	var E = load("res://scenes/actors/enemies/ember_hopper.gd")
	for i in 400:
		if hop.mode == E.Mode.HIDDEN and hop._time < 0.1:
			break
		await physics_frame
	await _hop(player)
	await _frames(10)
	var ok: bool = player.is_on_floor() and player.global_position.x > pit.global_position.x + pit.width + 10.0 and gs.hearts == 3
	_check("%s: over the ember hopper's lava pit at x %d (after its splash), no heart lost" % [id, int(pit.global_position.x)], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## A patrolling flyer (Worlds 6+). Over a pit: wait at the edge until it's at the far end, then jump
## the pit. Over ground: walk under it (it flies above her head; the stretch's other enemies are taken
## away here, they have their own checks). No heart lost.
func _flyer_pass(id: String, path: String, name: String) -> void:
	var level = await _load(path)
	var gs = root.get_node("GameState")
	var player = level.get_node("Player")
	var bat = level.get_node("Objects/" + name)
	var home: Vector2 = bat._home
	var ember: bool = bat.ember
	var reach: float = bat.patrol_range
	var pit: Node2D = null
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("water.tscn") and home.x > o.global_position.x and home.x < o.global_position.x + o.width:
			pit = o
		elif o != bat and (o.scene_file_path.ends_with("slime.tscn") or (o.scene_file_path.ends_with("hedgehog.tscn") or o.scene_file_path.ends_with("crystal_alien.tscn"))) \
				and absf(o.global_position.x - home.x) < 900.0:
			o.queue_free()
	await _frames(80)
	gs.hearts = 3
	var ok := false
	if pit:
		var floor_y: float = pit.global_position.y - 100.0
		await _place(player, Vector2(pit.global_position.x - 150.0, floor_y - 5.0))
		for i in 600:   # until it's at the far end of its patrol
			if not is_instance_valid(bat) or bat.position.x > home.x + reach * 0.9:
				break
			await physics_frame
		await _hop(player)
		await _frames(10)
		ok = player.is_on_floor() and player.global_position.x > pit.global_position.x + pit.width and gs.hearts == 3
	else:
		var floor_y: float = home.y + 220.0
		var from: float = home.x - reach - 300.0
		var to: float = home.x + reach + 200.0
		for b in level.get_node("Terrain").get_children():   # stay on the flyer's own stretch of ground
			if b is GroundBlock and not b.one_way and absf(b.global_position.y - floor_y) < 2.0 \
					and home.x >= b.global_position.x and home.x <= b.global_position.x + b.size.x:
				from = maxf(from, b.global_position.x + 60.0)
				to = minf(to, b.global_position.x + b.size.x - 80.0)
		await _place(player, Vector2(from, floor_y - 5.0))
		Input.action_press("move_right")
		for i in 400:
			await physics_frame
			if player.global_position.x > to:
				break
		Input.action_release("move_right")
		ok = player.global_position.x > to and gs.hearts == 3
	_check("%s: past the flying %s at x %d (%s), no heart lost" % [id, "ember bat" if ember else "bat", int(home.x), "jumped the pit" if pit else "walked under"], ok, [player.global_position, gs.hearts])
	level.queue_free()
	await _frames(2)

## World 5: walk past a sand mole like a player, at 3 moments of its rhythm. Tunnelling, its mound is
## safe to walk over. If it starts trembling just ahead she waits for it to pop up; if it trembles right
## under her she keeps going (she's clear before it pops). Once it's up she jumps it when 120-240 px
## ahead (over it or onto it). She must get past with no heart lost.
func _mole_pass(id: String, path: String, name: String) -> void:
	var fails := []
	var M = load("res://scenes/actors/enemies/mole.gd")
	for wait in [10, 80, 150]:
		var level = await _load(path)
		await _frames(80 + wait)
		var player = level.get_node("Player")
		var mole = level.get_node("Objects/" + name)
		var gs = root.get_node("GameState")
		gs.hearts = 3
		var home: float = mole._home_x
		var reach: float = mole.patrol_distance + 60.0
		await _place(player, Vector2(home - reach - 350.0, mole.global_position.y - 5.0))
		for i in 900:
			await physics_frame
			if player.global_position.x > home + reach + 150.0:
				break
			var go := true
			if is_instance_valid(mole) and not mole._squashed:
				var ahead: float = mole.global_position.x - player.global_position.x
				if mole.mode == M.Mode.WARN and ahead > 60.0 and ahead < 260.0:
					go = false   # it's about to pop up just ahead: wait for it
				elif mole.mode == M.Mode.UP and player.is_on_floor() and ahead > 120.0 and ahead < 240.0:
					Input.action_press("move_right")
					Input.action_press("jump")
					await _frames(22)
					Input.action_release("jump")
			if go:
				Input.action_press("move_right")
			else:
				Input.action_release("move_right")
		Input.action_release("move_right")
		await _frames(10)
		if gs.hearts < 3 or player.global_position.x < home + reach:   # hurt, or never got past it
			fails.append(wait)
		level.queue_free()
		await _frames(2)
	_check("%s: past %s (3 timings), no heart lost" % [id, name], fails.is_empty(), fails)

## World 4: start at the beginning of an ice stretch, run across it at full speed like a player
## (jumping a slime or penguin when it's 160-240 px ahead), let go at the ice's end and slide to a stop.
## She must stay up on the snow after it (not slide into a gap) with no heart lost.
func _ice_crossing(id: String, ice, player) -> void:
	var gs = root.get_node("GameState")
	gs.hearts = 3
	var start: float = ice.global_position.x
	var end: float = ice.global_position.x + ice.size.x
	await _place(player, Vector2(start + 30.0, ice.global_position.y - 5.0))   # (a pond may come right before it)
	Input.action_press("move_right")
	for i in 600:
		await physics_frame
		if player.global_position.x > end:
			break
		if player.is_on_floor():
			for e in root.get_tree().get_nodes_in_group("enemies"):
				var ahead: float = e.global_position.x - player.global_position.x
				if is_instance_valid(e) and ahead > 160.0 and ahead < 240.0 and absf(e.global_position.y - player.global_position.y) < 40.0:
					Input.action_press("jump")
					await _frames(22)
					Input.action_release("jump")
					break
	Input.action_release("move_right")
	for i in 240:
		await physics_frame
		if player.is_on_floor() and absf(player.velocity.x) < 1.0:
			break
	var ok: bool = player.is_on_floor() and absf(player.global_position.y - ice.global_position.y) < 6.0 and gs.hearts == 3
	_check("%s: across the ice at x %d at full speed, slid to a stop on the snow, no heart lost" % [id, int(start)], ok, [player.global_position, gs.hearts])

## World 5: the worst case on quicksand — a TIRED cat walks straight across it without jumping
## (jumping only over a creature 160-240 px ahead, like a player) and must reach firm sand with no heart lost.
func _quicksand_crossing(id: String, quick, player) -> void:
	var gs = root.get_node("GameState")
	gs.hearts = 3
	var swallowed := [0]
	var count := func(): swallowed[0] += 1
	root.get_node("Events").player_fell_in_water.connect(count)
	var start: float = quick.global_position.x
	var end: float = start + quick.size.x
	await _place(player, Vector2(start - 60.0, quick.global_position.y - 5.0))
	player.energy = 0.0   # tired: the slowest she can be
	var deepest := 0.0
	Input.action_press("move_right")
	for i in 60 * 12:
		await physics_frame
		deepest = maxf(deepest, player.sunk)
		if player.global_position.x > end + 40.0 or swallowed[0] > 0:
			break
		if player.is_on_floor():
			for e in root.get_tree().get_nodes_in_group("enemies"):
				var ahead: float = e.global_position.x - player.global_position.x
				if is_instance_valid(e) and ahead > 160.0 and ahead < 240.0 and absf(e.global_position.y - player.global_position.y) < 40.0:
					Input.action_press("jump")
					await _frames(22)
					Input.action_release("jump")
					break
	Input.action_release("move_right")
	root.get_node("Events").player_fell_in_water.disconnect(count)
	player.energy = 1.0
	var ok: bool = swallowed[0] == 0 and player.global_position.x > end and gs.hearts == 3
	_check("%s: across the quicksand at x %d walking, tired (deepest %d px), no heart lost" % [id, int(start), int(deepest)], ok, [player.global_position, swallowed[0], gs.hearts])

## World 5 quicksand fields: from the firm sand before the pool, hop onto each stepping pot in turn
## (steering to its middle), then onto the far side — never touching the quicksand, no heart lost.
func _pot_hop(id: String, pool, pots: Array, player) -> void:
	var gs = root.get_node("GameState")
	gs.hearts = 3
	pots.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	await _place(player, Vector2(pool.global_position.x - 100.0, pool.global_position.y - 5.0))
	var ok := true
	var touched := false
	for p in pots:
		await _hop_onto(player, p.global_position.x)
		touched = touched or player.on_quicksand
		ok = ok and player.is_on_floor() and absf(player.global_position.y - (p.global_position.y - 104.0)) < 6.0
	await _hop_onto(player, pool.global_position.x + pool.size.x + 100.0)
	touched = touched or player.on_quicksand
	ok = ok and not touched and player.global_position.x > pool.global_position.x + pool.size.x and gs.hearts == 3
	_check("%s: hopped %d pots across the quicksand at x %d, never touching it" % [id, pots.size(), int(pool.global_position.x)], ok, [player.global_position, touched, gs.hearts])

## Like a player under the icicles: run along the floor; when a shadow grows (or an icicle falls) just
## ahead, stop and wait until it has landed; if one starts right above her, keep running (she gets
## clear in time). Jump slimes and penguins like on the ice.
func _icicle_run(id: String, arch: Array, level) -> void:
	var gs = root.get_node("GameState")
	gs.hearts = 3
	var player = level.get_node("Player")
	var IC = load("res://scenes/objects/pinecone.gd")
	var icicles: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("pinecone.tscn"))
	await _place(player, Vector2(arch[0], arch[2] - 5.0))
	var waits := 0
	for i in 60 * 30:
		await physics_frame
		if player.global_position.x > arch[1]:
			break
		var hold := false
		for c in icicles:
			var ahead: float = c.global_position.x - player.global_position.x
			if ahead > 90.0 and ahead < 300.0 and (c.state == IC.State.WARNING or c.state == IC.State.FALLING):
				hold = true
		if hold:
			if Input.is_action_pressed("move_right"):
				waits += 1
			Input.action_release("move_right")
			continue
		Input.action_press("move_right")
		if player.is_on_floor():
			for e in root.get_tree().get_nodes_in_group("enemies"):
				var ahead: float = e.global_position.x - player.global_position.x
				if is_instance_valid(e) and ahead > 160.0 and ahead < 240.0 and absf(e.global_position.y - player.global_position.y) < 40.0:
					Input.action_press("jump")
					await _frames(22)
					Input.action_release("jump")
					break
	Input.action_release("move_right")
	var ok: bool = player.global_position.x > arch[1] and gs.hearts == 3
	var what := "icicles"
	if icicles.any(func(c): return c.look == "coconut" and c.global_position.x > arch[0] and c.global_position.x < arch[1]):
		what = "coconuts"
	elif icicles.any(func(c): return c.look == "cone" and c.global_position.x > arch[0] and c.global_position.x < arch[1]):
		what = "pinecones"
	elif icicles.any(func(c): return c.look == "rock" and c.global_position.x > arch[0] and c.global_position.x < arch[1]):
		what = "falling rocks"
	_check("%s: under the %s at x %d, watching the shadows (waited %d times), no heart lost" % [id, what, int(arch[0]), waits], ok, [player.global_position, gs.hearts])

## Like a player: from the shore, a jump onto each narrow ledge in turn (steering to its middle), then onto the far shore.
func _hop_crossing(id: String, ledges: Array, player) -> void:
	var gs = root.get_node("GameState")
	gs.hearts = 3
	ledges.sort_custom(func(a, b): return a.position.x < b.position.x)
	var shore_y: float = ledges[1].position.y if ledges.size() > 1 else ledges[0].position.y + 80.0
	await _place(player, Vector2(ledges[0].position.x - 200.0, shore_y - 40.0))
	await _frames(20)
	var ok := true
	for l in ledges:
		await _hop_onto(player, l.position.x + l.size.x * 0.5)
		ok = ok and player.is_on_floor() and absf(player.global_position.y - l.position.y) < 6.0 \
			and player.global_position.x > l.position.x and player.global_position.x < l.position.x + l.size.x
	await _hop(player)
	var last: Rect2 = ledges[-1]
	ok = ok and player.is_on_floor() and player.global_position.x > last.position.x + last.size.x + 60.0 and gs.hearts == 3
	_check("%s: %d narrow ledges across the river at x %d, no heart lost" % [id, ledges.size(), int(ledges[0].position.x)], ok, [player.global_position, gs.hearts])

## Like a player: from just before the first tile, hop from tile to tile without stopping (each one
## breaks half a second after she lands) and land on the far side: the shore, or the ledge at the
## top of a staircase.
func _crumble_crossing(id: String, chain: Array, player) -> void:
	var gs = root.get_node("GameState")
	gs.hearts = 3
	var first: Vector2 = chain[0]
	var last: Vector2 = chain[-1]
	var stairs := last.y < first.y - 50.0
	var floor_y: float = first.y + (170.0 if stairs else 0.0)   # the ground the first hop starts from
	await _place(player, Vector2(first.x - 290.0, floor_y - 40.0))
	await _frames(20)
	for i in chain.size() + 1:
		await _hop(player)
	var ok: bool = player.is_on_floor() and player.global_position.x > last.x + 150.0 and gs.hearts == 3 		and (not stairs or player.global_position.y < last.y)
	_check("%s: %d crumbling tiles (%s) at x %d, no heart lost" % [id, chain.size(), "steps" if stairs else "bridge", int(first.x)], ok, [player.global_position, gs.hearts])

func _water_crossing(level, id: String, water, objects: Array, player, gs) -> void:
	if true:
		var x0: float = water.global_position.x
		var x1: float = x0 + water.width
		objects = objects.filter(func(o): return is_instance_valid(o))   # (pickups she touched are gone)
		var planks: Array = objects.filter(func(o): return o.scene_file_path.ends_with("moving_platform.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
		var beams: Array = objects.filter(func(o): return o.scene_file_path.ends_with("moonbeam.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
		if not beams.is_empty():
			await _moonbeam_crossing(id, beams, player, gs)
			return
		var falls: Array = objects.filter(func(o): return o.scene_file_path.ends_with("falling_platform.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
		if not falls.is_empty():
			await _falling_crossing(id, falls, player, gs)
			return
		var boards: Array = objects.filter(func(o): return o.scene_file_path.ends_with("ghost_board.tscn") and o.global_position.x > x0 and o.global_position.x < x1)
		if not boards.is_empty():
			gs.hearts = 3
			await _place(player, Vector2(x0 - 80.0, 895.0))
			await _frames(20)
			var over := await _board_crossing(player, boards)
			_check("%s: %d ghost floorboards across the pit at x %d, no heart lost" % [id, boards.size(), int(x0)], over and gs.hearts == 3, [player.global_position, gs.hearts])
			return
		var lamps: Array = objects.filter(func(o): return o.scene_file_path.ends_with("chandelier.tscn") and o._home.x > x0 and o._home.x < x1)
		if not lamps.is_empty():
			await _chandelier_crossing(id, lamps, player, gs, x1)
			return
		if planks.is_empty():
			return
		planks.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
		var mv: Vector2 = planks[0].move_by
		var kind := "lift" if mv.x == 0.0 and planks.size() == 1 else ("bobbers" if mv.x == 0.0 else ("diagonal" if mv.y != 0.0 else "planks"))
		gs.hearts = 3
		var home: Vector2 = planks[0].global_position if planks[0].get_meta("home", null) == null else planks[0].get_meta("home")
		match kind:
			"planks", "bobbers":
				# Like a player: step on, hop along to the last plank, ride it to the shore end, jump off.
				await _ride(player, planks[0], home, home)
				for hop in planks.size() - 1:
					await _hop(player)
				var last_home: Vector2 = planks[-1].get_meta("home")
				for i in 900:
					if planks[-1].global_position.distance_to(last_home + mv) < 2.0:
						break
					await physics_frame
				Input.action_press("move_right")   # line up at the front of the plank, like a player
				for i in 40:
					if player.global_position.x > planks[-1].global_position.x + 70.0:
						break
					await physics_frame
				await _hop(player)
				var ok: bool = player.global_position.x > x1 and player.is_on_floor() and gs.hearts == 3
				_check("%s: %d %s across the river at x %d, no heart lost" % [id, planks.size(), "sliding planks" if kind == "planks" else "bobbing planks", int(x0)], ok, [player.global_position, gs.hearts])
			"lift", "diagonal":
				await _ride(player, planks[0], home, home + mv)
				Input.action_press("move_right")
				await _frames(45)
				Input.action_release("move_right")
				await _frames(10)
				var top: float = home.y + mv.y + 20.0
				var ok: bool = player.is_on_floor() and player.global_position.x > x1 and absf(player.global_position.y - top) < 25.0
				_check("%s: %s at x %d carries her up to the ledge" % [id, kind, int(x0)], ok, player.global_position)
func _mushroom_crossing(level, id: String, m, player) -> void:
	if true:
		var cliff = _cliff_after(level, m)
		if cliff == null:
			return   # a bonus mushroom (coins / yarn), not a way up
		await _place(player, m.global_position + Vector2(0, -200))
		Input.action_press("move_right")
		for i in 160:
			await physics_frame
			if player.is_on_floor() and i > 10:
				break
		Input.action_release("move_right")
		_check("%s: mushroom at x %d bounces her up the cliff" % [id, int(m.global_position.x)], player.is_on_floor() and absf(player.global_position.y - cliff.global_position.y) < 4.0, player.global_position)

## World 7: like a player, walk into the steam, float up until she's above the cliff's top, then steer
## right onto it.
func _steam_crossing(level, id: String, st, player) -> void:
	var cliff = _cliff_after(level, st)
	if cliff == null:
		return
	var gs = root.get_node("GameState")
	gs.hearts = 3
	await _place(player, st.global_position + Vector2(-120, -5))
	Input.action_press("move_right")
	for i in 30:
		await physics_frame
		if player.global_position.x >= st.global_position.x - 10.0:
			break
	Input.action_release("move_right")
	for i in 400:   # float up
		await physics_frame
		if player.global_position.y < cliff.global_position.y - 40.0:
			break
	Input.action_press("move_right")
	for i in 200:
		await physics_frame
		if player.is_on_floor() and player.global_position.x > cliff.global_position.x:
			break
	Input.action_release("move_right")
	_check("%s: steam vent at x %d lifts her up the cliff" % [id, int(st.global_position.x)], player.is_on_floor() and absf(player.global_position.y - cliff.global_position.y) < 4.0 and gs.hearts == 3, player.global_position)

## The higher ground right after a mushroom (it is a "mushroom cliff"), or null.
func _cliff_after(level, m):
	for b in level.get_node("Terrain").get_children():
		if b is GroundBlock and not b.one_way and b.global_position.x > m.global_position.x and b.global_position.x < m.global_position.x + 450.0 and b.global_position.y < m.global_position.y - 220.0:
			return b
	return null

## Wait until the plank is at `start`, step on, ride until it's at `end`.
func _ride(player, plank, start: Vector2, end: Vector2) -> void:
	for i in 900:
		if plank.global_position.distance_to(start) < 2.0:
			break
		await physics_frame
	await _place(player, plank.global_position + Vector2(0, -2))
	for i in 900:
		if plank.global_position.distance_to(end) < 2.0:
			break
		await physics_frame
	await _frames(3)

## World 6: hop along a row of moonbeams like a player who watches them: on the shore, wait until the
## first one has enough light left to cross the whole row; on a beam, until the next one is solid with
## at least 1 s of light left; jump onto its middle; last, onto the far shore. Never in the water, no heart lost.
func _moonbeam_crossing(id: String, beams: Array, player, gs) -> void:
	gs.hearts = 3
	beams.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var first = beams[0]
	await _place(player, Vector2(first.global_position.x - first.width * 0.5 - 200.0, first.global_position.y - 40.0))
	await _frames(20)
	var waits := 0
	var ok := true
	for m in beams:
		# from the shore, wait for enough light to cross the whole row; on a beam, just for the next one
		var need := minf(0.9 * beams.size() + 0.6, m.on_time + m.warn_time - 0.3) if m == first else 1.0
		for i in 600:
			if m.always_on or (m.state != m.State.GONE and m.on_time + m.warn_time - m._time >= need):
				break
			if i == 0:
				waits += 1
			await physics_frame
		await _hop_onto(player, m.global_position.x)
		ok = ok and player.is_on_floor() and absf(player.global_position.y - m.global_position.y) < 6.0
	await _hop(player)
	var last = beams[-1]
	ok = ok and player.is_on_floor() and player.global_position.x > last.global_position.x + last.width * 0.5 + 60.0 \
		and absf(player.global_position.y - last.global_position.y) < 6.0 and gs.hearts == 3
	_check("%s: %d moonbeams across the pond at x %d (waited %d times), no heart lost" % [id, beams.size(), int(first.global_position.x), waits], ok, [player.global_position, gs.hearts])

## Worlds 6+: a row of falling platforms: like a player, hop onto each one in turn without waiting
## (each drops 0.5 s after she lands), then onto the far shore. No heart lost.
func _falling_crossing(id: String, falls: Array, player, gs) -> void:
	gs.hearts = 3
	falls.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var first = falls[0]
	await _place(player, Vector2(first.global_position.x - first.width * 0.5 - 180.0, first.global_position.y - 40.0))
	await _frames(20)
	var ok := true
	for f in falls:
		await _hop_onto(player, f.global_position.x)
		ok = ok and player.is_on_floor() and absf(player.global_position.y - f.global_position.y) < 6.0
	await _hop(player)
	var last = falls[-1]
	ok = ok and player.is_on_floor() and player.global_position.x > last.global_position.x + last.width * 0.5 + 60.0 \
		and absf(player.global_position.y - last.global_position.y) < 6.0 and gs.hearts == 3
	_check("%s: %d falling platforms across the pond at x %d, no heart lost" % [id, falls.size(), int(first.global_position.x)], ok, [player.global_position, gs.hearts])

## World 10: a row of swinging chandeliers: like a player, wait at the edge (of the shore, or of the deck
## she's riding) until the next one swings close, then hop onto it, steering; last, onto the far shore.
func _chandelier_crossing(id: String, lamps: Array, player, gs, x1: float) -> void:
	gs.hearts = 3
	lamps.sort_custom(func(a, b): return a._home.x < b._home.x)
	var ok := true
	await _place(player, Vector2(lamps[0]._home.x - lamps[0].swing - 115.0 - 160.0, lamps[0]._home.y - 5.0))
	await _frames(10)
	for k in lamps.size() + 1:
		var on = lamps[k - 1] if k > 0 else null
		var to = lamps[k] if k < lamps.size() else null
		var shore: float = lamps[0]._home.x - lamps[0].swing - 115.0 - 60.0
		for i in 900:   # stand at the edge until the next one is close
			var stand: float = on.global_position.x + 80.0 if on else shore - 35.0
			var near: float = to.global_position.x - 115.0 if to else x1
			var here: float = on.global_position.x + 115.0 if on else shore
			if absf(player.global_position.x - stand) < 25.0 and near - here < 140.0 and player.is_on_floor():
				break
			_steer(player, stand)
			await physics_frame
		Input.action_press("jump")
		for i in 120:
			_steer(player, to.global_position.x if to else x1 + 90.0)
			await physics_frame
			if i == 25:
				Input.action_release("jump")
			if i > 6 and player.is_on_floor():
				break
		Input.action_release("jump")
		_steer(player, player.global_position.x)
		await _frames(2)
		ok = ok and player.is_on_floor() and (to == null or absf(player.global_position.x - to.global_position.x) < 135.0)
		if not ok:
			break
	ok = ok and player.global_position.x > x1 and gs.hearts == 3
	_check("%s: %d swinging chandeliers across the pit at x %d, no heart lost" % [id, lamps.size(), int(lamps[0]._home.x)], ok, [player.global_position, gs.hearts])

func _steer(player, x: float) -> void:
	var d: float = x - player.global_position.x
	if d > 18.0:
		Input.action_release("move_left")
		Input.action_press("move_right")
	elif d < -18.0:
		Input.action_release("move_right")
		Input.action_press("move_left")
	else:
		Input.action_release("move_right")
		Input.action_release("move_left")

## World 10: every magic mirror: jump into it, step out of its pair standing on the floor, no heart lost.
func _mirror_trips(data) -> void:
	var probe = await _load(data.scene_path)
	var names: Array = probe.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("magic_mirror.tscn")).map(func(o): return String(o.name))
	if names.is_empty():
		probe.queue_free()
		await _frames(2)
		return
	var gs = root.get_node("GameState")
	var player = probe.get_node("Player")
	await _frames(80)
	gs.hearts = 3
	for m_name in names:
		var m = probe.get_node("Objects/" + m_name)
		var to = m.partner()
		await _place(player, m.global_position + Vector2(0, -2))
		await _frames(60)
		Input.action_press("jump")
		await _frames(12)
		Input.action_release("jump")
		await _frames(60)
		_check("%s: the mirror at x %d takes her to its pair at x %d, no heart lost" % [data.id, int(m.global_position.x), int(to.global_position.x)],
			player.is_on_floor() and player.global_position.distance_to(to.global_position) < 30.0 and gs.hearts == 3, [player.global_position, gs.hearts])
	probe.queue_free()
	await _frames(2)

## World 10: ghost floorboards: like a player, wait until the next one is solid (with time left), hop onto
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

## A full jump to the right, steering like a player: let go of the arrow once she's above x.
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

## A full jump to the right; stop running as soon as she lands, like a player.
func _hop(player) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(25)
	Input.action_release("jump")
	for i in 90:
		await physics_frame
		if player.is_on_floor():
			break
	Input.action_release("move_right")
	await _frames(4)

func _load(path: String):
	var level = load(path).instantiate()
	var coins := 0
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("moving_platform.tscn"):
			o.set_meta("home", o.position)   # where each plank starts (levels sit at the origin)
		coins += int(o.scene_file_path.ends_with("coin.tscn"))
		if o.scene_file_path.ends_with("bump_crate.tscn"):   # World 3: coins inside crates count too
			coins += o.coins
	level.set_meta("coins", coins)
	root.add_child(level)
	await _frames(3)
	return level

func _place(player, at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	await _frames(4)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", name, str(got) if not ok else ""])

## World 10's spiders, shy ghosts and haunted books (its pumpkins and hoppers are "…slime" scenes):
## taken away with the other enemies where a bot checks something else.
func _haunts(o: Node) -> bool:
	return ["spider", "shy_ghost", "haunted_book"].has(o.scene_file_path.get_file().get_basename())

## World 10: past a shy ghost like a player, fresh and tired: run up to it (it hides), jump over it, run on
## to the end of its room (it follows), then turn and look at it: no heart lost. Any other ghosts on its
## floor stay and are jumped too; the other enemies have their own checks.
func _ghost_pass(id: String, path: String, name: String) -> void:
	var fails := []
	for tired in [false, true]:
		var level = await _load(path)
		await _frames(60)
		var player = level.get_node("Player")
		var g = level.get_node("Objects/" + name)
		var gs = root.get_node("GameState")
		gs.hearts = 3
		var goal: float = g.global_position.x + g.room_right - 60.0
		var start: float = g.global_position.x - minf(640.0, g.room_left + 100.0)
		for o in level.get_node("Objects").get_children():
			if (o.scene_file_path.ends_with("slime.tscn") or o.scene_file_path.ends_with("spider.tscn") or o.scene_file_path.ends_with("spikes.tscn")) \
					and o.global_position.x > start - 400.0 and o.global_position.x < goal + 500.0:
				o.queue_free()
		await _place(player, Vector2(start, g.global_position.y - 5.0))
		if tired:
			player.energy = 0.02
		var room: Array = level.get_tree().get_nodes_in_group("ghosts").filter(func(o): return absf(o.global_position.y - g.global_position.y) < 4.0)
		Input.action_press("move_right")
		for i in 900:
			await physics_frame
			var close: bool = room.any(func(o):
				var ahead: float = o.global_position.x + o._x - player.global_position.x
				return ahead > 0.0 and ahead < (175.0 if tired else 230.0))
			if player.is_on_floor() and close:
				Input.action_press("jump")
			elif player.velocity.y > 0.0:
				Input.action_release("jump")
			if player.global_position.x >= goal:
				break
		Input.action_release("move_right")
		Input.action_release("jump")
		await _frames(20)
		Input.action_press("move_left")   # turn round and look at it
		await _frames(3)
		Input.action_release("move_left")
		await _frames(120)
		if gs.hearts < 3 or player.global_position.x < goal - 120.0:
			fails.append(["tired" if tired else "fresh", gs.hearts, int(player.global_position.x), int(goal)])
		level.queue_free()
		await _frames(2)
	_check("%s: past %s, fresh and tired, no heart lost" % [id, name], fails.is_empty(), fails)

## World 10: past the haunted books of one floor like a player, fresh and tired: run on, jump over a flying
## one early (it comes at her), over a resting one later: no heart lost.
func _book_pass(id: String, path: String, name: String) -> void:
	var fails := []
	for tired in [false, true]:
		var level = await _load(path)
		await _frames(60)
		var player = level.get_node("Player")
		var first = level.get_node("Objects/" + name)
		var M = first.Mode
		var gs = root.get_node("GameState")
		gs.hearts = 3
		var y: float = first.global_position.y
		var books: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("haunted_book.tscn") \
				and absf(o.global_position.y - y) < 4.0 and o.global_position.x >= first.global_position.x - 1.0 and o.global_position.x < first.global_position.x + 2000.0)
		var goal: float = books[-1].global_position.x + 200.0
		await _place(player, Vector2(first.global_position.x - 860.0, y - 5.0))
		if tired:
			player.energy = 0.02
		Input.action_press("move_right")
		for i in 1200:
			await physics_frame
			var ahead := 9999.0
			var pick = null
			for o in books:
				if is_instance_valid(o) and o.mode != M.BONKED and o.mode != M.HOME:
					var d: float = o.global_position.x + o._at.x - player.global_position.x
					if d > -30.0 and d < ahead:
						ahead = d
						pick = o
			if player.is_on_floor() and ahead < (330.0 if pick and pick.mode == M.FLY else 200.0):
				Input.action_press("jump")
			elif player.velocity.y > 0.0:
				Input.action_release("jump")
			if player.global_position.x > goal or gs.hearts < 3:
				break
		Input.action_release("move_right")
		Input.action_release("jump")
		await _frames(5)
		if gs.hearts < 3 or player.global_position.x <= goal:
			fails.append(["tired" if tired else "fresh", gs.hearts, int(player.global_position.x), int(goal)])
		level.queue_free()
		await _frames(2)
	_check("%s: past the flying book(s) from %s, fresh and tired, no heart lost" % [id, name], fails.is_empty(), fails)
