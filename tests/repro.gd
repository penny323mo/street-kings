extends SceneTree
## Runs a bundle again and proves it is the same match. With tick= and player= it also shows what that player's AI saw as options, and why it chose.
## godot --headless --path game -s ../tests/repro.gd -- file=/path/bundle.skb [tick=N player=P]   exit 1 when the result differs.
func _init() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var d := Replay.read(a.get("file", "")); if d.is_empty(): print("repro: not a bundle"); quit(1); return
	var r := Replay.from_bundle(d); var run := MatchRunner.new(); run.start_bundle(r); var bad := -1; var its := []; var at := int(a.get("tick", -1)); var who := int(a.get("player", 0))
	for p in run.sim.players: its.append(Intent.new())
	print("build ", d.build, "  seed ", r.setup.seed, "  ticks ", r.ticks)
	while run.sim.tick < d.at:
		var t := run.sim.tick; run.tick(); r.intents(t, its)
		for i in its.size(): if bad < 0 and not its[i].same(run.intents[i]): bad = t
		if t == at: print("tick %d\n  " % t + "\n  ".join(AIOverlay.lines(run, who)))
	var same: bool = run.sim.state_hash() == d.hash and bad < 0
	print("score ", run.sim.score, "  hash ", run.sim.state_hash(), " / ", d.hash, "  repro: ", "PASS" if same else "FAIL first different intent at tick %d" % bad); run.free(); quit(0 if same else 1)
