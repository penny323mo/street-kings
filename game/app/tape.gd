class_name Tape
extends RefCounted
## What decided the match for the player, from public match events only: up to three findings, each with a moment to watch (docs/00 §6).
var shots: Array = []                      # the player's shots {tick, tc, ms, c, made, three, kind}
var lost: Array = []                       # ticks where the player lost the ball to a steal
var against: Array = []                    # baskets by the man the player guards
var good: Array = []                       # assists
func note(e: Dictionary, s: MatchSim) -> void:
	match e.type:
		"SHOT": if e.who == 0: shots.append({"tick": s.tick, "tc": e.tc, "ms": e.ms, "c": e.c, "made": false, "three": e.pts == 3, "kind": e.kind})
		"BASKET":
			if e.who == 0 and not shots.is_empty() and s.tick - shots[-1].tick < 240: shots[-1].made = true
			elif e.get("assist", -1) == 0: good.append(s.tick)
			elif e.who >= 0 and s.players[e.who].team != s.players[0].team and s.matchup(s.players[0]).id == e.who: against.append(s.tick)
		"STEAL": if e.get("on", -1) == 0: lost.append(s.tick)
## [{t: title, d: advice, tick}], most important first.
func findings() -> Array:
	var out: Array = []; var jump := shots.filter(func(x: Dictionary) -> bool: return x.kind == PlayerSim.Act.SHOT); var miss := jump.filter(func(x: Dictionary) -> bool: return not x.made)
	var late := miss.filter(func(x: Dictionary) -> bool: return x.tc == 2 and x.ms > 0.0); var early := miss.filter(func(x: Dictionary) -> bool: return x.tc == 2 and x.ms < 0.0); var cont := miss.filter(func(x: Dictionary) -> bool: return x.c > 0.45)
	var add := func(w: float, t: String, d: String, tick: int) -> void: out.append({"w": w, "t": t, "d": d, "tick": tick})
	if late.size() >= 2 and late.size() >= early.size(): add.call(late.size() * 1.1, "出手偏遲 %d 次" % late.size(), "平均遲 %d 毫秒。升到最高點前就放手。" % roundi(_mean(late)), late[-1].tick)
	elif early.size() >= 2: add.call(early.size() * 1.1, "出手偏早 %d 次" % early.size(), "平均早 %d 毫秒。按住投籃鍵久一點。" % roundi(-_mean(early)), early[-1].tick)
	if cont.size() >= 2: add.call(cont.size() * 1.0, "受干擾出手 %d 次不中" % cont.size(), "先點一下投籃做假動作，或者傳給沒有人防守的隊友。", cont[-1].tick)
	if lost.size() >= 1: add.call(lost.size() * 1.3, "被抄走 %d 次" % lost.size(), "對手貼近時用花式換手，把球帶到遠離他的一邊。", lost[-1])
	if against.size() >= 2: add.call(against.size() * 0.9, "你看管的人入了 %d 球" % against.size(), "站在他和籃框之間，用防守鍵貼近，出手一刻才起跳。", against[-1])
	if good.size() >= 2: add.call(good.size() * 0.5, "助攻 %d 次" % good.size(), "吸引協防後傳球很有效，繼續這樣打。", good[-1])
	var hit := shots.filter(func(x: Dictionary) -> bool: return x.made and x.tc == 0)
	if hit.size() >= 1: add.call(0.4 + 0.3 * hit.size(), "完美出手入球 %d 次" % hit.size(), "記住這個節奏。", hit[-1].tick)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w > b.w); return out.slice(0, 3)
func _mean(l: Array) -> float:
	var s := 0.0
	for x: Dictionary in l: s += x.ms
	return s / maxf(l.size(), 1.0)
