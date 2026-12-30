extends SceneTree
## No script of ours may name its own class (class_name X … X inside the same file). Godot then keeps it
## until the very end, and closing the game crashes when such a script is built on another of ours
## (found 30 Dec 2026: PumpkinSlime -> HopperSlime -> Slime). Use the parent type or no type instead.
## Run: --headless --path . --script res://dev/m20_self_names_test.gd

func _initialize() -> void:
	var bad: Array[String] = []
	var seen := 0
	var dirs := ["res://scenes", "res://ui", "res://autoload", "res://data", "res://components"]
	var strings := RegEx.create_from_string("\"[^\"]*\"")
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for d in DirAccess.get_directories_at(dir):
			dirs.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			seen += 1
			var lines := FileAccess.get_file_as_string(dir + "/" + f).split("\n")
			var its_name := ""
			for l in lines:
				if l.begins_with("class_name "):
					its_name = l.split(" ", false)[1].strip_edges()
			if its_name == "":
				continue
			var word := RegEx.create_from_string("\\b" + its_name + "\\b")
			for i in lines.size():
				var code := strings.sub(lines[i], "", true).split("#")[0]
				if not code.begins_with("class_name ") and word.search(code):
					bad.append("%s/%s:%d" % [dir, f, i + 1])
	print("%s  no script names its own class  (%d scripts%s)" % ["PASS" if bad.is_empty() and seen > 50 else "FAIL", seen, "" if bad.is_empty() else ": " + ", ".join(bad)])
	print("RESULT: ", "ALL PASS" if bad.is_empty() and seen > 50 else "1 FAILED")
	quit(0 if bad.is_empty() and seen > 50 else 1)
