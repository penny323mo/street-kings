extends SceneTree
## REQ-NET-001: the whole state of a match can be written down as bytes, read back into new objects, and goes on exactly the same: 600 ticks, every one compared, from ten moments of three matches, the computer's thoughts included.
## godot --headless --path game -s ../tests/snapshot.gd
var objs: Array = []; var ids := {}; var dicts: Array = []; var same: Array = []; var back: Array = []
func pack(v: Variant) -> Variant:
	if v is Callable or v is Signal: return null
	if v is Array: return ["A"] + (v as Array).map(pack)
	if v is Dictionary:          # one that is held in two places stays one
		for i in same.size(): if is_same(same[i], v): return ["D", i]
		var at := same.size(); same.append(v); dicts.append(null); var d := []
		for k: Variant in v: d.append([k, pack(v[k])])
		dicts[at] = d; return ["D", at]
	if v is Object:
		if v == null: return null
		var id: int = v.get_instance_id()
		if not ids.has(id):
			ids[id] = objs.size(); objs.append(null); var at: int = ids[id]
			if v is RandomNumberGenerator: objs[at] = ["RNG", v.seed, v.state]
			else:
				var props := {}; for p: Dictionary in v.get_property_list(): if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE: props[p.name] = pack(v.get(p.name))
				objs[at] = [kinds.find(v.get_script()), props]; if objs[at][0] < 0: odd[str(v.get_script().resource_path)] = true
		return ["O", ids[id]]
	return ["V", v]
var kinds: Array = [MatchSim, PlayerSim, BallSolver, Intent, AIDirector, AIDirector.Mind, ScoreGate]; var odd := {}
func fresh(o: Array) -> Object: return RandomNumberGenerator.new() if o[0] is String else kinds[o[0]].new()
func unpack(v: Variant, made: Array) -> Variant:
	if v == null: return null
	if v[0] == "A": return v.slice(1).map(func(x: Variant) -> Variant: return unpack(x, made))
	if v[0] == "O": return made[v[1]]
	if v[0] == "D": return back[v[1]]
	return v[1]
func save(m: MatchSim, ai: AIDirector, its: Array) -> PackedByteArray:
	objs = []; ids = {}; dicts = []; same = []; var top: Variant = pack([m, ai, its]); return var_to_bytes([top, objs, dicts])
func load_(b: PackedByteArray) -> Array:
	var all_: Array = bytes_to_var(b); var made: Array = all_[1].map(fresh); back = all_[2].map(func(_d: Array) -> Dictionary: return {})
	for i in back.size(): for kv: Array in all_[2][i]: back[i][kv[0]] = unpack(kv[1], made)
	for i in made.size():
		var o: Array = all_[1][i]
		if o[0] is String: made[i].seed = o[1]; made[i].state = o[2]; continue
		for k: String in o[1]:
			var x: Variant = unpack(o[1][k], made); var old: Variant = made[i].get(k)
			if old is Array and x is Array: (old as Array).assign(x)          # keeps the type of the array
			else: made[i].set(k, x)
	return unpack(all_[0], made)
func state(m: MatchSim) -> int: return hash([m.tick, m.score, m.owner, m.bstate, m.clock, m.ball.pos, m.ball.vel, m.players.map(func(p: PlayerSim) -> Array: return [p.pos, p.vel, p.act, p.t, p.stamina, p.face])])
func _init() -> void:
	var bad := 0; var n := 0; var size := 0; var first := ""
	for sd in 3:
		var m := MatchSim.new(); var ai := AIDirector.new(); var L: Array = Roster.LIST; m.setup(L.slice(sd, sd + 3), L.slice(sd + 3, sd + 6), 70 + sd); ai.setup(m, [3, 3, 3, 3, 3, 3], 8 + sd); var its := []; for p in m.players: its.append(Intent.new())
		for at in 10:
			for i in 97: ai.think(m, its); m.step(its); m.events.clear()
			var b := save(m, ai, its); size = maxi(size, b.size()); var when := m.tick; var real := []; n += 1
			for i in 600: ai.think(m, its); m.step(its); m.events.clear(); real.append(state(m))
			var c := load_(b); var m2: MatchSim = c[0]; var ai2: AIDirector = c[1]; var its2: Array = c[2]
			for i in 600:
				ai2.think(m2, its2); m2.step(its2); m2.events.clear()
				if state(m2) != real[i]: bad += 1; if first == "": first = "(match %d, tick %d: parts after %d)" % [sd, when, i]
				if state(m2) != real[i]: break
	print("%s snapshot: %d moments, %d went on differently %s, largest %d bytes, unknown kinds %s" % ["PASS" if bad == 0 and odd.is_empty() else "FAIL", n, bad, first, size, odd.keys()]); quit(1 if bad or not odd.is_empty() else 0)
