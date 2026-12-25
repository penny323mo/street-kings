class_name ShootField
extends RefCounted
## The three others of a shooting contest (CR-066). They shoot before the player, by the same rules and with the same physics, for a few milliseconds of every picture.
const ERR := [95.0, 75.0, 58.0, 44.0, 32.0]          # standard deviation of the release in ms, by level
var me := ""
var level := 1
var ids: Array = []
var turns: Array = []
var mine := {}                             # {pts, got} of the player when his turn is over
func _init(me_: String, level_: int, seed_: int) -> void:
	me = me_; level = clampi(level_, 0, ERR.size() - 1); var rng := RandomNumberGenerator.new(); rng.seed = seed_; var twin := MyPlayer.look() if me == MyPlayer.ID else me
	var l := Roster.LIST.filter(func(c: Dictionary) -> bool: return c.id != twin); l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.three > b.three)
	ids = [l.pop_front().id]          # the best shooter of the others always comes
	while ids.size() < 3 and not l.is_empty(): var k := rng.randi() % l.size(); ids.append(l[k].id); l.remove_at(k)
	for i in ids.size(): turns.append(Shootout.Turn.new(Roster.by_id(ids[i]), ERR[level], rng.randi() % 100000))
func done() -> bool: return turns.all(func(u: Shootout.Turn) -> bool: return u.sim.phase == MatchSim.Phase.OVER)
## All three go on side by side, so that one can watch the scores rise.
func work(ms: float) -> void:
	var t0 := Time.get_ticks_usec()
	while not done():
		for u: Shootout.Turn in turns: for _i in 6: if u.step(): break
		if Time.get_ticks_usec() - t0 > ms * 1000.0: return
static func golds(got: Array) -> int:
	var n := 0; for r: Array in got: n += int(r.size() == Shootout.PER and r[-1] == 2)
	return n
## [{id, pts, got, me}], the best first. Level on points: more gold balls; still level: the player, who shot last and knew what he needed.
func table() -> Array:
	var o := []; for i in ids.size(): o.append({"id": ids[i], "pts": turns[i].sim.contest.pts, "got": turns[i].sim.contest.got, "me": false})
	if not mine.is_empty(): o.append({"id": me, "pts": mine.pts, "got": mine.got, "me": true})
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.pts != b.pts: return a.pts > b.pts
		if golds(a.got) != golds(b.got): return golds(a.got) > golds(b.got)
		return a.me and not b.me)
	return o
func best() -> int: return turns.reduce(func(m: int, u: Shootout.Turn) -> int: return maxi(m, u.sim.contest.pts), 0)
func rank() -> int: return table().find_custom(func(r: Dictionary) -> bool: return r.me) + 1
