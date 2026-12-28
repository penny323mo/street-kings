class_name BondRow
extends FaceRow
## How well a character knows the others (CR-100): three marks under every face.
var bond: Array = []                        # 0 to 3 for each
static func with(who: Array, bond_: Array, high := 46.0) -> BondRow: var c := BondRow.new(); c.ids = who; c.bond = bond_; c.them = false; c.h = high; c.mouse_filter = MOUSE_FILTER_IGNORE; c.custom_minimum_size = Vector2(who.size() * c.step(), high + 14.0); return c
func step() -> float: return h * 1.02 + (16.0 if ids.size() < 7 else 14.0)
func _draw() -> void:
	super()
	for i in ids.size(): for k in 3: Kit.panel(self, Rect2(4.0 + i * step() + k * 16.0, h + 5.0, 13.0, 8.0), Kit.GOLD if k < int(bond[i]) else Color(1, 1, 1, 0.18), 0.4)
