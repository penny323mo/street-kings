class_name Coach
extends Node
## Tutorial: one action at a time, each confirmed by a real simulation event.
var main: Main
var i := 0
var count := 0
var moved := 0.0
var done_t := -1.0
const STEPS := [
	{"id": "move", "touch": "左邊推桿：在球場走動", "keys": "WASD：在球場走動", "pad": "左桿：在球場走動", "n": 1},
	{"id": "sprint", "touch": "按住「衝刺」加速突破", "keys": "按住 Shift 加速突破", "pad": "按住 RT 加速突破", "n": 1},
	{"id": "shot", "touch": "按住「投籃」，指針到金色位置放手", "keys": "按住 Space，指針到金色位置放手", "pad": "按住 X，指針到金色位置放手", "n": 3},
	{"id": "move2", "touch": "在「花式」鍵上向左右掃：變向運球", "keys": "方向鍵左／右：變向或轉身", "pad": "右桿左／右：變向或轉身", "n": 2},
	{"id": "layup", "touch": "衝向籃框，近框時按「投籃」上籃", "keys": "衝向籃框，近框時按 Space 上籃", "pad": "衝向籃框，近框時按 X 上籃", "n": 1},
	{"id": "pass", "touch": "按「傳球」交給隊友", "keys": "按 J 傳球給隊友", "pad": "按 A 傳球給隊友", "n": 1}]
func setup(m: Main) -> void: main = m; m.run.happened.connect(_on); _show()
func _show() -> void:
	var s: Dictionary = STEPS[i]; var t: String = s[main.input.device]
	main.hud.hint = "%d／%d　%s" % [i + 1, STEPS.size(), t] + ("（%d／%d）" % [count, s.n] if s.n > 1 else ""); main.hud.hint_done = maxf(done_t, 0.0)
func _hit() -> void:
	if done_t >= 0.0: return
	count += 1
	if count >= STEPS[i].n: done_t = 0.9; main.sound.play("ui_ok", 0.8)
func _on(e: Dictionary) -> void:
	if e.who != 0: return
	var id: String = STEPS[i].id
	if e.type == "SHOT" and id == "shot" and main.run.sim.players[0].act == PlayerSim.Act.SHOT: _hit()
	elif e.type == "MOVE" and id == "move2": _hit()
	elif e.type == "DRIVE" and id == "layup": _hit()
	elif e.type == "PASS" and id == "pass": _hit()
func _process(dt: float) -> void:
	var p := main.run.sim.players[0]; var id: String = STEPS[i].id
	if id == "move" and p.vel.length() > 1.0 or id == "sprint" and p.vel.length() > 4.2: moved += dt; if moved > 1.0: _hit(); moved = 0.0
	if done_t >= 0.0:
		done_t -= dt
		if done_t < 0.0:
			done_t = -1.0; count = 0; moved = 0.0; i += 1
			if i >= STEPS.size(): main.run.happened.disconnect(_on); SaveGame.data.flags.tutorial = true; SaveGame.store(); main.hud.hint = ""; set_process(false); main.screens.go("tutorial_done"); return
	_show()
