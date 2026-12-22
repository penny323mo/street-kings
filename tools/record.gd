extends SceneTree
## Records the real game: menus, then one whole 3v3 match and its results. Player one is steered by a second AI through the same Intent as a finger or a key; nothing is staged.
## godot --path game --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s ../tools/record.gd -- [me=lok] [court=macau] [seed=7]
var main: Main; var f := 0; var a := {"me": "lok", "court": "macau", "seed": "7"}; var pilot := AIDirector.new(); var its: Array = []; var ended := 0
func _initialize() -> void:
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	SaveGame.path = "user://record.json"; main = Main.new(); root.add_child.call_deferred(main)
func _process(_d: float) -> bool:
	f += 1
	match f:
		150: main.screens.go("menu")
		290: main.screens.who = a.me; main.screens.go("chars")
		470: _match()
	if f > 500 and main.screens.current == "results": ended += 1
	if ended > 420 or f > 60 * 60 * 6: quit()
	return false
func _match() -> void:
	var home: Array = [a.me]; var away := []
	for g: Array in [["lok", "mika"], ["imani", "rocco"], ["bao", "chiu"]]:
		if a.me in g: away.append(g[1 - g.find(a.me)])
		else: home.append(g[0]); away.append(g[1])
	main.start_match({"kind": "quick", "home": home, "away": away, "level": 2, "mate_level": 3, "time": 180, "target": 11, "court": a.court, "seed": int(a.seed)})
	var m := main.run.sim; pilot.setup(m, [4, 4, 4, 4, 4, 4], 99); for p in m.players: its.append(Intent.new())
	main.run.human_input = func(it: Intent) -> void: pilot.think(m, its); it.copy_from(its[0])
