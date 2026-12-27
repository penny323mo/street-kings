class_name WinView
extends FbCheerView
## The winner on the last page (CR-189): on the spot he does the cheer the player has chosen for him, stands with his hands on his hips, and does it once more. All of him is in the picture, also a man of 2.11 m with his arms up.
const BEGIN := 2                             # ticks: here it begins,
const ENDS := 84                             # here he has done it,
const AGAIN := 196                           # and here it begins again
const WIDE := 2.0                            # m that open arms need
func show_char(i: String, celebrate := false) -> void:
	super(i, celebrate); var h: float = Roster.by_id(i).height; var high := maxf(WIDE * size.y / maxf(size.x, 1.0), h * 1.38 + 0.10); cam.position = Vector3(0, high * 0.5 - 0.09, high / (2.0 * tan(deg_to_rad(cam.fov * 0.5))))
func _play(i: String) -> void:
	super(i); game.human_input = func(_it: FbIntent) -> void:
		var p: FbPlayer = game.sim.players[0]; var n := at_tick % AGAIN; at_tick += 1
		if n == BEGIN: p.finish(); p.pos = Vector2.ZERO; p.vel = Vector2.ZERO; p.face = 0.3; p.look = 0.3; game.sim.phase = FbSim.Phase.GOAL; game.sim.phase_t = 41; foot.cheer = 1; p.start(FbPlayer.Act.CELEBRATE, ENDS - BEGIN)
		elif n == ENDS: _rest(); foot.feels("proud")
