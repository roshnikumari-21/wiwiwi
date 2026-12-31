extends SceneTree
## Writes the level data files + catalog. Run:
##   godot --headless --path . --script tools/make_level_data.gd
## Add a line to LEVELS when a new level scene exists.

const LEVELS := [
	# id, world, index, scene
	["w1_01", 1, 1, "res://scenes/levels/w1/level_w1_01.tscn"],
	["w1_02", 1, 2, "res://scenes/levels/w1/level_w1_02.tscn"],
	["w1_03", 1, 3, "res://scenes/levels/w1/level_w1_03.tscn"],
	["w1_04", 1, 4, "res://scenes/levels/w1/level_w1_04.tscn"],
	["w1_05", 1, 5, "res://scenes/levels/w1/level_w1_05.tscn"],
	["w1_06", 1, 6, "res://scenes/levels/w1/level_w1_06.tscn"],
	["w1_07", 1, 7, "res://scenes/levels/w1/level_w1_07.tscn"],
	["w1_08", 1, 8, "res://scenes/levels/w1/level_w1_08.tscn"],
	["w1_09", 1, 9, "res://scenes/levels/w1/level_w1_09.tscn"],
	["w1_10", 1, 10, "res://scenes/levels/w1/level_w1_10.tscn"],
	# World 2 "Sunset Town" (tools/levels/build_world2.py)
	["w2_01", 2, 1, "res://scenes/levels/w2/level_w2_01.tscn"],
	["w2_02", 2, 2, "res://scenes/levels/w2/level_w2_02.tscn"],
	["w2_03", 2, 3, "res://scenes/levels/w2/level_w2_03.tscn"],
	["w2_04", 2, 4, "res://scenes/levels/w2/level_w2_04.tscn"],
	["w2_05", 2, 5, "res://scenes/levels/w2/level_w2_05.tscn"],
	["w2_06", 2, 6, "res://scenes/levels/w2/level_w2_06.tscn"],
	["w2_07", 2, 7, "res://scenes/levels/w2/level_w2_07.tscn"],
	["w2_08", 2, 8, "res://scenes/levels/w2/level_w2_08.tscn"],
	["w2_09", 2, 9, "res://scenes/levels/w2/level_w2_09.tscn"],
	["w2_10", 2, 10, "res://scenes/levels/w2/level_w2_10.tscn"],
	# World 3 "Whispering Forest" (tools/levels/build_world3.py)
	["w3_01", 3, 1, "res://scenes/levels/w3/level_w3_01.tscn"],
	["w3_02", 3, 2, "res://scenes/levels/w3/level_w3_02.tscn"],
	["w3_03", 3, 3, "res://scenes/levels/w3/level_w3_03.tscn"],
	["w3_04", 3, 4, "res://scenes/levels/w3/level_w3_04.tscn"],
	["w3_05", 3, 5, "res://scenes/levels/w3/level_w3_05.tscn"],
	["w3_06", 3, 6, "res://scenes/levels/w3/level_w3_06.tscn"],
	["w3_07", 3, 7, "res://scenes/levels/w3/level_w3_07.tscn"],
	["w3_08", 3, 8, "res://scenes/levels/w3/level_w3_08.tscn"],
	["w3_09", 3, 9, "res://scenes/levels/w3/level_w3_09.tscn"],
	["w3_10", 3, 10, "res://scenes/levels/w3/level_w3_10.tscn"],
	# World 4 "Frosty Peaks" (tools/levels/build_world4.py) — added one level at a time
	["w4_01", 4, 1, "res://scenes/levels/w4/level_w4_01.tscn"],
	["w4_02", 4, 2, "res://scenes/levels/w4/level_w4_02.tscn"],
	["w4_03", 4, 3, "res://scenes/levels/w4/level_w4_03.tscn"],
	["w4_04", 4, 4, "res://scenes/levels/w4/level_w4_04.tscn"],
	["w4_05", 4, 5, "res://scenes/levels/w4/level_w4_05.tscn"],
	["w4_06", 4, 6, "res://scenes/levels/w4/level_w4_06.tscn"],
	["w4_07", 4, 7, "res://scenes/levels/w4/level_w4_07.tscn"],
	["w4_08", 4, 8, "res://scenes/levels/w4/level_w4_08.tscn"],
	["w4_09", 4, 9, "res://scenes/levels/w4/level_w4_09.tscn"],
	["w4_10", 4, 10, "res://scenes/levels/w4/level_w4_10.tscn"],
	["w5_01", 5, 1, "res://scenes/levels/w5/level_w5_01.tscn"],
	["w5_02", 5, 2, "res://scenes/levels/w5/level_w5_02.tscn"],
	["w5_03", 5, 3, "res://scenes/levels/w5/level_w5_03.tscn"],
	["w5_04", 5, 4, "res://scenes/levels/w5/level_w5_04.tscn"],
	["w5_05", 5, 5, "res://scenes/levels/w5/level_w5_05.tscn"],
	["w5_06", 5, 6, "res://scenes/levels/w5/level_w5_06.tscn"],
	["w5_07", 5, 7, "res://scenes/levels/w5/level_w5_07.tscn"],
	["w5_08", 5, 8, "res://scenes/levels/w5/level_w5_08.tscn"],
	["w5_09", 5, 9, "res://scenes/levels/w5/level_w5_09.tscn"],
	["w5_10", 5, 10, "res://scenes/levels/w5/level_w5_10.tscn"],
	# World 6 "Moonlight Night" (tools/levels/build_world6.py) — added one level at a time
	["w6_01", 6, 1, "res://scenes/levels/w6/level_w6_01.tscn"],
	["w6_02", 6, 2, "res://scenes/levels/w6/level_w6_02.tscn"],
	["w6_03", 6, 3, "res://scenes/levels/w6/level_w6_03.tscn"],
	["w6_04", 6, 4, "res://scenes/levels/w6/level_w6_04.tscn"],
	["w6_05", 6, 5, "res://scenes/levels/w6/level_w6_05.tscn"],
	["w6_06", 6, 6, "res://scenes/levels/w6/level_w6_06.tscn"],
	["w6_07", 6, 7, "res://scenes/levels/w6/level_w6_07.tscn"],
	["w6_08", 6, 8, "res://scenes/levels/w6/level_w6_08.tscn"],
	["w6_09", 6, 9, "res://scenes/levels/w6/level_w6_09.tscn"],
	["w6_10", 6, 10, "res://scenes/levels/w6/level_w6_10.tscn"],
	# World 7 "Ember Mountain" (tools/levels/build_world7.py) — added one level at a time
	["w7_01", 7, 1, "res://scenes/levels/w7/level_w7_01.tscn"],
	["w7_02", 7, 2, "res://scenes/levels/w7/level_w7_02.tscn"],
	["w7_03", 7, 3, "res://scenes/levels/w7/level_w7_03.tscn"],
	["w7_04", 7, 4, "res://scenes/levels/w7/level_w7_04.tscn"],
	["w7_05", 7, 5, "res://scenes/levels/w7/level_w7_05.tscn"],
	["w7_06", 7, 6, "res://scenes/levels/w7/level_w7_06.tscn"],
	["w7_07", 7, 7, "res://scenes/levels/w7/level_w7_07.tscn"],
	["w7_08", 7, 8, "res://scenes/levels/w7/level_w7_08.tscn"],
	["w7_09", 7, 9, "res://scenes/levels/w7/level_w7_09.tscn"],
	["w7_10", 7, 10, "res://scenes/levels/w7/level_w7_10.tscn"],
	# World 8 "Starry Space" (tools/levels/build_world8.py) — added one level at a time
	["w8_01", 8, 1, "res://scenes/levels/w8/level_w8_01.tscn"],
	["w8_02", 8, 2, "res://scenes/levels/w8/level_w8_02.tscn"],
	["w8_03", 8, 3, "res://scenes/levels/w8/level_w8_03.tscn"],
	["w8_04", 8, 4, "res://scenes/levels/w8/level_w8_04.tscn"],
	["w8_05", 8, 5, "res://scenes/levels/w8/level_w8_05.tscn"],
	["w8_06", 8, 6, "res://scenes/levels/w8/level_w8_06.tscn"],
	["w8_07", 8, 7, "res://scenes/levels/w8/level_w8_07.tscn"],
	["w8_08", 8, 8, "res://scenes/levels/w8/level_w8_08.tscn"],
	["w8_09", 8, 9, "res://scenes/levels/w8/level_w8_09.tscn"],
	["w8_10", 8, 10, "res://scenes/levels/w8/level_w8_10.tscn"],
	# World 9 "Coral Reef" (tools/levels/build_world9.py) — added one level at a time
	["w9_01", 9, 1, "res://scenes/levels/w9/level_w9_01.tscn"],
	["w9_02", 9, 2, "res://scenes/levels/w9/level_w9_02.tscn"],
	["w9_03", 9, 3, "res://scenes/levels/w9/level_w9_03.tscn"],
	["w9_04", 9, 4, "res://scenes/levels/w9/level_w9_04.tscn"],
	["w9_05", 9, 5, "res://scenes/levels/w9/level_w9_05.tscn"],
	["w9_06", 9, 6, "res://scenes/levels/w9/level_w9_06.tscn"],
	["w9_07", 9, 7, "res://scenes/levels/w9/level_w9_07.tscn"],
	["w9_08", 9, 8, "res://scenes/levels/w9/level_w9_08.tscn"],
	["w9_09", 9, 9, "res://scenes/levels/w9/level_w9_09.tscn"],
	["w9_10", 9, 10, "res://scenes/levels/w9/level_w9_10.tscn"],
	# World 10 "Spooky Manor" (tools/levels/build_world10.py) — added one level at a time
	["w10_01", 10, 1, "res://scenes/levels/w10/level_w10_01.tscn"],
	["w10_02", 10, 2, "res://scenes/levels/w10/level_w10_02.tscn"],
	["w10_03", 10, 3, "res://scenes/levels/w10/level_w10_03.tscn"],
	["w10_04", 10, 4, "res://scenes/levels/w10/level_w10_04.tscn"],
	["w10_05", 10, 5, "res://scenes/levels/w10/level_w10_05.tscn"],
	["w10_06", 10, 6, "res://scenes/levels/w10/level_w10_06.tscn"],
	["w10_07", 10, 7, "res://scenes/levels/w10/level_w10_07.tscn"],
	["w10_08", 10, 8, "res://scenes/levels/w10/level_w10_08.tscn"],
	["w10_09", 10, 9, "res://scenes/levels/w10/level_w10_09.tscn"],
	["w10_10", 10, 10, "res://scenes/levels/w10/level_w10_10.tscn"],
]

func _initialize() -> void:
	var catalog := LevelCatalog.new()
	for row in LEVELS:
		var data := LevelData.new()
		data.id = row[0]
		data.world = row[1]
		data.index = row[2]
		data.title_key = "LEVEL_%s_TITLE" % row[0].to_upper()
		data.scene_path = row[3]
		data.is_reunion = row[2] == 10
		var path := "res://data/levels/%s.tres" % row[0]
		ResourceSaver.save(data, path)
		catalog.levels.append(load(path))
	ResourceSaver.save(catalog, "res://data/levels/level_catalog.tres")
	print("catalog written with %d level(s)" % catalog.levels.size())
	quit()
