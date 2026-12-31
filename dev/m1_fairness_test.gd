extends SceneTree
## Fair-play check for every level in the catalog (see plan.md §3 "Fair-play rules"):
## after a gap there must be room to land, nothing harmful right before a take-off edge, and after
## jumping one hazard there is room to land before the next one on the same ground.
## Run: godot --headless --path . --script res://dev/m1_fairness_test.gd

const SPIKES_AFTER_LANDING := 450.0   # a full-speed jump travels ~395 px
const SPIKES_BEFORE_EDGE := 300.0
const SLIME_AFTER_LANDING := 300.0
const SLIME_BEFORE_EDGE := 200.0
const LOW_GRAVITY_LANDING := 1.6        # World 8: the after-landing room grows with the floatier, longer jumps
const BETWEEN_HAZARDS := 300.0         # safe ground between two hazards on the same surface (added 31 Oct 2026)

var _fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var catalog = root.get_node("GameState").catalog
	var scenes: Array = catalog.levels.map(func(d): return [d.id, d.scene_path])
	scenes.append(["forest_tools_demo", "res://dev/forest_tools_demo.tscn"])   # World 3's new pieces, before its levels exist
	scenes.append(["garden_demo", "res://dev/garden_demo.tscn"])   # World 10's new pieces, before its levels exist
	scenes.append(["manor_demo", "res://dev/manor_demo.tscn"])
	for row in scenes:
		var data := {"id": row[0]}
		var level = load(row[1]).instantiate()
		root.add_child(level)
		await physics_frame
		var problems := _audit(level)
		_check("%s: fair landings and take-offs" % data.id, problems.is_empty(), "\n    " + "\n    ".join(problems))
		var blocked := _path(level)
		_check("%s: every gap and cliff on the way is passable" % data.id, blocked.is_empty(), "\n    " + "\n    ".join(blocked))
		level.queue_free()
		await physics_frame
	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)

func _audit(level: Node) -> Array[String]:
	var problems: Array[String] = []
	var ground := []
	for b in level.get_node("Terrain").get_children():
		if b is GroundBlock and not b.one_way and b.size.x > 200.0:   # skip the thin end walls
			ground.append(b)
	var hazards := []   # [span, ground height, name]
	ground.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var gaps := []   # [take-off edge x, landing edge x]
	for i in ground.size() - 1:
		var near: float = ground[i].global_position.x + ground[i].size.x
		var far: float = ground[i + 1].global_position.x
		if far > near + 2.0:
			gaps.append([near, far])
	for obj in level.get_node("Objects").get_children():
		var span := Vector2.INF   # x from..to of the harmful area
		var after := 0.0
		var before := 0.0
		if obj.scene_file_path.ends_with("spikes.tscn"):
			var shape: CollisionShape2D = obj.get_node("Shape")
			var half: float = shape.shape.size.x * 0.5
			span = Vector2(shape.global_position.x - half, shape.global_position.x + half)
			after = SPIKES_AFTER_LANDING
			before = SPIKES_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("penguin.tscn"):   # World 4: its belly slide covers the whole path, fast
			span = Vector2(obj.global_position.x - obj.patrol_distance - 100.0, obj.global_position.x + obj.patrol_distance + 100.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("mole.tscn"):   # World 5: tunnels along its path, pops up anywhere on it
			span = Vector2(obj.global_position.x - obj.patrol_distance - 60.0, obj.global_position.x + obj.patrol_distance + 60.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif (obj.scene_file_path.ends_with("hedgehog.tscn") or obj.scene_file_path.ends_with("crystal_alien.tscn")):   # World 3: like a slime, but it can't be stomped
			span = Vector2(obj.global_position.x - obj.patrol_distance - 50.0, obj.global_position.x + obj.patrol_distance + 50.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("crusher.tscn"):   # a twist: where the block slams down
			span = Vector2(obj.global_position.x - 110.0, obj.global_position.x + 110.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("saucer.tscn"):   # World 8: its star blobs can fall anywhere along its path
			var home: float = obj._home.x if obj.is_inside_tree() else obj.position.x   # (it may have flown on a bit)
			span = Vector2(home - obj.patrol_range - 60.0, home + obj.patrol_range + 60.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
			if obj.above < 260.0:   # walking under it must be safe (only its blobs, which are warned, hurt)
				problems.append("%s at x %d flies only %d px up (min 260)" % [obj.name, int(obj.global_position.x), int(obj.above)])
		elif obj.scene_file_path.ends_with("black_hole.tscn"):   # World 8: where its pull is strongest
			span = Vector2(obj.global_position.x - 180.0, obj.global_position.x + 180.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
			if obj.above < 220.0:   # walking under it must be safe (only a jump near it is the risk)
				problems.append("%s at x %d floats only %d px up (min 220: walking under must be safe)" % [obj.name, int(obj.global_position.x), int(obj.above)])
		elif obj.scene_file_path.ends_with("fire_vent.tscn"):   # World 7: its fire column
			span = Vector2(obj.global_position.x - 70.0, obj.global_position.x + 70.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("pinecone.tscn"):   # World 3: where it lands
			span = Vector2(obj.global_position.x - 80.0, obj.global_position.x + 80.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("spider.tscn"):   # World 10: drops straight down on its thread
			span = Vector2(obj.global_position.x - 80.0, obj.global_position.x + 80.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
			if obj.rise < 320.0:   # asleep it must be out of her way
				problems.append("%s at x %d sleeps only %d px up (min 320)" % [obj.name, int(obj.global_position.x), int(obj.rise)])
			for b in level.get_node("Terrain").get_children():   # nothing in the way of its drop
				if b is GroundBlock and b.global_position.y < obj.global_position.y - 4.0 and b.global_position.y > obj.global_position.y - obj.rise - 60.0 \
						and b.global_position.x < obj.global_position.x + 90.0 and b.global_position.x + b.size.x > obj.global_position.x - 90.0:
					problems.append("%s at x %d drops through %s" % [obj.name, int(obj.global_position.x), b.name])
		elif obj.scene_file_path.ends_with("haunted_book.tscn"):   # World 10: its spot (its flight: below)
			span = Vector2(obj.global_position.x - 60.0, obj.global_position.x + 60.0)
			after = 840.0
			before = SLIME_BEFORE_EDGE
			if not ground.any(func(b): return absf(b.global_position.y - obj.global_position.y) < 4.0 \
					and b.global_position.x <= obj.global_position.x - obj.fly_left - 290.0 and b.global_position.x + b.size.x >= obj.global_position.x + (obj.fly_right + 290.0 if obj.fly_right > 200.0 else 0.0)):
				problems.append("%s at x %d: its flight must end 290 px before the ends of its floor" % [obj.name, int(obj.global_position.x)])
		elif obj.scene_file_path.ends_with("shy_ghost.tscn"):   # World 10: its spot; it follows her inside its room only
			span = Vector2(obj.global_position.x - 60.0, obj.global_position.x + 60.0)
			after = 540.0
			before = SLIME_BEFORE_EDGE
			if obj.speed > 260.0:
				problems.append("%s at x %d floats %d px/s (max 260: a tired cat walks 338)" % [obj.name, int(obj.global_position.x), int(obj.speed)])
			if not ground.any(func(b): return absf(b.global_position.y - obj.global_position.y) < 4.0 \
					and b.global_position.x <= obj.global_position.x - obj.room_left - 200.0 and b.global_position.x + b.size.x >= obj.global_position.x + obj.room_right + 200.0):
				problems.append("%s at x %d: its room must end 200 px before the ends of its floor" % [obj.name, int(obj.global_position.x)])
		elif obj.scene_file_path.ends_with("pumpkin_slime.tscn"):   # World 10: hops, and splits in two when squashed
			var hops: float = obj.patrol_distance + obj.hop_length + 60.0
			span = Vector2(obj.global_position.x - hops, obj.global_position.x + hops)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
			if not ground.any(func(b): return absf(b.global_position.y - obj.global_position.y) < 4.0 \
					and b.global_position.x <= obj.global_position.x - 500.0 and b.global_position.x + b.size.x >= obj.global_position.x + 500.0):
				problems.append("%s at x %d has less than 500 px of flat floor each side for its two halves" % [obj.name, int(obj.global_position.x)])
		elif obj.scene_file_path.ends_with("hopper_slime.tscn"):   # World 2: can hop hop_length past its path
			var reach: float = obj.patrol_distance + obj.hop_length + 50.0
			span = Vector2(obj.global_position.x - reach, obj.global_position.x + reach)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		elif obj.scene_file_path.ends_with("slime.tscn"):
			span = Vector2(obj.global_position.x - obj.patrol_distance - 50.0, obj.global_position.x + obj.patrol_distance + 50.0)
			after = SLIME_AFTER_LANDING
			before = SLIME_BEFORE_EDGE
		else:
			continue
		if obj.scene_file_path.ends_with("pinecone.tscn"):   # never above a walkway/ledge: its shadow is on the floor
			# (World 4's icicles hang UNDER a walkway: the walkway is above where it hangs, so that's fine)
			for b in level.get_node("Terrain").get_children():
				if b is GroundBlock and b.one_way and b.global_position.y < obj.global_position.y and b.global_position.y > obj.global_position.y - obj.height and b.global_position.x - 100.0 < obj.global_position.x and obj.global_position.x < b.global_position.x + b.size.x + 100.0:
					problems.append("%s at x %d hangs over the ledge %s" % [obj.name, int(obj.global_position.x), b.name])
		if level.gravity < 1.0:   # World 8 low gravity: jumps carry ~700 px (not ~395), so landings need more room
			after *= LOW_GRAVITY_LANDING
		hazards.append([span, obj.global_position.y + (obj.above if obj.scene_file_path.ends_with("black_hole.tscn") or obj.scene_file_path.ends_with("saucer.tscn") else 0.0), obj.name])
		for g in gaps:
			if span.x < g[1] + after and span.y > g[1]:
				problems.append("%s at x %d is %d px after the landing at %d (needs %d)" % [obj.name, int(obj.global_position.x), int(span.x - g[1]), int(g[1]), int(after)])
			if span.x < g[0] and span.y > g[0] - before:
				problems.append("%s at x %d is %d px before the take-off edge at %d (needs %d)" % [obj.name, int(obj.global_position.x), int(g[0] - span.y), int(g[0]), int(before)])
	# Slippery ice (World 4): she slides ~200 px to a stop, so ice must end on at least 300 px of snow
	# before the next gap, and spikes never sit on ice.
	for i in ground.size():
		var b = ground[i]
		if b.theme != "ice":
			continue
		var stop := 0.0
		for j in range(i + 1, ground.size()):
			var n = ground[j]
			if n.global_position.x > ground[j - 1].global_position.x + ground[j - 1].size.x + 2.0:
				break   # a gap
			if n.theme == "ice":
				continue
			stop += n.size.x
			break
		if stop < 300.0 and i < ground.size() - 1:
			problems.append("ice %s ends with only %d px of snow before a gap (needs 300)" % [b.name, int(stop)])
		for obj in level.get_node("Objects").get_children():
			if obj.scene_file_path.ends_with("spikes.tscn") and obj.global_position.x > b.global_position.x - 40.0 					and obj.global_position.x < b.global_position.x + b.size.x + 40.0 and absf(obj.global_position.y - b.global_position.y) < 5.0:
				problems.append("spikes %s sit on ice %s" % [obj.name, b.name])
	# Quicksand (World 5): even a tired cat walking straight across must never go under, so a stretch
	# is at most 800 px long (tired, on quicksand she sinks ~71 px of 100 crossing that), and spikes
	# never sit on it.
	for b in ground:
		if b.theme != "quicksand":
			continue
		if b.size.x > 800.0:
			problems.append("quicksand %s is %d px long (max 800: a tired cat walking across would go under)" % [b.name, int(b.size.x)])
		for obj in level.get_node("Objects").get_children():
			if obj.scene_file_path.ends_with("spikes.tscn") and obj.global_position.x > b.global_position.x - 40.0 \
					and obj.global_position.x < b.global_position.x + b.size.x + 40.0 and absf(obj.global_position.y - b.global_position.y) < 5.0:
				problems.append("spikes %s sit on quicksand %s" % [obj.name, b.name])
	hazards.sort_custom(func(a, b): return a[0].x < b[0].x)
	for obj in level.get_node("Objects").get_children():   # a guardian: a flag just before its arena, and nothing else dangerous in it
		if obj.scene_file_path.ends_with("guardian.tscn"):
			var gate: float = obj.global_position.x - obj.arena * 0.5
			if not level.get_node("Objects").get_children().any(func(o): return o.scene_file_path.ends_with("checkpoint.tscn") and o.global_position.x < gate and o.global_position.x > gate - 1600.0):
				problems.append("%s at x %d has no flag in the 1600 px before its arena" % [obj.name, int(obj.global_position.x)])
			for hz in hazards:
				if hz[0].y > gate and hz[0].x < gate + obj.arena:
					problems.append("%s is inside the arena of %s" % [hz[2], obj.name])
	for obj in level.get_node("Objects").get_children():   # the giant ghost chase: a flag just before, nothing in it that makes her wait
		if obj.scene_file_path.ends_with("giant_ghost.tscn"):
			var from: float = obj.global_position.x
			if obj.speed > 430.0:
				problems.append("%s is too fast (%d)" % [obj.name, int(obj.speed)])
			if not level.get_node("Objects").get_children().any(func(o): return o.scene_file_path.ends_with("checkpoint.tscn") and o.global_position.x < from and o.global_position.x > from - 900.0):
				problems.append("%s at x %d has no flag in the 900 px before it" % [obj.name, int(from)])
			for o in level.get_node("Objects").get_children():
				var kind: String = o.scene_file_path.get_file().get_basename()
				if kind in ["chandelier", "ghost_board", "crusher", "switch_gate", "gate", "shy_ghost", "haunted_book", "spider", "conveyor", "moving_platform", "magic_mirror", "checkpoint", "guardian", "spikes"] \
						and o.global_position.x > from and o.global_position.x < from + obj.width:
					problems.append("%s at x %d is inside the ghost chase (she'd have to wait, or can't pass it tired)" % [o.name, int(o.global_position.x)])
	for obj in level.get_node("Objects").get_children():   # magic mirrors: in pairs, on a floor, nothing harmful where she steps out
		if obj.scene_file_path.ends_with("magic_mirror.tscn"):
			var same: Array = level.get_tree().get_nodes_in_group("magic_mirrors").filter(func(m): return m.link == obj.link and level.is_ancestor_of(m))
			if same.size() != 2:
				problems.append("%s: %d mirrors with link %d (needs 2)" % [obj.name, same.size(), obj.link])
			if not level.get_node("Terrain").get_children().any(func(b): return b is GroundBlock and absf(b.global_position.y - obj.global_position.y) < 2.0 \
					and b.global_position.x < obj.global_position.x - 100.0 and b.global_position.x + b.size.x > obj.global_position.x + 100.0):
				problems.append("%s at x %d doesn't stand on a floor (100 px each side)" % [obj.name, int(obj.global_position.x)])
			for hz in hazards:
				if absf(hz[1] - obj.global_position.y) < 5.0 and hz[0].y > obj.global_position.x - 250.0 and hz[0].x < obj.global_position.x + 250.0:
					problems.append("%s is within 250 px of the mirror %s at x %d" % [hz[2], obj.name, int(obj.global_position.x)])
	for obj in level.get_node("Objects").get_children():   # a flying book: nothing else to dodge along its flight
		if obj.scene_file_path.ends_with("haunted_book.tscn"):
			for hz in hazards:
				if not String(hz[2]).begins_with("Book") and absf(hz[1] - obj.global_position.y) < 5.0 \
						and hz[0].y > obj.global_position.x - obj.fly_left and hz[0].x < obj.global_position.x + obj.fly_right:
					problems.append("%s stands in the flight of %s at x %d" % [hz[2], obj.name, int(obj.global_position.x)])
	for i in hazards.size() - 1:
		for j in range(i + 1, hazards.size()):
			var a = hazards[i]
			var b = hazards[j]
			if absf(a[1] - b[1]) > 5.0:   # different heights: not the same stretch of ground
				continue
			if (String(a[2]).begins_with("Vent") or String(a[2]).begins_with("Crusher")) and (String(b[2]).begins_with("Vent") or String(b[2]).begins_with("Crusher")):
				break   # a row of fire vents goes off one after another: it's timed, not jumped
			if String(a[2]).begins_with("Saucer") or String(b[2]).begins_with("Saucer") or String(a[2]).begins_with("Hole") or String(b[2]).begins_with("Hole"):
				continue   # World 8: saucers and black holes are overhead — walked under, never jumped over

			var room: float = b[0].x - a[0].y
			if room < BETWEEN_HAZARDS:
				problems.append("%s and %s have only %d px between them (needs %d)" % [a[2], b[2], int(room), int(BETWEEN_HAZARDS)])
			break   # only the next hazard on the same height matters
	return problems

## Walks the ground from start to end: each gap or rise must be jumpable, or have a plank, a lift,
## a mushroom or crumbling tiles (World 2) that get the cat across or up. (Numbers from player.gd: jump ~300 up / ~395 across;
## a tired cat still clears 300 px; a mushroom's small bounce lifts ~480 px above its cap.)
func _path(level: Node) -> Array[String]:
	var problems: Array[String] = []
	var ground := []
	for b in level.get_node("Terrain").get_children():
		if b is GroundBlock and not b.one_way and b.size.x > 200.0:
			ground.append(b)
	ground.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var planks := []
	var mushrooms := []
	var tiles := []   # World 2 crumbling roof tiles
	var beams := []   # World 6 moonbeams
	var steams := []  # World 7 steam vents
	var rings := []   # World 8 boost rings
	var swims := []   # World 9 swim zones (reef basins of sea water)
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("swim_zone.tscn"):
			swims.append(o)
	var low: bool = level.gravity < 1.0   # World 8 low gravity: a full jump ~484 up / ~700 across
	var max_gap := 560.0 if low else 300.0
	var max_rise := 400.0 if low else 220.0
	var lamps := []   # World 10 chandeliers
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("chandelier.tscn"):
			lamps.append(o)
	lamps.sort_custom(func(p, q): return p._home.x < q._home.x)
	for o in level.get_node("Objects").get_children():
		if o.scene_file_path.ends_with("boost_ring.tscn"):
			rings.append(o)
		if o.scene_file_path.ends_with("crumble_tile.tscn"):
			tiles.append(o)
		elif o.scene_file_path.ends_with("moving_platform.tscn"):
			planks.append(o)
		elif o.scene_file_path.ends_with("mushroom.tscn"):
			mushrooms.append(o)
		elif o.scene_file_path.ends_with("moonbeam.tscn") or o.scene_file_path.ends_with("falling_platform.tscn") or o.scene_file_path.ends_with("ghost_board.tscn"):
			beams.append(o)   # (falling platforms: a row level with the shore, like moonbeams)
		elif o.scene_file_path.ends_with("steam_vent.tscn"):
			steams.append(o)
	beams.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	for i in ground.size() - 1:
		var a = ground[i]
		var b = ground[i + 1]
		var edge: float = a.global_position.x + a.size.x
		var gap: float = b.global_position.x - edge
		var rise: float = a.global_position.y - b.global_position.y   # > 0: the next ground is higher
		if gap <= max_gap and rise <= max_rise:
			continue
		var helped := false
		for p in planks:
			var px: float = p.global_position.x
			if px > edge - 200.0 and px < b.global_position.x + 200.0 and (rise <= 0.0 or -p.move_by.y >= rise):
				helped = true
		for m in mushrooms:
			var mx: float = m.global_position.x
			if mx > edge - 450.0 and mx < edge and absf(m.global_position.y - a.global_position.y) < 2.0 and rise <= 440.0 and gap <= 120.0:
				helped = true
		# Crumbling tiles: a bridge over the gap, or a staircase whose top tile is a hop below the cliff.
		for t in tiles:
			var tx: float = t.global_position.x
			if gap > 300.0 and tx > edge and tx < b.global_position.x and rise <= 0.0:
				helped = true
			if rise > 220.0 and tx > edge - 500.0 and tx < b.global_position.x and b.global_position.y > t.global_position.y - 220.0:
				helped = true
		# Moonbeams (World 6): a row (or staircase) of them, every hop (shore, beams, shore) <= 300 px.
		var row: Array = beams.filter(func(m): return m.global_position.x > edge and m.global_position.x < b.global_position.x)
		if not row.is_empty() and rise <= 0.0:
			# (a staircase of them: each one at most 160 px above the one before, so every hop is a plain jump)
			var from := edge
			var from_y: float = a.global_position.y
			var hops_ok := true
			for m in row:
				hops_ok = hops_ok and m.global_position.x - m.width * 0.5 - from <= 300.0 and from_y - m.global_position.y <= 160.0
				from = m.global_position.x + m.width * 0.5
				from_y = m.global_position.y
			for k in range(1, row.size()):   # World 10's ghost floorboards: neighbours take turns and share >= 0.4 s
				if row[k].scene_file_path.ends_with("ghost_board.tscn"):
					hops_ok = hops_ok and row[k].team != row[k - 1].team and row[k].cycle() == row[k - 1].cycle() \
						and row[k].on_time - row[k].cycle() * 0.5 >= 0.4 and row[k].warn_time >= 0.6
			helped = hops_ok and b.global_position.x - from <= 300.0 and from_y - b.global_position.y <= 160.0
		# Chandeliers (World 10): shore, lamps, shore: each hop at most 130 px when they swing close, and
		# neighbours swing against each other at the same pace, so that they do meet.
		var hung: Array = lamps.filter(func(c): return c._home.x > edge and c._home.x < b.global_position.x)
		if not hung.is_empty() and absf(rise) < 2.0:
			var from := edge
			var meet := true
			for k in hung.size():
				meet = meet and hung[k]._home.x - hung[k].swing - hung[k].DECK * 0.5 - from <= 130.0
				if k > 0:
					meet = meet and hung[k].period == hung[k - 1].period and absf(fposmod(hung[k].phase - hung[k - 1].phase, 1.0) - 0.5) < 0.01
				from = hung[k]._home.x + hung[k].swing + hung[k].DECK * 0.5
			helped = meet and b.global_position.x - from <= 130.0
		# A magic mirror (World 10) on this ground whose other mirror stands on top of the cliff, straight
		# away or by way of a shelf with a mirror of its own (the mirror towers).
		if gap < 5.0:
			var all_mirrors: Array = level.get_node("Objects").get_children().filter(func(o): return o.scene_file_path.ends_with("magic_mirror.tscn"))
			var reach: Array = all_mirrors.filter(func(m): return _stands_on(m, a))
			var k := 0
			while k < reach.size():   # (grows while we walk along it)
				var other = reach[k].partner()
				k += 1
				if other == null:
					continue
				if _stands_on(other, b):
					helped = true
				for shelf in level.get_node("Terrain").get_children():
					if shelf is GroundBlock and shelf.one_way and _stands_on(other, shelf):
						for m in all_mirrors:
							if not reach.has(m) and _stands_on(m, shelf):
								reach.append(m)
		# A steam vent (World 7) just before a cliff: she floats up to its top and steers onto the cliff.
		for st in steams:
			var sx: float = st.global_position.x
			if sx > edge - 450.0 and sx < edge and absf(st.global_position.y - a.global_position.y) < 2.0 and gap <= 120.0 and rise <= st.height - 80.0:
				helped = true
		# Swimming (World 9): inside a reef basin she swims anywhere, so any drop or rise there is fine,
		# as long as the ground she climbs out onto is a jump above the water's surface.
		for z in swims:
			var zx: float = z.global_position.x
			if edge >= zx - 5.0 and edge <= zx + z.width + 5.0 and b.global_position.x <= zx + z.width + 5.0 \
					and b.global_position.y >= z.global_position.y - 220.0:
				helped = true
			# a deck too high to leap over (9-7): fine if there's a passage of 240 px or more to swim under it
			elif edge >= zx - 5.0 and b.global_position.x + b.size.x <= zx + z.width + 5.0:
				for under in ground:
					if under != b and under.global_position.x <= b.global_position.x + 1.0 and under.global_position.x + under.size.x >= b.global_position.x + b.size.x - 1.0 \
							and under.global_position.y - (b.global_position.y + b.size.y) >= 240.0:
						helped = true
		# Boost rings (World 8): the first one a jump above the edge, each aiming at the next, the last
		# sending her over the far ground with plenty of it left to land and stop on.
		for r0 in rings:
			var rx: float = r0.global_position.x
			var up: float = a.global_position.y - r0.global_position.y
			if rx < edge - 250.0 or rx > edge + 50.0 or up < 150.0 or up > 330.0:
				continue
			var r = r0
			var p: Vector2 = r0.global_position + r0.target
			for k in 8:
				var nxt = null
				for o in rings:
					if o != r and o.global_position.distance_to(p) < 60.0:
						nxt = o
				if nxt == null:
					break
				r = nxt
				p = r.global_position + r.target
			if p.x >= b.global_position.x + 50.0 and p.x <= b.global_position.x + b.size.x - 700.0 \
					and p.y < b.global_position.y - 40.0 and p.y > b.global_position.y - 520.0:
				helped = true
		# Ledge hops (World 4): narrow ledges across a wide river.
		for ledge in level.get_node("Terrain").get_children():
			if ledge is GroundBlock and ledge.one_way and String(ledge.name).begins_with("Hop") and rise <= 0.0 \
					and ledge.global_position.x > edge and ledge.global_position.x < b.global_position.x:
				helped = true
		# A tree climb (World 3): ledges zigzag up in front of the cliff; the top one is a short hop below it.
		for ledge in level.get_node("Terrain").get_children():
			if ledge is GroundBlock and ledge.one_way and String(ledge.name).begins_with("Climb"):
				var lx: float = ledge.global_position.x + ledge.size.x
				if lx > b.global_position.x - 200.0 and lx <= b.global_position.x + 2.0 and ledge.global_position.y - b.global_position.y <= 200.0 and ledge.global_position.y > b.global_position.y:
					helped = true
		if not helped:
			problems.append("at x %d: gap %d px, rise %d px, nothing to get across" % [int(edge), int(gap), int(rise)])
	# Air (World 9): a tired swimmer (her slow speed) must reach air — the far shore or a bubble — before
	# her helmet runs out: at most 3,000 px of water between air sources (bubbles and bubble streams).
	for z in swims:
		var stops := [z.global_position.x, z.global_position.x + z.width]
		for o in level.get_node("Objects").get_children():
			if (o.scene_file_path.ends_with("air_bubble.tscn") or o.scene_file_path.ends_with("bubble_stream.tscn")) and o.global_position.x > stops[0] and o.global_position.x < stops[1]:
				stops.append(o.global_position.x)
		stops.sort()
		for i in stops.size() - 1:
			if stops[i + 1] - stops[i] > 3000.0:
				problems.append("%s at x %d: %d px of water without air (max 3000)" % [z.name, int(stops[i]), int(stops[i + 1] - stops[i])])
	return problems

func _check(name: String, ok: bool, got) -> void:
	if not ok:
		_fails += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else str(got)])

func _stands_on(o: Node2D, block: Node2D) -> bool:
	return absf(o.global_position.y - block.global_position.y) < 2.0 and o.global_position.x > block.global_position.x \
			and o.global_position.x < block.global_position.x + block.size.x
