class_name SoFar
extends Control
## The match up to now, beside the pause menu (CR-095): the score of both sides, and everybody with a face and what he has done.
var sides := [[], []]                      # [face, name, main number, small line, oneself]
var score := [0, 0]
var seen := false
static func of(main: Main) -> SoFar:       # null when there is nothing to tell: practice, or nobody on the other side
	var o := SoFar.new(); o.mouse_filter = MOUSE_FILTER_IGNORE; var foot := main.fb != null
	if foot and main.fb.drill == null:
		var s := main.fb.run.sim; o.score = s.score.duplicate()
		for i in s.players.size(): var p := s.players[i]; o.sides[p.team].append([p.data.id, p.stats.goals, Tx.s("gap").join(["%s %d" % [FbText.s("rec.assists"), p.stats.assists], "%s %d" % [FbText.s("rec.tackles"), p.stats.tackles]]), i == main.fb.run.human])
	elif not foot and main.run != null and main.drill == null:
		var s := main.run.sim; o.score = s.score.duplicate()
		for i in s.players.size(): var p := s.players[i]; var q: Dictionary = s.stats[i]; o.sides[p.team].append([p.data.id, q.pts, Tx.s("gap").join(["%s %d" % [Tx.s("col.reb"), q.reb], "%s %d" % [Tx.s("col.ast"), q.ast]]), i == main.run.human])
	if o.sides[0].is_empty() or o.sides[1].is_empty(): o.free(); return null
	return o
func high() -> float: return 104.0 + (sides[0].size() + sides[1].size()) * 54.0
func _process(_dt: float) -> void: if not seen: queue_redraw()
func _draw() -> void:
	seen = true; var y := 0.0
	for tm in 2:
		var tint: Color = Kit.TEAM[tm]; Kit.panel(self, Rect2(0, y, size.x, 40), tint); Kit.text(self, Tx.s("hud.us") if tm == 0 else Tx.s("hud.them"), Vector2(24, y + 20), 22, Color.WHITE, null, 0); Kit.text(self, str(int(score[tm])), Vector2(size.x - 24, y + 19), 38, Color.WHITE, Kit.num, 2); y += 44
		for q: Array in sides[tm]:
			Kit.panel(self, Rect2(0, y, size.x, 50), Color(Kit.INK, 0.94)); if not SlantButton.portrait(self, Rect2(8, y, 56, 50), q[0], tm == 1): seen = false
			var x := 78.0; var w := size.x - x - 74.0; Kit.text(self, Roster.title(q[0]), Vector2(x, y + 16), 21, Kit.GOLD if q[3] else Kit.MIST, null, 0, 0, Kit.INK, w); Kit.text(self, q[2], Vector2(x - 3, y + 37), 16, Color(Kit.MIST, 0.72), Kit.body, 0, 0, Kit.INK, w)
			Kit.text(self, str(q[1]), Vector2(size.x - 28, y + 25), 34, Kit.GOLD if q[3] else Color.WHITE, Kit.num, 2); y += 54
		y += 16
