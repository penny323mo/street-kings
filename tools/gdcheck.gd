extends SceneTree
## Compiles every script named in a list, in one Godot. Called by gdcheck.sh, which looks for the errors in what is printed.
##   godot --headless --path game -s ../tools/gdcheck.gd -- /path/to/list
func _initialize() -> void:
	var bad := 0; var n := 0
	for path in FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).split("\n", false):
		n += 1; var s: Variant = ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_REUSE)
		if not s is GDScript or not (s as GDScript).can_instantiate() and not (s as GDScript).is_abstract(): bad += 1; print("gdcheck: cannot be used: ", path)
	print("gdcheck: %d scripts read, %d bad" % [n, bad]); quit(1 if bad else 0)
