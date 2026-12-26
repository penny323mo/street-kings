class_name HoldLadder
extends Control
## How hard the teams become while one holds the court, and how far one has come (CR-106). The steps are those the matches are made with.
const STEPS := 10
const STEP_W := 50.0
const TOP := 62.0
const COLS := [Color("3a8f86"), Color("23a89c"), Color("e0a52c"), Color("e8742a"), Color("d8473f"), Color("a3265e")]
var best := 0
static func of(best_: int) -> HoldLadder: var c := HoldLadder.new(); c.best = best_; c.mouse_filter = MOUSE_FILTER_IGNORE; c.custom_minimum_size = Vector2(640, 92); return c
## 0 to 4: the level of the team after this many wins; 5: past that, when their abilities rise as well.
static func grade(won: int) -> int: return 5 if Career.hold_boost(won) > 0 else Career.hold_level(won)
static func name_of(g: int) -> String: return Tx.s("hold.more") if g == 5 else Tx.s("level." + str(g))
func _draw() -> void:
	var from := 0
	for i in STEPS:
		var g := grade(i); var h := 21.0 + (TOP - 21.0) * i / (STEPS - 1); var r := Rect2(i * STEP_W, TOP - h, STEP_W - 4.0, h); var won := i < best
		Ink.box(self, r, Color(COLS[g], 1.0 if won else 0.42)); if won: Ink.box(self, Rect2(r.position, Vector2(r.size.x, 4)), Kit.GOLD)
		Kit.text(self, str(i + 1) + ("+" if i == STEPS - 1 else ""), Vector2(r.get_center().x, TOP - 8.0), 16, Color(Color.WHITE, 1.0 if won else 0.8), Kit.num)
		if i == STEPS - 1 or grade(i + 1) != g: Kit.text(self, name_of(g), Vector2((from + (i + 1 - from) * 0.5) * STEP_W - 2.0, TOP + 14.0), 15, Kit.MIST, Kit.body, 1, 0, Kit.INK, (i + 1 - from) * STEP_W - 2.0); from = i + 1
	Kit.text(self, Tx.s("hold.best"), Vector2(STEPS * STEP_W + 14.0, 12.0), 18, Kit.MIST, Kit.body, 0, 0, Kit.INK, 120.0); Kit.text(self, str(best), Vector2(STEPS * STEP_W + 14.0, 46.0), 46, Kit.GOLD, Kit.num, 0)
