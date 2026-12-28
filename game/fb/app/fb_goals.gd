class_name FbGoals
## What the player of football is working towards (CR-087), as Goals has it for basketball.
static func next() -> Dictionary:
	var D := FbCareer.d(); var se: Dictionary = D.season
	if not se.is_empty(): return {"icon": "cup", "title": FbText.s("hub.league"), "text": FbText.s("hub.league_on", [FbCareer.district(se.d), FbText.s("lg.final") if int(se.round) == FbCareer.FINAL else FbText.s("lg.next", [int(se.round) + 1])]), "have": int(se.round), "need": FbCareer.FINAL + 1, "go": "fb_league"}
	for i in FbCareer.DISTRICTS.size():
		var n := int(D.league.get(str(i), 0)); if FbCareer.open_district(i) and n < 3: return {"icon": "cup", "title": FbText.s("aim.district", [FbCareer.district(i)]), "text": FbText.s("hub.league_new"), "have": n, "need": 3, "go": "fb_league"}
	if D.feats.size() < FbCareer.FEATS.size(): return {"icon": "medal", "title": FbText.s("hub.feats"), "text": FbText.s("aim.feats"), "have": D.feats.size(), "need": FbCareer.FEATS.size(), "go": "fb_feats"}
	var best := FbHold.best(); return {"icon": "crown", "title": Tx.s("menu.hold"), "text": Tx.s("menu.hold_sub", [best]), "have": best, "need": best + 1, "go": "fb_hold"}          # there is always one more team (CR-206)
