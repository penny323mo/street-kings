class_name Coach
extends Node
## Tutorial: one action at a time, each confirmed by a real simulation event.
var main: Main
var i := 0
var count := 0
var moved := 0.0
var done_t := -1.0
var run_up := false                        # too near the rim for a dunk: out again first (CR-215)
const STEPS := [{"id": "move", "n": 1}, {"id": "sprint", "n": 1}, {"id": "fake", "n": 1}, {"id": "shot", "n": 3}, {"id": "move2", "n": 2}, {"id": "layup", "n": 1}, {"id": "dunk", "n": 1}, {"id": "pass", "n": 1}, {"id": "ult", "n": 1}]      # words: step.<id>_<device> in text.gd
func setup(m: Main) -> void: main = m; m.run.happened.connect(_on); _show()
func _show() -> void:
	var s: Dictionary = STEPS[i]; var t := Tx.s("step." + s.id + ("d" if s.id == "ult" and Ult.side(main.run.sim.players[0]) == "def" else "") + "_" + main.input.device)
	if done_t < 0.0 and run_up and main.touch.mode == "ball": t = Tx.s("step.run_up")
	elif done_t < 0.0 and main.input.device == "touch" and main.touch.mode == "mate" and not s.id in ["move", "sprint"]: t = Tx.s("step.call_touch")
	main.hud.hint = Tx.s("coach.count", [i + 1, STEPS.size(), t, count, s.n]) if s.n > 1 else Tx.s("coach.line", [i + 1, STEPS.size(), t]); main.hud.hint_done = maxf(done_t, 0.0)
## What the step asks for right now, as a thumb sees it (CR-215). on: the buttons, or "stick", the one to press first; how: "tap", "hold" (and let go) or "keep"; to: which way the stick, zero = any.
func ask() -> Dictionary:
	if done_t >= 0.0: return {"on": []}
	var p := main.run.sim.players[0]; var id: String = STEPS[i].id; var t := main.touch
	if id == "move": return {"on": ["stick"], "how": "keep", "to": Vector2.ZERO}
	if id == "sprint": return {"on": ["sprint", "stick"], "how": "keep", "to": Vector2.ZERO}
	if t.mode in ["mate", "loose"]: return {"on": ["pass"] if t.label("pass") != "" and t.mode == "mate" else [], "how": "tap"}
	if t.mode != "ball": return {"on": []}
	match id:
		"shot": return {"on": ["shoot"], "how": "hold", "sec": Moves.ideal(p) / 60.0}
		"move2": return {"on": ["skill"], "how": "tap"}
		"layup", "dunk":
			if t.finish == id: return {"on": ["shoot", "stick"], "how": "tap", "to": -p.pos.normalized()}          # the stick stays lit: who lets go of it now stops, and there is no dunk
			if run_up: return {"on": ["stick"], "how": "keep", "to": (Vector2(0, 7.5) - p.pos).normalized()}
			return {"on": ["stick"] if id == "layup" else ["sprint", "stick"], "how": "keep", "to": -p.pos.normalized()}
		"pass", "ult": return {"on": [id], "how": "tap"}
	return {"on": ["shoot"], "how": "tap"}
func _hit() -> void:
	if done_t >= 0.0: return
	count += 1
	if count >= STEPS[i].n: done_t = 0.9; main.sound.play("ui_ok", 0.8)
func _on(e: Dictionary) -> void:
	if e.who != 0: return
	var id: String = STEPS[i].id
	if e.type == "SHOT" and id == "shot" and main.run.sim.players[0].act == PlayerSim.Act.SHOT: _hit()
	elif e.type == "PUMP" and id == "fake": _hit()
	elif e.type == "MOVE" and id == "move2": _hit()
	elif e.type == "DRIVE" and id == "layup": _hit()
	elif e.type == "DUNK" and id == "dunk" or e.type == "ULT" and id == "ult": _hit()
	elif e.type == "PASS" and id == "pass": _hit()
func _process(dt: float) -> void:
	if main.coach != self: return          # another match has begun: this one goes at the end of the picture, and it must not write its word once more (CR-157)
	var p := main.run.sim.players[0]; var id: String = STEPS[i].id
	if id == "ult" and p.ult == 0: p.energy = Ult.FULL          # a present for the lesson
	if id == "dunk":          # the lay-up has left him under the rim, where nobody can dunk: he is led out for a run-up first
		var d := p.pos.length(); run_up = main.touch.finish != "dunk" and main.touch.mode == "ball" and not p.busy() and d < (7.0 if run_up else 3.0)
	else: run_up = false
	if id == "move" and p.vel.length() > 1.0 or id == "sprint" and p.intent.sprint and p.vel.length() > p.vmax * 0.55: moved += dt; if moved > 1.0: _hit(); moved = 0.0
	if done_t >= 0.0:
		done_t -= dt
		if done_t < 0.0:
			done_t = -1.0; count = 0; moved = 0.0; i += 1
			if i >= STEPS.size():
				for k: String in ["shoot", "fake", "skill", "dunk", "pass", "ult"]: SaveGame.data.told[k] = Tips.TIMES          # no need to say it again in a match
				main.run.happened.disconnect(_on); SaveGame.data.flags.tutorial = true; SaveGame.store(); main.hud.hint = ""; main.touch.ask = {}; set_process(false); main.screens.go("tutorial_done"); return
	_show()
