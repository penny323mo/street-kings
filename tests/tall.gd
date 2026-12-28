extends SceneTree
## A tablet is a third higher than a phone (CR-210): the pages use that height.
##   T1 what is on the page reaches 80 % of its height   T2 buttons and tiles do not lie on each other   T3 and stay on the page
##   T4 a phone is not touched: there nothing is spread
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func frames(n := 3) -> void: for i in n: await process_frame
func solid(c: Node) -> bool: return (c is Button or c is Badge or c is TraitTile or c is Swatch or c is FaceRow) and not c is HeroPad
func _go() -> void:
	SaveGame.path = "user://test_tall.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true; main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true
	for shape: Array in [[Vector2i(1280, 960), -1.0], [Vector2i(1558, 720), 54.0]]:
		root.size = shape[0]; Kit.side = shape[1]; await frames()
		for lang: String in Tx.LANGS:
			SaveGame.data.settings.lang = lang; main.apply_settings()
			for n: String in ["career"] + Screens.TALL:
				main.screens.go(n); await frames(); var a := main.screens.area(); var at := "%s %s %s" % [shape[0], lang, n]; var l: Array = main.screens.box.get_children().filter(solid); var low := 0.0
				var tall := a.size.y > 800.0; ok(tall == (shape[0].y > 800), "%s: the size of the page" % at, str(a))
				for i in l.size():
					var r := Rect2(l[i].position, l[i].size); low = maxf(low, r.end.y); ok(Rect2(Vector2.ZERO, main.screens.size).encloses(r), "T3 %s: on the page" % at, "%s %s" % [l[i].get_class(), r])
					for j in i: ok(not r.grow(-1.0).intersects(Rect2(l[j].position, l[j].size).grow(-1.0)), "T2 %s: clear of each other" % at, "%s %s" % [r, Rect2(l[j].position, l[j].size)])
				for c: Control in main.screens.box.get_children(): if c is Label and c.text != "": low = maxf(low, c.position.y + c.size.y)          # a line of text at the bottom is on the page as well
				if tall: ok(low >= main.screens.size.y * 0.80, "T1 %s: the height is used" % at, "%.0f of %.0f" % [low, main.screens.size.y])
				else: var was := l.map(func(c: Control) -> Vector2: return Vector2(c.position.y, c.size.y)); main.screens._spread(); ok(was == l.map(func(c: Control) -> Vector2: return Vector2(c.position.y, c.size.y)), "T4 %s: as it was" % at)
	print("tall: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
