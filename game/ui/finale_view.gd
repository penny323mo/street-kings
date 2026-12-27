class_name FinaleView
extends CharView
## The end of the street road and of the four leagues (CR-195): the player's man in the middle, and round him everybody he has met. They have no colour, as in every match, until one after the other takes it on, puts on the same shirt and says a word of his own. Then somebody takes a picture.
signal said(i: int)                          # which of the models
signal snapped
const FIRST := 1.5                           # s until the first of them,
const EACH := 1.9                            # and between one and the next
const ORDER := ["mika", "lok", "chiu", "bao", "imani", "rocco"]          # as one meets them on the road: the king of the last stage is the last to speak
const ME := Vector3(0.0, 0.0, 0.95)
const TALL := [Vector3(0.68, 0, -0.35), Vector3(-0.68, 0, -0.35)]          # behind him,
const SMALL := [Vector3(-1.36, 0, 0.35), Vector3(1.36, 0, 0.35)]          # in front,
const REST := [Vector3(2.04, 0, -0.35), Vector3(-2.04, 0, -0.35)]          # and at the ends
const HIGH := 2.45                           # m of the world from the lower to the upper edge of the picture, at least
const LOW := 0.55                            # m: the lower edge then
var lot: Array = []                          # who is there: the player's man, then the others in the order they speak
var models: Array[CharModel] = []
var anims: Array[Animator] = []
var sims: Array[MatchSim] = []
var tone: Array[float] = []                  # 1 without colour, 0 himself
var joined := 0
var shot := false
var next := FIRST
## Has he come to the end? The road: its last stage is won. Football: champion of all four districts.
static func open(foot: bool) -> bool:
	if foot: return range(FbCareer.DISTRICTS.size()).all(func(i: int) -> bool: return int(FbCareer.d().league.get(str(i), 0)) == 3)
	return int(SaveGame.data.career.get(str(Career.STAGES.size() - 1), 0)) > 0
func show_all(me: String) -> void:
	var others := ORDER.filter(func(q: String) -> bool: return q != me); lot = [me] + others; var by := others.duplicate(); by.sort_custom(func(x: String, y: String) -> bool: return Roster.by_id(x).height > Roster.by_id(y).height); var at := {me: ME}
	for i in 2: at[by[i]] = TALL[i]; at[by[-1 - i]] = SMALL[i]
	for i in by.size() - 4: at[by[2 + i]] = REST[i]
	for i in lot.size():
		var m := CharModel.new().build(lot[i], true, football); holder.add_child(m); models.append(m); var an := Poser.new(m); an.carries = i == 0; an.big = FbPitch.R if football else Court.R; anims.append(an); var s := MatchSim.new(); s.setup([Roster.by_id(lot[i])], [], 1, {"practice": true}); s.owner = -1; s.bstate = MatchSim.B.DEAD; sims.append(s)
		var p := s.players[0]; m.position = at[lot[i]]; p.pos = Vector2(m.position.x, m.position.z); p.vel = Vector2.ZERO; p.face = -m.position.x * 0.12; m.rotation.y = p.face; tone.append(float(i > 0)); m.dress(int(i > 0)); m.fade(tone[i]); if i == 0: m.expression(1)
		if i == 0: held = kicked() if football else basketball(); holder.add_child(held)
	cam.fov = 22; _frame()
## All of them are in it, from side to side; on a narrow screen it goes farther away.
func _frame() -> void:
	var lo := INF; var hi := -INF; for m in models: lo = minf(lo, m.position.x); hi = maxf(hi, m.position.x)
	var h := maxf(HIGH, (hi - lo + 1.15) * size.y / maxf(size.x, 1.0)); cam.position = Vector3((lo + hi) * 0.5, LOW - (h - HIGH) * 0.62 + h * 0.5, h / (2.0 * tan(deg_to_rad(cam.fov * 0.5))))
## The next one, or the picture when all of them are there.
func step() -> void:
	next = t + EACH
	if joined < lot.size() - 1: joined += 1; models[joined].dress(0); models[joined].expression(1); said.emit(joined)
	elif not shot: shot = true; snapped.emit()
func _process(dt: float) -> void:
	t += dt; _frame(); if t >= next and not shot: step()
	for i in models.size():
		if i <= joined and tone[i] > 0.0: tone[i] = maxf(tone[i] - dt / 0.45, 0.0); models[i].fade(tone[i])
		var p := sims[i].players[0]; p.t = int(t * 60.0) + i * 37; anims[i].update(sims[i], p, models[i].position, p.face, Vector3(models[i].position.x * 0.4, 1.6, 6.0), fmod(t * 60.0, 1.0), dt)
	if held: held.position = (anims[0] as Poser).ball_at; held.rotation = Vector3(0.3, 0.7, 0.2)
## Where the head of everybody is on this picture, hair included.
func heads() -> Array[Rect2]:
	var r: Array[Rect2] = []; var k := size.y / float(vp.size.y)
	for m in models: var h: float = m.height * 1.05; var hi := cam.unproject_position(m.position + Vector3(0, h, 0)) * k; var lo := cam.unproject_position(m.position + Vector3(0, h * 0.83, 0)) * k; var u := lo.y - hi.y; r.append(Rect2(hi.x - u * 0.33, hi.y, u * 0.66, u))
	return r
