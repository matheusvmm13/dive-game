extends GutTest

## The Web export ships no system fonts, so a glyph outside the bundled font
## (stars, lightning bolts, arrows...) shows up as a box in the browser. UI code
## therefore sticks to ASCII and draws icons as shapes.


func _gd_files(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(dir_path)
	for name in dir.get_files():
		if name.ends_with(".gd"):
			found.append("%s/%s" % [dir_path, name])
	for sub in dir.get_directories():
		found.append_array(_gd_files("%s/%s" % [dir_path, sub]))
	return found


func test_ui_code_uses_only_ascii_outside_comments():
	var files := _gd_files("res://scripts/ui")
	files.append_array(_gd_files("res://scripts/dev"))
	assert_true(files.size() > 15, "found the UI sources")
	for path in files:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var code := lines[i].split("#")[0]
			for j in code.length():
				if code.unicode_at(j) > 127:
					fail_test("%s:%d has non-ASCII '%s' (renders as a box on the Web)" % [path, i + 1, code[j]])
					break
