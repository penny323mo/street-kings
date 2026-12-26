class_name Goals
## What the player is working towards (CR-087): one thing at a time, always something that can be reached soon. {icon, title, text, have, need, go, ctx}.
static func next() -> Dictionary:
	if not SaveGame.data.flags.tutorial: return {"icon": "book", "title": Tx.s("menu.tutorial"), "text": Tx.s("menu.tutorial_sub"), "have": 0, "need": 1, "go": "tutorial"}
	var st := Career.stars(); var to := unlock(st); var i := stage()
	if not to.is_empty() and i >= 0: return {"icon": to.icon, "title": to.title, "text": Tx.s("aim.by_road", [Tx.s("stage." + str(i))]), "have": st, "need": to.need, "go": "stage", "ctx": i}
	if i >= 0: return {"icon": "road", "title": Tx.s("aim.road"), "text": Tx.s("aim.by_road", [Tx.s("stage." + str(i))]), "have": _road(), "need": Career.STAGES.size() * 3, "go": "stage", "ctx": i}
	var n: int = SaveGame.data.challenges.size()
	if n < Career.CHALLENGES.size(): return {"icon": "medal", "title": to.title if not to.is_empty() else Tx.s("menu.challenges"), "text": Tx.s("aim.by_chal"), "have": n, "need": Career.CHALLENGES.size(), "go": "challenges"}
	return {"icon": "crown", "title": Tx.s("menu.hold"), "text": Tx.s("menu.hold_sub", [SaveGame.data.htc.best]), "have": int(SaveGame.data.htc.best), "need": int(SaveGame.data.htc.best) + 1, "go": "htc"}
## What a match did to the goal: the card as it is shown when the match is over. was: next() before the match. from: how much of the bar was full; done: it was reached, now_ is the one after it.
static func moved(was: Dictionary, now_: Dictionary) -> Dictionary:
	var r := now_.duplicate(); r["from"] = clampf(float(was.have) / maxf(was.need, 1.0), 0.0, 1.0)
	if was.title == now_.title and was.need == now_.need: return r
	r = was.duplicate(); r.have = r.need; r["from"] = clampf(float(was.have) / maxf(was.need, 1.0), 0.0, 1.0); r["done"] = true; r["then"] = now_; return r
## The nearest thing that stars open: a court or a ball.
static func unlock(st: int) -> Dictionary:
	var best := {}
	for c: String in Career.COURT_NEED: if Career.COURT_NEED[c] > st and (best.is_empty() or Career.COURT_NEED[c] < best.need): best = {"icon": "map", "title": Tx.s("aim.court", [Tx.s("court." + c)]), "need": Career.COURT_NEED[c]}
	for b: Dictionary in Career.BALLS: if b.need > st and (best.is_empty() or b.need < best.need): best = {"icon": "ball", "title": Tx.s("aim.ball", [Tx.s("ball." + b.id)]), "need": b.need}
	return best
## The stage to play next: the first that is not done, else the first with a star missing. -1: all of them are.
static func stage() -> int:
	for want: int in [1, 3]:
		for i in Career.STAGES.size(): if Career.open_stage(i) and int(SaveGame.data.career.get(str(i), 0)) < want: return i
	return -1
static func _road() -> int:
	var n := 0
	for i in Career.STAGES.size(): n += int(SaveGame.data.career.get(str(i), 0))
	return n
