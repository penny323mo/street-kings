class_name ClipPlate
extends Control
## Whose play is shown once more: his face, what it was, his name, and the score after it (CR-129). One plate for both sports. Opponents have no colour, as in the match.
const H := 88.0
var id := ""
var who := ""
var what := ""
var team := 0
var score := []                              # [us, them] after it; empty when the recording does not know
var win := false                             # it decided the match
var seen := false
var t := 0.0
static func of(c: Dictionary) -> ClipPlate:
	var p := ClipPlate.new(); p.id = c.id; p.who = c.name; p.what = c.t; p.team = c.team; p.score = c.get("score", []); p.win = c.get("win", false); p.mouse_filter = MOUSE_FILTER_IGNORE; p.size = Vector2(p.wide(), H); return p
func text_w() -> float: return maxf(Kit.width(what, 32), Kit.width(who, 21)) + 34.0
func wide() -> float: return H * 1.16 + text_w() + (138.0 if score.size() == 2 else 0.0) + H * 0.22
func _process(dt: float) -> void:
	t += dt
	if t < 0.4 or not seen: queue_redraw()
func _draw() -> void:
	seen = true; var k := 1.0 - pow(1.0 - clampf(t / 0.24, 0.0, 1.0), 3.0); draw_set_transform(Vector2(-60.0 * (1.0 - k), 0)); modulate.a = k; var col: Color = Kit.GOLD if win else Kit.TEAM[team]; var x := H * 1.16; var tw := text_w()
	Kit.panel(self, Rect2(8, 8, wide(), H), Color(0, 0, 0, 0.35)); Kit.panel(self, Rect2(0, 0, wide(), H), Color(Kit.INK, 0.95)); Kit.panel(self, Rect2(0, H - 7.0, wide() - H * 0.18, 7), col)
	if not SlantButton.portrait(self, Rect2(4, 0, H * 1.02, H - 7.0), id, team == 1): seen = false
	Kit.text(self, what, Vector2(x + 20.0, 32), 32, Kit.GOLD if win else Color.WHITE, null, 0); Kit.text(self, who, Vector2(x + 20.0, 62), 21, Kit.MIST, null, 0)
	if score.size() == 2:
		var c := x + tw + 62.0; Kit.text(self, "%d – %d" % [score[0], score[1]], Vector2(c, H * 0.5 - 4.0), 44, Color.WHITE, Kit.num, 1)
