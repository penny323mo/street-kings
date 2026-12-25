class_name GateCage
extends FbCage
## The cage of a football ground as the match has it, with one bay of the near side open and its door folded back: whoever walks about can go in (CR-056). Nothing is ever taken away for the camera.
const MID := (FbPitch.BOARD_H + FbPitch.CAGE_H) * 0.5          # the rail in the middle is the lintel
var bay := 0
## Takes the place of the cage the stage has built.
static func put_into(s: FbStage, bay_: int) -> void:
	var C: Dictionary = FbStage.PITCHES[s.pitch]; var was := s.cage; var c := GateCage.new(); c.bay = bay_; c.cutaway = false; s.add_child(c); c.build(C, FbStage.tex("boards_%s.jpg" % s.pitch), C); s.cage = c; was.queue_free(); was.visible = false
func _wall(a: Vector3, b: Vector3, side: int, panels: Array, L: Dictionary) -> void:
	if side != NEAR: super(a, b, side, panels, L); return
	var u := (b - a) / panels.size(); var p := a + u * bay; var q := p + u; var out := _out(side) * OUT; super(a, p, side, panels.slice(0, bay), L); super(q, b, side, panels.slice(bay + 1), L)
	for y: float in [MID, FbPitch.CAGE_H]: _pipe(p + out + Vector3(0, y, 0), q + out + Vector3(0, y, 0), 0.036, L.steel, side, 0.25, 6, 1.1, false)
	# the door: hinged on the far post of the bay, folded back against the boards outside
	var o := _out(side) * (OUT + 0.10); var d := u.normalized(); var h := q + o + d * 0.06; var e := h + d * (u.length() - 0.20); var top := MID - 0.10; var lift := Vector3(0, 0.08, 0)
	for x: Vector3 in [h, e]: _pipe(x + lift, x + Vector3(0, top, 0), 0.034, L.rail, side, 0.12, 7, 3.0)
	for y: float in [0.08, 1.05, top]: _pipe(h + Vector3(0, y, 0), e + Vector3(0, y, 0), 0.026, L.rail, side, 0.12, 6, 3.0, false)
	for y: float in [0.45, 2.1]: _pipe(q + out + Vector3(0, y, 0), h + Vector3(0, y, 0), 0.03, L.steel, side, 0.12, 5, 3.0)
	_pipe(e - d * 0.10 + _out(side) * 0.05 + Vector3(0, 0.98, 0), e - d * 0.10 + _out(side) * 0.05 + Vector3(0, 1.22, 0), 0.02, L.post, side, 0.12, 6, 3.0)          # the handle
func _net(a: Vector3, b: Vector3, y0: float, y1: float, side: int, c: Color, kind := 0, soft := 1.0) -> void:
	if side != NEAR: super(a, b, y0, y1, side, c, kind, soft); return
	var u := (b - a) / 12.0; var p := a + u * bay; var q := p + u; super(a, p, y0, y1, side, c, kind, soft); super(q, b, y0, y1, side, c, kind, soft); super(p, q, MID, y1, side, c, kind, soft)
	var d := u.normalized(); var o := _out(side) * 0.10; super(q + o + d * 0.06, q + o + d * (u.length() - 0.14), 0.08, MID - 0.10, side, c, kind, 0.2)          # the wire of the door
