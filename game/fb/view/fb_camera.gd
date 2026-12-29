class_name FbCamera
extends Camera3D
## The camera of a football match (FB-CAM-01): from the +z side, a little raised, the goals left and right. Its direction hardly changes, so it can never flip; at the far touchline it looks further out, comes nearer and is 10 degrees flatter (CR-123); it moves along with a blend of ball, own man and the room ahead of the play,
## goes back when the play spreads and comes in when it is close, and all of that with a limit on speed. The ball and the player's own man, from his feet to his head, are always in the part of the picture that is free of thumbs:
## first it moves over, then it goes back; if both do not fit, the ball stays.
const FOV := 34.0
const PITCH := 0.560                         # rad under the horizon
const NEAR := 9.6; const FAR := 15.5         # least and greatest distance to the place it looks at, m
const FARTHEST := 21.0                       # and as far as it goes when ball and own man are at two ends of the pitch
const TOP_V := 15.0; const TOP_A := 90.0     # of that place, m/s and m/s2
const ZOOM_V := 5.0                          # m/s
const V_LATE := 20.0; const A_LATE := 150.0  # the same while the ball or the goal is behind the thumbs; the camera itself stays under TOP
const ZOOM_A := 420.0                        # m/s2: it takes a few pictures to get to that speed; at once it was a jerk (CR-123)
const ZOOM_LATE := 22.0; const W_LATE := 12.0  # m/s, and the spring (1/s): while the ball is behind the thumbs
const SIDE := 0.055                          # rad: it looks a little towards the goal at the end it is at
const EDGE := 0.84                           # what matters stays inside this share of the picture, counted from the middle: 8 % away from the edges
const BUTTON_X := 0.40; const BUTTON_Y := 0.20          # the buttons: the outer 30 % of the width, from 40 % of the height down
const STICK_X := 0.72; const STICK_Y := -0.20          # the stick: 14 % of the width, from 60 % of the height down
const ROOM := 0.06                          # it aims this much further in
var at := Vector3(0, 0.6, 0)                 # the place it looks at
var at_v := Vector3.ZERO
var dist := 12.0
var dist_v := 0.0
var yaw := 0.0
var shake := 0.0
var shake_scale := 1.0
var push := 0.0                              # goals: how far it comes in, 0..1
var push_t := 9.0
var push_at := Vector3.ZERO
var hero := Vector3.INF                      # the scorer in the moment of the goal, on the floor: the picture goes in to the net only as far as he stays in it
var keep: Array[Vector3] = []               # in the middle of the play instead: what has to stay clear of the thumbs while it goes in (ball, own man)
var push_s := 1.0                            # how much quicker than after a goal it goes in and out again
var late := 0.0                              # 0..1: the ball is behind the thumbs
var eased := 0.0                             # how far it is in now
const HERO := 0.92
const TOP := 22.0                            # m/s: the camera itself is never quicker than this
var seat := Vector3.INF                      # where it stands, without the shaking
var follow := -1                             # a man it stays with while the ball is dead: the scorer
var thumbs := 1.0                            # 0: nobody plays with his fingers on the glass
var buttons := 1.0                           # the side of the buttons: 1 right, -1 left. They take more room than the stick
var look := {}                               # what it wants, for tests
const BRAKE := 600.0                         # m/s2: how hard it stops when it has caught up with where it should be
var goes := Vector3.INF                      # where it should have been a picture ago
## How fast it goes to be where it should be: as fast as that place itself, and what it is behind (it was at TOP) slower and slower by step, not from full speed to nothing in one picture (CR-123).
static func _catch(gap: Vector3, v: Vector3, step_: float) -> Vector3: var e := gap - v; return v + e.limit_length((sqrt(step_ * step_ + 8.0 * step_ * e.length()) - step_) * 0.5)
func _init() -> void: fov = FOV; near = 0.2; far = 220.0
func cut(ball: Vector3) -> void: push_t = 9.0; eased = 0.0; seat = Vector3.INF; goes = Vector3.INF; at = _keep(Vector3(ball.x, 0.6, ball.z), dist, 2.0); at_v = Vector3.ZERO; dist_v = 0.0; yaw = 0.0; pitch = PITCH - FAR_TILT * far_side(at.z)
func push_in(where: Vector3, k: float, quick := 1.0) -> void: push = k; push_t = 0.0; push_at = where; push_s = quick
## A penalty (CR-223): from behind him and to the side of the buttons, so that he stands on the left of the goal and not before it. It stands still, for he aims by what he sees.
const PEN_FOV := 23.0; const PEN_BACK := 9.0; const PEN_UP := 1.8; const PEN_SIDE := 1.6          # degrees, m
func penalty(up: float, dt: float) -> void:
	shake *= exp(-dt * 6.0); var j := Vector3(0, randf_range(-1, 1), randf_range(-1, 1)) * shake * shake_scale * 0.20; fov = PEN_FOV
	look_at_from_position(Vector3(-PEN_BACK * up, PEN_UP, PEN_SIDE * up * signf(buttons + 0.1)) + j, Vector3(FbPitch.HALF_L * up, 0.75, 0.0))
static func basis_of(y: float, p := PITCH) -> Basis: return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -p)
## The far touchline (CR-123). It is further away than the near one, and men who stand there are in the upper part of the picture: with one look for the whole pitch they were small, right under the scoreboard, over a lower half of empty ground.
const FAR_Z := -6.4                          # m: so far out it looks; the touchline is at -7.5
const FAR_TILT := 0.17                       # rad flatter: the depth of the pitch takes less of the picture and a man more, so he can stand lower without anybody nearer losing his feet
const NEARER := Vector2(1.6, 0.6); const NEARER_SQ := Vector2(2.6, 0.9)          # how fast it comes in again: the share it catches up in a second, and of ZOOM_V. A tablet has to go back further for the same things, so it comes in sooner, or the ball stays small (CR-209)
const SQUARER := 1.2                         # m nearer than that on a tablet at any time: the play goes out to the wings more since there are crosses (CR-204), and ball and men became too small
const FAR_CLOSER := 2.4                      # m it goes back less for the others, on a wide screen; a squarer one has no room for that
var pitch := PITCH
## 0..1: how far the play is at the far side.
static func far_side(z: float) -> float: return smoothstep(1.5, 6.0, -z)
## Not further out over the boards than it has to be.
static func _keep(p: Vector3, d: float, asp: float) -> Vector3:
	var half := d * tan(deg_to_rad(FOV * 0.5)) * asp; var x := maxf(FbPitch.HALF_L + 1.6 - half * 0.72, 0.0); return Vector3(clampf(p.x, -x, x), p.y, clampf(p.z, FAR_Z, 4.4))

const AHEAD := 0.25                          # s: it follows that much late, so it aims that much ahead
const TALL := 1.78
var own := false                             # me is a man somebody plays, not the ball
var fits := true                             # ball and own man are both in the free part
var last := [Vector2i.ZERO, Vector2i.ZERO]   # the parts they were in, without and with the goal: it does not change its mind for nothing
## The goal he plays at (CR-086). It is at the end where the buttons are: who shoots has to see it, so near it both posts and the bar are kept clear of the thumbs as well, as long as ball and own man are.
const SHOOTS := 14.0                         # m from the goal: from here on the picture gets ready for it
const COUNTS := 12.0                          # and from here it matters more than his own man who is far behind, and the picture goes back as far as the goal needs: a shot from 11 m was over before it had (CR-231)
const THEIRS := 9.0                          # and from here while the others have the ball: who wins it this near shoots at once, further out he would only be drawn smaller
const MINE := 10.0                           # m from my own goal: from here on the others can shoot at it (CR-209)
const ALONE := 12.0                          # m between ball and own man: about two seconds of running. Nearer than that he can still take part, and only a shot on a tablet leaves him out
const GOAL_FAR := 17.5                       # it goes back no further than this for the goal; as far as it can on a squarer picture, which is a bigger one as well
const WING := 4.0                            # m from the middle line: from out here a cross comes next (CR-204), so the goal has to be in the picture even if that is a wider one
var mouth: Array[Vector3] = []               # its corners while his team can shoot or has shot, else empty
var aimed := 0.0                             # 0..1: how far the picture is the one with the goal in it
var over := Vector3.ZERO; var over_d := 0.0  # what is different in that one
var counts := false                          # it is not only getting ready: his team has shot, or has the ball where one shoots
var shot := false                            # and the ball is on its way
var guard := false                           # it is my own goal, and they are near it (CR-209): the picture hurries as for a shot, but never leaves my man out
var without := false                         # his own man is left out for the goal; it stays with that until it no longer counts
var left := false                            # he was: when the ball is lost the picture hurries back to him, the player has to run at once
var bare := false                            # ball and own man are so far apart that the picture would be half empty with both clear of the thumbs
var room_for := false                        # ball, own man and goal are all three in the free part from somewhere
static func corners(x: float) -> Array[Vector3]: return [Vector3(x, 0, -FbPitch.POST_Z), Vector3(x, 0, FbPitch.POST_Z), Vector3(x, FbPitch.BAR_Y, -FbPitch.POST_Z), Vector3(x, FbPitch.BAR_Y, FbPitch.POST_Z)]
## The free part of the picture as rectangles [x from, x to, y from, y to], -1..1 from the middle, y up. What is inside one of them is clear of the thumbs.
## asp: a squarer picture has more room over the buttons, they grow with the width of it (FbTouch.unit); on a telephone it is BUTTON_Y.
static func top(asp: float) -> float: return minf(BUTTON_Y, asp * 0.46 * 1.212 - 0.99)
static func parts(thumbs_: float, buttons_: float, room := 0.0, asp := 9.0) -> Array:
	var e := EDGE - room
	if thumbs_ <= 0.0: return [[-e, e, -e, e]]
	var out := [[-STICK_X + room, BUTTON_X - room, -e, e], [-e, BUTTON_X - room, STICK_Y + room, e], [-e, e, top(asp) + room, e]]
	if buttons_ < 0.0: for r: Array in out: var a: float = r[0]; r[0] = -(r[1] as float); r[1] = -a
	return out
static func clear(p: Vector2, thumbs_: float, buttons_: float, asp := 9.0) -> bool:
	for r: Array in parts(thumbs_, buttons_, 0.0, asp): if p.x >= r[0] and p.x <= r[1] and p.y >= r[2] and p.y <= r[3]: return true
	return false
## The place to look at and the distance from which every group of points is in one free part, as near as can be to what it wants anyway: [place, distance, whether there is one].
func _frame(want: Vector3, d0: float, asp: float, groups: Array, most := FARTHEST, mem := 0) -> Array:
	var b := basis_of(yaw, pitch); var th := tan(deg_to_rad(FOV * 0.5)); var rs := parts(thumbs, buttons, ROOM, asp); var best := INF; var out := [want, d0, false]; var pick := Vector2i.ZERO; var seen: Array = []; var n := rs.size()
	for g: Array in groups: seen.append(g.map(func(p: Vector3) -> Vector3: var q := p - want; return Vector3(q.dot(b.x), q.dot(b.y), -q.dot(b.z))))          # right, up, away
	var d := d0
	while d <= most + 0.01 and (d - d0) * BACK < best:
		for i in n:
			for j in (n if groups.size() > 1 else 1):
				var x0 := -INF; var x1 := INF; var y0 := -INF; var y1 := INF
				for k in groups.size():
					var r: Array = rs[i if k == 0 else j]
					for q: Vector3 in seen[k]: var h := maxf(d + q.z, 2.0) * th; x0 = maxf(x0, q.x - r[1] * h * asp); x1 = minf(x1, q.x - r[0] * h * asp); y0 = maxf(y0, q.y - r[3] * h); y1 = minf(y1, q.y - r[2] * h)
				if x0 > x1 or y0 > y1: continue
				var s := Vector2(clampf(0.0, x0, x1), clampf(0.0, y0, y1)); var c := s.length() + (d - d0) * BACK - (0.6 if Vector2i(i, j) == last[mem] else 0.0); c += maxf(outside(want + b.x * s.x + b.y * s.y, d, b, th) - BARE, 0.0) * BARE_COST
				if c < best: best = c; out = [want + b.x * s.x + b.y * s.y, d, true]; pick = Vector2i(i, j)
		d += 0.5
	if out[2]: last[mem] = pick
	return out
const BARE := 0.30                           # so much of the height, from the lower edge up, may be ground outside the near touchline (CR-152)
const BARE_COST := 150.0                      # m for all of it: with the ball in a near corner, under the buttons, it moves over to the side and not down, where there is nothing to see
static func outside(place: Vector3, d: float, b: Basis, th: float) -> float: var q := Vector3(place.x, 0.0, FbPitch.HALF_W) - place; return clampf((q.dot(b.y) / (maxf(d - q.dot(b.z), 2.0) * th) + 1.0) * 0.5, 0.0, 1.0)
## None of these places is under a thumb or out of the picture as it is now: the corners of the goal he plays at, his own man from head to foot.
func _open(l: Array[Vector3], asp: float, th: float) -> bool:
	var o := basis_of(yaw, pitch)
	for c in l: var q := (c - at) * o; q.z -= dist; if q.z > -0.1 or not clear(Vector2(q.x / (-q.z * th * asp), q.y / (-q.z * th)), thumbs, buttons, asp): return false
	return true
## The scoreboard as FbHud draws it, on a screen stretched from 1280 x 720: half its width and its lower edge, in -1..1 from the middle.
static func board(asp: float) -> Vector2: var h := maxf(720.0, 1280.0 / asp); return Vector2(268.0 / (h * asp * 0.5), 1.0 - 68.0 / (h * 0.5))
const BOARD_ROOM := 0.05
var strip := Vector2.ZERO                    # while a lesson is shown to the left of the board: from where to where, -1..1; as high as the board
var men: Array[Vector3] = []                 # who must not be cut by it: where they stand and where they will be in AHEAD
const FLOOR := 0.95                          # feet stay above this
const BOARD_BACK := 3.0                      # m it goes back for it on a wide screen
## The men at the far side stand under the scoreboard, those at the near side lose their feet at the lower edge (CR-086): the picture moves up or down until heads and feet are both clear, as far as what must be clear of the thumbs stays so.
## If there is no such height it also goes back a little; on a squarer screen it does not, everybody is small already. And if that is not enough, because the ball is in one corner and the own man beside the thumbs in the other, up to 2 m to the side.
func _under(want: Vector3, d0: float, asp: float, who: Array[Vector3], must: Array) -> Array:
	var b := basis_of(yaw, pitch); var th := tan(deg_to_rad(FOV * 0.5))
	var held := must.filter(func(p: Vector3) -> bool: var q := p - want; var h := maxf(d0 - q.dot(b.z), 2.0) * th; return clear(Vector2(q.dot(b.x) / (h * asp), q.dot(b.y) / h) * 1.03, thumbs, buttons, asp))
	var out := _level(want, d0, asp, who, held, [1.0, 0.85, 0.7, 0.55, 0.4, 0.25])
	if out[2] or asp <= 1.7: return out
	var inside := who.filter(func(p: Vector3) -> bool: var q := p - want; return absf(q.dot(b.x)) < 0.95 * maxf(d0 - q.dot(b.z), 2.0) * th * asp)
	for x: float in [-1.0, 1.0, -2.0, 2.0]:
		var to := want + b.x * x; var got := _level(to, d0, asp, who, held, [1.0]); if not got[2]: continue
		if inside.all(func(p: Vector3) -> bool: var q := p - to; return absf(q.dot(b.x)) < 0.98 * maxf(got[1] - q.dot(b.z), 2.0) * th * asp): return got          # nobody is lost at the other edge for it
	return out          # not all of it: as good as it gets from there
## [where to look, how far back, is it all of it]
func _level(want: Vector3, d0: float, asp: float, who: Array[Vector3], held: Array, parts: Array) -> Array:
	var b := basis_of(yaw, pitch); var th := tan(deg_to_rad(FOV * 0.5)); var edge := board(asp); var out: Array = [want, d0, false]
	var on := func(p: Vector3, up: float, d: float) -> Vector2: var q := p - want; var h := maxf(d - q.dot(b.z), 2.0) * th; return Vector2(q.dot(b.x) / (h * asp), (q.dot(b.y) - up) / h) * 1.03
	for back_ in (int(BOARD_BACK) + 1 if asp > 1.7 else 1):
		var d := minf(d0 + back_, maxf(FARTHEST, d0)); var least := -INF; var most := INF          # how far up it has to move for the heads, how far it may for the feet
		for m: Vector3 in who:
			var q := m - want; var h := maxf(d - q.dot(b.z), 2.0) * th; var x := absf(q.dot(b.x)) / (h * asp); if x > 1.0: continue
			var sx := q.dot(b.x) / (h * asp); var off := smoothstep(edge.x + 0.03, edge.x + 0.12, x); if strip.y > strip.x: off = minf(off, smoothstep(0.03, 0.12, maxf(strip.x - sx, sx - strip.y)))          # 0 under it, 1 beside it
			var h2 := maxf(d - (q + Vector3.UP * TALL).dot(b.z), 2.0) * th; least = maxf(least, (q + Vector3.UP * TALL).dot(b.y) - lerpf(edge.y - BOARD_ROOM, 1.4, off) * h2); most = minf(most, q.dot(b.y) + FLOOR * h)
		var fit := least <= most; var s := clampf(0.0, least, most) if fit else (least + most) * 0.5
		out = [want, d, false]
		for k: float in parts:
			if held.all(func(p: Vector3) -> bool: return clear(on.call(p, s * k, d), thumbs, buttons, asp)):
				out = [want + b.y * s * k, d, k == 1.0 and fit]; if out[2]: return out
				break
	return out
const BACK := 1.6                            # going back a metre is worth moving over so many
## ball, ball_v: as drawn, m and m/s; me: the player's man or the ball; ways: 1 when his team attacks +x; seen: the others who matter.
func step(ball: Vector3, ball_v: Vector3, me: Vector3, me_v: Vector3, seen: Array[Vector3], asp: float, dt: float) -> void:
	if dt <= 0.0: return
	push_t += dt * push_s; shake *= exp(-dt * 6.0)
	var lead := Vector3(ball_v.x, 0, ball_v.z) * 0.32 + Vector3(me_v.x, 0, me_v.z) * 0.16; lead = lead.limit_length(3.2)
	var want := ball * 0.62 + me * 0.38 + lead; want.y = 0.6 + clampf(ball.y - 1.2, 0.0, 3.0) * 0.45
	# how far back: the ball and the own man must be in it, the others if that does not make everybody small
	var th := tan(deg_to_rad(FOV * 0.5)); var b := basis_of(yaw, pitch); var f := -b.z; var need := NEAR; var soft := NEAR; var mid_ := want if asp > 1.7 else Vector3((ball.x + me.x) * 0.5, want.y, (ball.z + me.z) * 0.5)          # a tablet is narrower: it goes back only as far as the two need when it looks between them (_frame moves it there)
	for i in seen.size() + 2:
		var q: Vector3 = (ball if i == 0 else me + Vector3.UP if i == 1 else seen[i - 2] + Vector3.UP * 0.9) - (mid_ if i < 2 else want); var x := absf(q.dot(b.x)); var y := absf(q.dot(b.y)); var d := maxf(x / (th * asp * ((0.70 if asp > 1.7 else EDGE - ROOM) if i < 2 else 0.88)), y / (th * (0.72 if i < 2 else 0.88))) - q.dot(f)
		if i < 2: need = maxf(need, d)
		else: soft = maxf(soft, d)
	var far_ := clampf(maxf(need, minf(soft, lerpf(NEAR, FAR, 0.62) - (FAR_CLOSER * far_side(want.z) if asp > 1.7 else SQUARER))), NEAR, FAR)
	if follow >= 0: want = me + Vector3(0, 0.9, 0); far_ = 7.6
	want = _keep(want, far_, asp)
	if follow < 0:
		var bv := (Vector3(ball_v.x, 0, ball_v.z) * AHEAD).limit_length(2.4); if ball.y > 0.4: bv.y = clampf(maxf(ball.y + ball_v.y * AHEAD - 4.9 * AHEAD * AHEAD, 0.11) - ball.y, -1.4, 1.0)          # a ball that drops is behind the thumbs before the picture has followed
		var mv := Vector3(me_v.x, 0, me_v.z) * AHEAD
		var both: Array = [[ball, ball + bv], [me, me + Vector3.UP * TALL, me + mv, me + mv + Vector3.UP * TALL]] if own else [[ball, ball + bv]]
		var got := _frame(want, far_, asp, both)
		if not got[2] and own: var mid := _keep((ball + me) * 0.5 + Vector3(0, 0.6, 0), FARTHEST, asp); var both_ends := absf((me - ball).dot(b.x)) < FARTHEST * th * asp * 1.90; got = _frame(mid if both_ends else want, FARTHEST if both_ends else far_, asp, [[ball, ball + bv]])          # the two do not fit: the ball stays. As long as both are in the picture from as far as it goes it remains there, or it would go in and out from tick to tick; further apart than that the overlay shows where his man is
		fits = got[2]
		if own and fits:          # clear of the thumbs, both of them, but over half a picture of nothing: then only the ball has to be, and he stands near the edge (CR-152)
			var o_ := outside(got[0], got[1], b, th); bare = o_ > (BARE if bare else BARE + 0.06)
			if bare: got = _frame(want, FARTHEST, asp, [[ball, ball + bv]]); fits = false
		else: bare = false
		var there := false; room_for = false
		if mouth.is_empty(): without = false
		else:
			var all := both.duplicate(); all[0] = (both[0] as Array) + (mouth as Array); var wide := asp > 1.7; if own and not wide: all[1] = [me, me + Vector3.UP * TALL]          # a tablet has no room for where he will be as well
			var wing := (counts or guard) and absf(ball.z) > WING; var far_off := own and Vector2(me.x - ball.x, me.z - ball.z).length() > ALONE
			var g := _frame(want, far_, asp, all, GOAL_FAR if wide and not counts and not far_off and not wing else FARTHEST + (0.0 if wide else 3.0 if wing or guard else 1.5 if counts else 0.3), 1) if fits else [want, far_, false]; room_for = g[2]
			without = own and (counts or guard and not wide) and (without or not g[2] and (far_off or not wide and Vector2(me.x - ball.x, me.z - ball.z).length() > 5.5) or not wide and shot and (not g[2] or (g[1] as float) > dist + 2.0))          # he is far behind and all three do not fit from as far back as the camera goes. A tablet is narrower: there a shot is over before the picture has gone back
			if without:          # his own man is far behind and a team-mate shoots: then the ball and the goal, the overlay shows where his man is
				var there_ := ball * 0.7 + (mouth[0] + mouth[1]) * 0.15; there_.y = want.y; g = _frame(want if wide else there_, far_ if wide else NEAR + 1.5, asp, [all[0]], FARTHEST, 1)          # on a phone it moves only as far as the goal needs: he is just outside, and soon back
				if shot and not g[2]:          # from too far away for both: the ball, and as much of the way to the goal as goes with it, or the picture would turn back in the middle of the shot
					for k: float in [0.94, 0.88, 0.8, 0.7, 0.55, 0.4]:
						var way: Array = (both[0] as Array).duplicate(); for c in mouth: way.append(Vector3(lerpf(ball.x, c.x, k), c.y, c.z))
						g = _frame(there_, NEAR + 1.5, asp, [way], FARTHEST, 1); if g[2]: break
			if without: left = true
			there = g[2] and (counts or guard or outside(g[0], g[1], b, th) < BARE + 0.05); if there: over = (g[0] as Vector3) - (got[0] as Vector3); over_d = (g[1] as float) - (got[1] as float)
		aimed = move_toward(aimed, 1.0 if there else 0.0, dt * ((15.0 if counts or guard else 4.0) if there else 15.0 if left else 1.6)); left = left and aimed > 0.0; var e := smoothstep(0.0, 1.0, aimed); want = got[0] + over * e; far_ = got[1] + over_d * e
		var must: Array = [ball, ball + bv]; must.append_array(both[1] if own and fits and not without else []); must.append_array(mouth if there else []); var low := _under(want, far_, asp, men, must); want = low[0]; far_ = low[1]
		if shot and asp <= 1.7: far_ = maxf(far_, minf(dist, FARTHEST))          # not nearer while the ball is on its way: that pushes the goal out of a narrow picture before it has moved over (CR-231)
	else: aimed = 0.0; without = false
	var kick := push * smoothstep(0.0, 0.50, push_t) * (1.0 - smoothstep(0.75, 1.65, push_t)) * clampf(shake_scale, 0.0, 1.0)
	look = {"at": want, "dist": far_}
	# a spring without a swing, with limits
	if follow < 0 and thumbs > 0.0:          # a hard shot is under the buttons before the picture has followed it: until it is out again the picture moves over and goes back with less delay
		var q := (ball - at) * basis_of(yaw, pitch); q.z -= dist; late = move_toward(late, 0.0 if clear(Vector2(q.x / (-q.z * th * asp), q.y / (-q.z * th)), thumbs, buttons, asp) and _open(mouth, asp, th) and (not own or without or not fits or _open([me, me + Vector3.UP * TALL], asp, th)) else 1.0, dt * 8.0)
	else: late = 0.0
	var w := lerpf(7.5, W_LATE, late); var a := ((want - at) * w * w - at_v * 2.0 * w).limit_length(lerpf(TOP_A, A_LATE, late)); at_v = (at_v + a * dt).limit_length(lerpf(TOP_V, V_LATE, late)); at += at_v * dt
	var back := far_ > dist; var near_ := NEARER if asp > 1.7 else NEARER_SQ
	var d := move_toward(dist, lerpf(dist, far_, 1.0 - exp(-dt * (lerpf(6.0, 12.0, late) if back else near_.x))), (lerpf(ZOOM_V * 2.4, ZOOM_LATE, late) if back else ZOOM_V * near_.y) * dt); dist_v = move_toward(dist_v, (d - dist) / dt, ZOOM_A * dt); dist += dist_v * dt; yaw = lerpf(yaw, clampf(-at.x / FbPitch.HALF_L, -1.0, 1.0) * SIDE, 1.0 - exp(-dt * 2.0)); pitch = lerpf(pitch, PITCH - FAR_TILT * far_side(at.z), 1.0 - exp(-dt * 2.0))
	var o := basis_of(yaw, pitch)
	if hero == Vector3.INF and keep.size() and kick > 0.0:          # a little nearer to what has happened, as long as he sees what he plays with
		var room := 0.0
		for i in 7:
			var k_ := kick * (1.0 - i / 6.0); var e := at.lerp(push_at, k_ * 0.55) + o.z * dist * (1.0 - 0.38 * k_); var in_ := true
			for w_: Vector3 in keep: var q := (w_ - e) * o; in_ = in_ and q.z < -0.1 and clear(Vector2(q.x / (-q.z * th * asp), q.y / (-q.z * th)) * 1.04, thumbs, buttons, asp)
			if in_: room = k_; break
		kick = room
	if hero != Vector3.INF and kick > 0.0:          # as near to the net as it can come without losing the man who has scored
		var free := 0.0
		for i in 9:
			var k_ := kick * (1.0 - i / 8.0); var e := at.lerp(push_at, k_ * 0.55) + o.z * dist * (1.0 - 0.38 * k_); var in_ := true
			for y: float in [0.0, TALL + 0.35]: var q := (hero + Vector3(0, y, 0) - e) * o; in_ = in_ and absf(q.x) < -q.z * th * asp * HERO and absf(q.y) < -q.z * th * HERO
			if in_: free = k_; break
		kick = minf(kick, free)
	eased = move_toward(eased, kick, dt * 5.0); kick = eased
	var p := at.lerp(push_at, kick * 0.55); var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake_scale * 0.30
	var to := p + o.z * dist * (1.0 - 0.38 * kick); seat = to if seat == Vector3.INF else seat + _catch((to - seat) / dt, (to - goes) / dt, BRAKE * dt).limit_length(TOP) * dt; goes = to          # going in to the net and over to the scorer at once was a jump
	transform = Transform3D(o, seat + j)
