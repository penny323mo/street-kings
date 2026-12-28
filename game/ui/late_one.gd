class_name LateOne
extends Control
## Somebody whose pack is still on its way (CR-225): where he would stand it says how far he has come, and when he is here he is shown by himself.
var ids: Array = []
var football := false
var then: Callable                         # shows him, as it was asked for
var beat := 0.0
## True when all of them are here. If not, view stays empty until they are.
static func here(view: CharView, ids_: Array, foot: bool, then_: Callable) -> bool:
	if view.late: view.late.queue_free(); view.late = null
	view.holder.visible = Packs.here(Packs.of_people(ids_, foot)); if view.holder.visible: return true
	var l := LateOne.new(); l.ids = ids_; l.football = foot; l.then = then_; l.mouse_filter = MOUSE_FILTER_IGNORE; view.add_child(l); view.late = l; l.beat = 0.0; return false
func need() -> Array: return Packs.of_people(ids, football)
func _process(dt: float) -> void:
	size = (get_parent() as Control).size; beat -= dt; if beat > 0.0: return
	beat = 0.2; Packs.want(need()); queue_redraw(); if Packs.here(need()): then.call()
func _draw() -> void:
	var k := clampf(Packs.share(need()), 0.0, 1.0); var w := clampf(size.x - 40.0, 90.0, 230.0); var c := Vector2(size.x * 0.5, size.y * 0.52); var say := Tx.s("wait.who_off") if Packs.offline() else Tx.s("wait.who", [floori(k * 100.0)])
	Kit.panel(self, Rect2(c.x - w * 0.5, c.y - 30.0, w, 60.0), Color(Kit.INK, 0.82)); Kit.text(self, say, c - Vector2(0, 9), 19, Kit.MIST, Kit.body, 1, 0, Kit.INK, w - 24.0)
	Kit.panel(self, Rect2(c.x - w * 0.5 + 16.0, c.y + 10.0, w - 32.0, 8.0), Color(Kit.MIST, 0.22), 0.3); if k > 0.04: Kit.panel(self, Rect2(c.x - w * 0.5 + 16.0, c.y + 10.0, (w - 32.0) * k, 8.0), Kit.ORANGE, 0.3)
