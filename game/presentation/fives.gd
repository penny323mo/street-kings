class_name Fives
## Two of the same side who come by each other after their basket slap hands (CR-201). The match says who comes to whom (MatchSim._meet); here is only what is drawn of it. Once a basket.
const FROM := 0.30                           # s after the basket: the net first
const LAST := 3.0                            # and no later than this
const UP := 0.32                             # s for the arms to come up
const STAY := 0.06                           # s palm on palm
const LATE := 0.80                           # s: who has not met by then lets it be
const FAR := 1.55                            # no further: two arms
const LEVEL := [0.99, 0.80]                  # of the height of the smaller one: where the hands meet, close by and as far as they reach
var since := INF
var team := 0
var pair: Array[int] = []
var hand := [1, 1]
var u := 0.0
var off := Vector3.ZERO                      # where they really meet: the shorter arm does not reach as far
var met := -1.0                              # s since the palms met
var claps := 0
var start := []                             # where each hand was when it set out: [place beside him, palm, fingers]
var clap := Callable()                       # (where, side)
func basket(e: Dictionary) -> void: _drop([]); since = 0.0; team = e.team
func over(anims: Array) -> void: _drop(anims); since = INF
func _drop(anims: Array) -> void:
	for i in pair: if i < anims.size(): anims[i].five = {}
	pair = []; u = 0.0; met = -1.0; off = Vector3.ZERO
static func idle(m: MatchSim, p: PlayerSim) -> bool: return p.act in [PlayerSim.Act.NONE, PlayerSim.Act.LAND] and not p.air and m.owner != p.id and not (m.picker == p.id and not m.tossed and Court.flat(m.ball.pos).distance_to(p.pos) < 1.6) and not (m.tossed and m.handler(m.next_offense).id == p.id) and p.refuses <= 0
## v: whose match it is, a: part of the tick, dt: s since the last picture.
func step(m: MatchSim, run: MatchRunner, anims: Array, a: float, dt: float) -> void:
	if since == INF: return
	since += dt
	if m.phase not in [MatchSim.Phase.DEAD, MatchSim.Phase.CHECK] or since > LAST + LATE: over(anims); return
	if pair.is_empty():
		if since >= FROM and since <= LAST: _find(m, run, anims, a)
		if pair.is_empty(): return
	u += dt; var p := m.players[pair[0]]; var q := m.players[pair[1]]; var at := [run.pos_of(p.id, a), run.pos_of(q.id, a)]; var d: Vector3 = at[1] - at[0]; d.y = 0.0; var l := d.length(); var n := d / maxf(l, 0.01)
	if met >= 0.0: met += dt
	if met > STAY or not p.id in m.friends or not idle(m, p) or not idle(m, q) or l > (FAR + 0.40 if u > UP else 3.4) or met < 0.0 and (u > LATE or not _before(p, n) or not _before(q, -n)): over(anims); return
	var mid: Vector3 = (at[0] as Vector3).lerp(at[1], p.data.height / (p.data.height + q.data.height)); mid.y = minf(p.data.height, q.data.height) * lerpf(LEVEL[0], LEVEL[1], smoothstep(1.0, FAR, l)); var back := 0.13 * (1.0 - smoothstep(UP * 0.55, UP, u)) if met < 0.0 else 0.0
	if u > UP * 0.6: off = (off + ((anims[pair[0]].palm(hand[0]) + anims[pair[1]].palm(hand[1])) * 0.5 - mid - off) * minf(dt * 14.0, 1.0)).limit_length(0.16)
	mid += off
	for k in 2:
		var to := n if k == 0 else -n; var o: PlayerSim = [q, p][k]; var way := smoothstep(0.0, UP * 0.9, u); var s: Array = start[k]; var up := (Vector3.UP + to * 0.22).normalized()
		anims[pair[k]].five = {"k": hand[k], "at": (at[k] + (s[0] as Vector3).rotated(Vector3.UP, [p, q][k].face)).lerp(mid - to * back, way), "to": to, "n": _turn(s[1], to, way), "f": _turn(s[2], up, way), "w": way, "eyes": Vector3(at[1 - k].x, o.data.height * 0.92, at[1 - k].z)}
	if met < 0.0 and u >= UP * 0.8 and l <= FAR + 0.10 and anims[pair[0]].palm(hand[0]).distance_to(anims[pair[1]].palm(hand[1])) < 0.10: met = 0.0; claps += 1; if clap.is_valid(): clap.call(mid, p.team)
## Whoever is not behind his back.
static func _before(p: PlayerSim, n: Vector3) -> bool: return n.dot(Vector3(sin(p.face), 0.0, cos(p.face))) > -0.35
static func _turn(from: Vector3, to: Vector3, w: float) -> Vector3: var v := from.lerp(to, w); return v.normalized() if v.length() > 0.05 else to
func _find(m: MatchSim, run: MatchRunner, anims: Array, a: float) -> void:
	if m.friends.size() < 2: return
	var p := m.players[m.friends[0]]; var q := m.players[m.friends[1]]; if not idle(m, p) or not idle(m, q): return
	var e := q.pos - p.pos + (q.vel - p.vel) * UP; var n := Vector3(e.x, 0.0, e.y).normalized(); if e.length() > FAR or not _before(p, n) or not _before(q, -n): return
	pair = [p.id, q.id]; hand = [_which(p, n), _which(q, -n)]; u = 0.0; met = -1.0; start = []
	for k in 2:
		var an: Animator = anims[pair[k]]; var o := m.players[pair[k]]; var h: int = hand[k]; var led: bool = an.ik_w[h] > 0.3; var f: Vector3 = an.ik_f[h] if led else Vector3.DOWN; var rt := o.right() * (-1.0 if h else 1.0)
		start.append([(an.wrist_at(h) + f * 0.085 * o.data.height / 1.85 - run.pos_of(o.id, a)).rotated(Vector3.UP, -o.face), an.ik_n[h] if led else Vector3(rt.x, 0.0, rt.y), f])
## The hand on his side; the right one when he stands before him.
static func _which(p: PlayerSim, n: Vector3) -> int: return 0 if Vector2(n.x, n.z).dot(p.right()) < -0.70 else 1
