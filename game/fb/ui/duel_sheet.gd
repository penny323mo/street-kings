class_name DuelSheet
extends Control
## Two men against each other (CR-168): who they are, and in what each of them is the better one. His own bars go to the left, those of the opponent to the right.
const WHAT := ["pace", "strength", "dribbling", "technique", "shooting", "tackling"]
const HEAD := 76.0                          # the names and what they play
const ROW := 30.0
var me := ""
var foe := ""
var note := ""                              # how the last meeting ended
var beaten := false
static func high() -> float: return HEAD + ROW * WHAT.size() + 6.0
static func of(a: String, b: String, note_: String, won: bool, w: float) -> DuelSheet:
	var s := DuelSheet.new(); s.me = a; s.foe = b; s.note = note_; s.beaten = won; s.mouse_filter = MOUSE_FILTER_IGNORE; s.custom_minimum_size = Vector2(w, high()); s.size = s.custom_minimum_size; return s
func _draw() -> void:
	var c := size.x * 0.5; var half := c - 52.0; var mine: Dictionary = FbCareer.rated(me).fb; var his: Dictionary = FbRoster.by_id(foe).fb
	Kit.text(self, Tx.s("vs"), Vector2(c, 27), 46, Kit.GOLD, Kit.num, 1, 5)
	Kit.text(self, Roster.title(me), Vector2(c - 50.0, 18), 30, Kit.MIST, null, 2, 4, Kit.INK, half - 6.0); Kit.text(self, FbText.s("role." + mine.role), Vector2(c - 50.0, 47), 18, Kit.TEAL.lightened(0.25), Kit.body, 2, 3, Kit.INK, half - 6.0)
	Kit.text(self, Roster.title(foe), Vector2(c + 50.0, 18), 30, Kit.MIST, null, 0, 4, Kit.INK, half - 6.0); Kit.text(self, FbText.s("role." + his.role) + Tx.s("gap") + note, Vector2(c + 50.0, 47), 18, Kit.GOLD if beaten else Kit.RED.lightened(0.35), Kit.body, 0, 3, Kit.INK, half - 6.0)
	var so_far := Met.tally(SaveGame.data.met, foe); if so_far != "": Kit.text(self, so_far, Vector2(c, 63), 19, Kit.GOLD, Kit.bold, 1, 3, Kit.INK, 150.0)          # in both sports together (CR-211)
	var name_w := 116.0; var long := c - name_w * 0.5 - 48.0
	for i in WHAT.size():
		var y := HEAD + ROW * (i + 0.5); var a := float(mine[WHAT[i]]); var b := float(his[WHAT[i]]); Kit.text(self, FbText.s("grow." + WHAT[i]), Vector2(c, y), 19, Kit.MIST, Kit.body, 1, 0, Kit.INK, name_w)
		for q: Array in [[-1.0, a, a >= b, Kit.TEAL], [1.0, b, b >= a, Kit.RED]]:
			var s: float = q[0]; var x := c + s * (name_w * 0.5 + 24.0); Kit.text(self, str(roundi(q[1])), Vector2(x, y), 23, Kit.MIST if q[2] else Color(Kit.MIST, 0.55), Kit.num); var from := x + s * 22.0; var to := from + s * long * clampf(q[1] / 100.0, 0.0, 1.0)
			Kit.panel(self, Rect2(minf(from, from + s * long), y - 7.0, long, 14.0), Color(Kit.INK, 0.75)); Kit.panel(self, Rect2(minf(from, to), y - 7.0, absf(to - from), 14.0), q[3] if q[2] else Color((q[3] as Color).lerp(Kit.INK, 0.45), 0.9))
