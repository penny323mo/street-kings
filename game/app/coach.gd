class_name Coach
extends Node
## Tutorial: one action at a time, each confirmed by a real simulation event.
var main: Main
var i := 0
var count := 0
var moved := 0.0
var done_t := -1.0
const STEPS := [{"id": "move", "n": 1}, {"id": "sprint", "n": 1}, {"id": "fake", "n": 1}, {"id": "shot", "n": 3}, {"id": "move2", "n": 2}, {"id": "layup", "n": 1}, {"id": "dunk", "n": 1}, {"id": "pass", "n": 1}, {"id": "ult", "n": 1}]      # words: step.<id>_<device> in text.gd
func setup(m: Main) -> void: main = m; m.run.happened.connect(_on); _show()
func _show() -> void:
	var s: Dictionary = STEPS[i]; var t := Tx.s("step." + s.id + "_" + main.input.device)
	main.hud.hint = Tx.s("coach.count", [i + 1, STEPS.size(), t, count, s.n]) if s.n > 1 else Tx.s("coach.line", [i + 1, STEPS.size(), t]); main.hud.hint_done = maxf(done_t, 0.0)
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
	if id == "move" and p.vel.length() > 1.0 or id == "sprint" and p.vel.length() > 4.2: moved += dt; if moved > 1.0: _hit(); moved = 0.0
	if done_t >= 0.0:
		done_t -= dt
		if done_t < 0.0:
			done_t = -1.0; count = 0; moved = 0.0; i += 1
			if i >= STEPS.size():
				for k: String in ["shoot", "fake", "skill", "dunk", "pass", "ult"]: SaveGame.data.told[k] = Tips.TIMES          # no need to say it again in a match
				main.run.happened.disconnect(_on); SaveGame.data.flags.tutorial = true; SaveGame.store(); main.hud.hint = ""; set_process(false); main.screens.go("tutorial_done"); return
	_show()
