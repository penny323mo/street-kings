class_name FbCheerView
extends FbHero
## The page of the cheers (CR-131): he shows one again and again as after a goal, the run first and then what he does when he stands. It is the football of the match without the goal.
const LONG := 168                            # ticks of one time
const REST := 26                             # and until the next
const STOP := 46                             # here he stops
const RUN := PI * 0.35                       # which way he runs; the camera stands on the side of +z, where he turns to
var style := ""
var at_tick := 0
func _init(sz := Vector2(420, 640)) -> void: super(sz); fball.visible = false
func show_char(i: String, celebrate := false) -> void: super(i, celebrate); cam.position *= Vector3(1.0, 1.06, 1.26) if model != null else Vector3.ONE          # room for both arms and a leap
## From the start, with this one.
func show_cheer(s: String) -> void:
	style = s; if game == null or model == null: return
	foot.style = s; foot.plan.on = false; _rest(); at_tick = LONG + REST - 2
func _rest() -> void: var p: FbPlayer = game.sim.players[0]; game.sim.phase = FbSim.Phase.LIVE; foot.cheer = 0; p.finish()
func _play(i: String) -> void:
	super(i); foot.style = style; at_tick = 0; var s := game.sim; s.owner = -1; s.ball.place(Vector2(1.5, 7.0)); s.players[0].pos = Vector2(-3.0, 0.0); s.players[0].face = RUN
	game.human_input = func(it: FbIntent) -> void:
		var p: FbPlayer = game.sim.players[0]; var n := at_tick % (LONG + REST); at_tick += 1
		if n == 0: p.finish(); p.pos = Vector2(-3.0, 0.0); p.vel = Vector2.ZERO; p.face = RUN; p.look = RUN; game.sim.phase = FbSim.Phase.GOAL; game.sim.phase_t = 0; foot.cheer = 1; p.start(FbPlayer.Act.CELEBRATE, 150); game._snap()
		elif n == LONG: _rest()
		if n > 4 and n < STOP: it.move = Vector2.from_angle(PI * 0.5 - RUN)
func _process(dt: float) -> void:
	super(dt); if model != null: rig.transform = Transform3D(Basis(Vector3.UP, 0.30), Vector3(model.position.x, 0.0, model.position.z))
