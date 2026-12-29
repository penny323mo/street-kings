class_name DuelSheet
extends Control
## Two men against each other (CR-168): who they are, and in what each of them is the better one. His own bars go to the left, those of the opponent to the right.
const WHAT := ["pace", "strength", "dribbling", "technique", "shooting", "tackling"]
const HOOPS := ["speed", "strength", "handle", "three", "layup", "defense"]          # the same page in basketball (CR-233)
var foot := true
const HEAD := 76.0                          # the names and what they play
const ROW := 30.0
var me := ""
var foe := ""
var note := ""                              # how the last meeting ended
var beaten := false
static func high() -> float: return HEAD + ROW * WHAT.size() + 6.0
static func of(foot_: bool, a: String, b: String, note_: String, won: bool, w: float) -> DuelSheet:
	var s := DuelSheet.new(); s.foot = foot_; s.me = a; s.foe = b; s.note = note_; s.beaten = won; s.mouse_filter = MOUSE_FILTER_IGNORE; s.custom_minimum_size = Vector2(w, high()); s.size = s.custom_minimum_size; return s
func _draw() -> void:
	var c := size.x * 0.5; var half := c - 52.0; var mine: Dictionary = FbCareer.rated(me).fb if foot else Career.rated(me); var his: Dictionary = FbRoster.by_id(foe).fb if foot else Roster.by_id(foe); var what := WHAT if foot else HOOPS
	Kit.text(self, Tx.s("vs"), Vector2(c, 27), 46, Kit.GOLD, Kit.num, 1, 5)
	Kit.text(self, Roster.title(me), Vector2(c - 50.0, 18), 30, Kit.MIST, null, 2, 4, Kit.INK, half - 6.0); Kit.text(self, FbText.s("role." + mine.role) if foot else Roster.tag(me), Vector2(c - 50.0, 47), 18, Kit.TEAL.lightened(0.25), Kit.body, 2, 3, Kit.INK, half - 6.0)
	var line := (FbText.s("role." + his.role) if foot else Roster.tag(foe)) + Tx.s("gap") + note; if Kit.width(line, 18, Kit.body) > half - 6.0: line = note          # no room for both: how it ended is only said here
	Kit.text(self, Roster.title(foe), Vector2(c + 50.0, 18), 30, Kit.MIST, null, 0, 4, Kit.INK, half - 6.0); Kit.text(self, line, Vector2(c + 50.0, 47), 18, Kit.GOLD if beaten else Kit.RED.lightened(0.35), Kit.body, 0, 3, Kit.INK, half - 6.0)
	var so_far := Met.tally(SaveGame.data.met, foe); if so_far != "": Kit.text(self, so_far, Vector2(c, 63), 19, Kit.GOLD, Kit.bold, 1, 3, Kit.INK, 150.0)          # in both sports together (CR-211)
	var name_w := 116.0; var long := c - name_w * 0.5 - 48.0
	for i in what.size():
		var y := HEAD + ROW * (i + 0.5); var a := float(mine[what[i]]); var b := float(his[what[i]]); Kit.text(self, FbText.s("grow." + what[i]) if foot else Tx.s("rate." + what[i]), Vector2(c, y), 19, Kit.MIST, Kit.body, 1, 0, Kit.INK, name_w)
		for q: Array in [[-1.0, a, a >= b, Kit.TEAL], [1.0, b, b >= a, Kit.RED]]:
			var s: float = q[0]; var x := c + s * (name_w * 0.5 + 24.0); Kit.text(self, str(roundi(q[1])), Vector2(x, y), 23, Kit.MIST if q[2] else Color(Kit.MIST, 0.55), Kit.num); var from := x + s * 22.0; var to := from + s * long * clampf(q[1] / 100.0, 0.0, 1.0)
			Kit.panel(self, Rect2(minf(from, from + s * long), y - 7.0, long, 14.0), Color(Kit.INK, 0.75)); Kit.panel(self, Rect2(minf(from, to), y - 7.0, absf(to - from), 14.0), q[3] if q[2] else Color((q[3] as Color).lerp(Kit.INK, 0.45), 0.9))
