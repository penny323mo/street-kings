extends SceneTree
## CR-181: a shot that dances on the ring and comes out: the crowd groans and half rises, once, and only then.
##   godot --headless --path game -s ../tests/so_close.gd
class Ear extends Sound:
	var heard: Array = []
	func play(n: String, vol := 1.0, pitch := 1.0) -> void: heard.append([n, vol, pitch])
var checks := 0
var bad := 0
func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes: bad += 1; print("FAIL ", what)
func _initialize() -> void: _go.call_deferred()
const SHOT := {"type": "SHOT", "who": 1, "tc": 1, "kind": 0}
const RIM := {"type": "RIM", "who": -1, "v": 2.0}
const FLOOR := {"type": "BOUNCE", "who": -1, "v": 3.0}
const TAKEN := {"type": "GAIN", "who": 4, "change": true}
const IN := {"type": "BASKET", "who": 1, "pts": 2, "team": 0, "swish": false, "kind": 0, "three": false}
func groans(l: Array) -> int:
	var c := SoClose.new(); var n := 0
	for e: Dictionary in l: n += int(c.hear(e))
	return n
func _go() -> void:
	ok(groans([SHOT, RIM, RIM, TAKEN]) == 1 and groans([SHOT, RIM, RIM, FLOOR, TAKEN, FLOOR]) == 1, "C1 twice on the iron and out: once"); ok(groans([SHOT, RIM, TAKEN]) == 0 and groans([SHOT, FLOOR]) == 0, "C1 a plain miss is none")
	ok(groans([SHOT, RIM, RIM, IN, FLOOR, TAKEN]) == 0, "C2 it is in"); ok(groans([RIM, RIM, FLOOR]) == 0 and groans([SHOT, IN, RIM, RIM, FLOOR]) == 0, "C2 no shot is on its way"); ok(groans([SHOT, RIM, SHOT, RIM, TAKEN]) == 0, "C2 a tip begins anew"); ok(groans([SHOT, RIM, RIM, {"type": "GOALTEND"}, FLOOR]) == 0, "C2 a goaltend counts")
	var c := SoClose.new(); for e: Dictionary in [SHOT, RIM, RIM]: c.hear(e)
	ok(c.lucky(IN) and not SoClose.new().lucky(IN), "C3 it danced, and it is in")
	var ear := Ear.new(); root.add_child(ear); await process_frame; var stage := Stage.new(); var ids := Roster.LIST; var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(ids.slice(0, 3), ids.slice(3, 6), [2, 2, 2, 2, 2, 2], 5); ear.run = run
	for l: Array in [[SHOT, RIM, RIM, TAKEN], [SHOT, RIM, TAKEN]]:
		ear.heard.clear(); stage.beat = 0.0; for e: Dictionary in l: ear._on(e); stage.event(e)
		var far := l.size() == 4; var o := ear.heard.filter(func(h: Array) -> bool: return h[0] == "ooh"); ok(o.size() == int(far) and (not far or o[0][2] < 0.95), "C4 heard: %s" % [ear.heard]); ok(is_equal_approx(stage.beat, 0.6 if far else 0.0), "C4 seen: %.2f" % stage.beat)
	# whole minutes of a match: rare, and never twice for one shot
	var n := {"shots": 0, "groans": 0}; var live := SoClose.new(); run.happened.connect(func(e: Dictionary) -> void: n.shots += int(e.type == "SHOT"); n.groans += int(live.hear(e)))
	for i in 60 * 150: run._physics_process(1.0 / 60.0)
	print("in 150 s: ", n); ok(n.shots >= 8 and n.groans * 2 <= n.shots, "C5 not at every shot: %s" % [n])
	run.queue_free(); ear.queue_free(); stage.free(); print("so_close: %d checks, %d failed" % [checks, bad]); quit(1 if bad else 0)
