class_name Journey
## From nobody to king of the street: one character, two sports, twelve grounds (docs/27-FREE-MODE.md). Pure data: every function takes the Dictionary that lies in the save file.
## {v, who, at: place he stands on the map, rep: {place: 0..100}, won: {"place/sport": n}, lost: {...}, kings: ["place/sport"], news: [places opened since he last saw the map], seen: [stories], fit: outfit, street: {place: where he stood}}
const V := 1
const TOP := 100
const WIN := 20                            # reputation for a win, and up to MARGIN more for a clear one
const MARGIN := 5
const LOSS := 6                            # whoever turns up and plays gets known too: nobody can get stuck
const CROWN := 30
const KING_AT := 40                        # from here the king of the ground answers a challenge
const STEPS := [0, 20, 40, 70]             # what the neighbourhood calls him: rank 0..3, 4 is the king
const RANKS := [0, 1, 3, 7, 13]            # crowns for each rank in the whole city
## Outfits (hue turn, saturation, brightness for the kit), earned with crowns; they change nothing but the look.
const FITS := [{"id": "own", "crowns": 0, "kit": [0.0, 1.0, 1.0]}, {"id": "tile", "crowns": 1, "kit": [0.55, 0.9, 1.05]}, {"id": "lantern", "crowns": 3, "kit": [0.12, 1.0, 1.05]}, {"id": "banyan", "crowns": 5, "kit": [0.33, 0.85, 0.9]}, {"id": "wave", "crowns": 8, "kit": [0.0, 0.0, 0.9]}, {"id": "gold", "crowns": 12, "kit": [0.10, 1.2, 1.15]}]
## Small stories: told once, by somebody in the street of that place, when the time has come. The words are Wx "story.<id>".
const STORIES := [{"id": "hello", "place": "tapseac", "when": "always", "by": "keeper"}, {"id": "first_win", "place": "tapseac", "when": "win", "by": "auntie"}, {"id": "first_loss", "place": "tapseac", "when": "loss", "by": "keeper"}, {"id": "both", "place": "tapseac", "when": "both", "by": "uncle"}, {"id": "crown", "place": "tapseac", "when": "crown", "by": "kid"}, {"id": "bridge", "place": "tapseac", "when": "taipa", "by": "uncle"}, {"id": "king", "place": "tapseac", "when": "king", "by": "keeper"},
	{"id": "cat", "place": "tapseac", "when": "found", "by": "cat"}, {"id": "cat_home", "place": "tapseac", "when": "cat", "by": "keeper"}]          # the cat of the poster lies somewhere in the street; who strokes it has found it

## Tales in two or three steps: [place, who tells it]; "look" is no person but a spot where he sees something himself (grounds.json look). A step comes when the one before it lies in `seen`, so the save holds a tale as far as it has come and nothing else has to be kept. The words are Wx "story.<tale>_<step>".
## The last step brings TALE reputation at its place. All tales of a place together bring less than the first rank or the next place needs: they never take the place of a match.
const TALES := {
	"paper": [["areia", "kwong"], ["tapseac", "keeper"], ["areia", "kwong"]], "boat": [["areia", "long"], ["areia", "look"], ["areia", "long"]],
	"lamp": [["guia", "hoi"], ["guia", "look"], ["guia", "hoi"]], "wash": [["guia", "choi"], ["guia", "look"], ["guia", "choi"]], "knows": [["guia", "mei"], ["guia", "hoi"], ["guia", "mei"]],
	"lake": [["saivan", "ching"], ["saivan", "look"], ["saivan", "ching"]], "late": [["saivan", "tak"], ["saivan", "ching"], ["saivan", "tak"]],
	"greet": [["kuniam", "yung"], ["kuniam", "look"], ["kuniam", "yung"]], "wind": [["kuniam", "kit"], ["kuniam", "look"], ["kuniam", "kit"]],
	"slide": [["taipa", "ming"], ["taipa", "look"], ["taipa", "ming"]], "book": [["taipa", "lam"], ["southshore", "kin"], ["taipa", "lam"]], "grass": [["southshore", "sum"], ["southshore", "look"], ["southshore", "sum"]],
	"wave": [["coloane", "fong"], ["coloane", "look"], ["coloane", "fong"]], "tide": [["coloane", "wai"], ["coloane", "look"], ["coloane", "wai"]]}
const TALE := 4
static var _all: Array[Dictionary] = []
## Every story there is: a tale that has begun comes before what somebody has to say of himself.
static func stories() -> Array[Dictionary]:
	if _all.is_empty():
		for t: String in TALES: for i: int in TALES[t].size(): _all.append({"id": "%s_%d" % [t, i + 1], "place": TALES[t][i][0], "by": TALES[t][i][1], "when": "always", "after": "%s_%d" % [t, i] if i > 0 else "", "rep": TALE if i == TALES[t].size() - 1 else 0})
		for s: Dictionary in STORIES: _all.append(s)
	return _all
static func fresh(who: String) -> Dictionary: return {"v": V, "who": who, "at": "tapseac", "rep": {}, "won": {}, "lost": {}, "kings": [], "news": [], "seen": [], "fit": "own", "street": {}}
## Whatever the save file holds becomes a legal journey: unknown places are dropped, numbers are held in their range (JSON gives floats).
static func mend(raw: Variant, who := "lok") -> Dictionary:
	var d := fresh(who); if not raw is Dictionary: return d
	var r: Dictionary = raw
	if r.get("who") is String and (r.who == MyPlayer.ID or Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == r.who)): d.who = r.who
	if r.get("at") is String and Places.has(r.at): d.at = r.at
	if r.get("rep") is Dictionary: for k: Variant in r.rep: if k is String and Places.has(k) and (r.rep[k] is float or r.rep[k] is int): d.rep[k] = clampi(int(r.rep[k]), 0, TOP)
	for f: String in ["won", "lost"]: if r.get(f) is Dictionary: for k: Variant in r[f]: if k is String and _key_ok(k) and (r[f][k] is float or r[f][k] is int): d[f][k] = clampi(int(r[f][k]), 0, 99999)
	if r.get("kings") is Array: for k: Variant in r.kings: if k is String and _key_ok(k) and not k in d.kings: d.kings.append(k)
	if r.get("news") is Array: for k: Variant in r.news: if k is String and Places.has(k) and not k in d.news: d.news.append(k)
	if r.get("seen") is Array: for k: Variant in r.seen: if k is String and stories().any(func(s: Dictionary) -> bool: return s.id == k) and not k in d.seen: d.seen.append(k)
	for s: Dictionary in stories(): if s.get("after", "") != "" and not s.after in d.seen: d.seen.erase(s.id)          # no step without the one before it
	if r.get("street") is Dictionary: for k: Variant in r.street: if k is String and Places.has(k) and r.street[k] is Dictionary: d.street[k] = r.street[k]
	if r.get("fit") is String and r.fit in fits(d): d.fit = r.fit
	if not is_open(d, d.at): d.at = "tapseac"
	return d
## The journey of one character out of the save, begun when there is none.
static func of(saved: Dictionary, who: String) -> Dictionary:
	if not saved.by.has(who): saved.by[who] = fresh(who)
	return saved.by[who]
## The packs of those one sees in that street, and of himself: they have to be here before he walks in (CR-225).
static func folk(d: Dictionary, place: String) -> Array:
	var all := Places.ready(place); var out := Packs.of_people([d.who], not "basketball" in all); var not_me := [d.who] if d.who != MyPlayer.ID else [MyPlayer.look()]
	for s: String in all: for p: String in Packs.of_people(cfg(d, place, s).away + [Places.rivals(place, s, not_me).king], s == "football"): if not p in out: out.append(p)
	return out
static func key(place: String, sport: String) -> String: return place + "/" + sport
static func _key_ok(k: String) -> bool: var a := k.split("/"); return a.size() == 2 and Places.has(a[0]) and Places.has_sport(a[0], a[1])

static func rep(d: Dictionary, place: String) -> int: return int(d.rep.get(place, 0))
static func is_king(d: Dictionary, place: String, sport: String) -> bool: return key(place, sport) in d.kings
static func crowns(d: Dictionary) -> int: return d.kings.size()
## A place opens when its neighbour knows him. A neighbour whose ground is not built yet cannot know anybody: the way leads past it as soon as it is open itself.
static func is_open(d: Dictionary, place: String, depth := 0) -> bool:
	if depth > 12: return false
	for n: String in Places.by_id(place).need:
		if Places.ready(n).is_empty() and not is_open(d, n, depth + 1): return false
		if not Places.ready(n).is_empty() and rep(d, n) < int(Places.by_id(place).need[n]): return false
	return true
## What is still missing: [place, reputation], empty when it is open.
static func missing(d: Dictionary, place: String, depth := 0) -> Array:
	for n: String in Places.by_id(place).need:
		if Places.ready(n).is_empty():
			if not is_open(d, n) and depth < 12: return missing(d, n, depth + 1)
		elif rep(d, n) < int(Places.by_id(place).need[n]): return [n, int(Places.by_id(place).need[n])]
	return []
static func open_places(d: Dictionary) -> Array: return Places.ids().filter(func(i: String) -> bool: return is_open(d, i))
## 0..4, what they call him in this place.
static func rank(d: Dictionary, place: String) -> int:
	if d.kings.any(func(k: String) -> bool: return k.begins_with(place + "/")): return 4
	var r := 0
	for i in STEPS.size(): if rep(d, place) >= STEPS[i]: r = i
	return r
## 0..4 in the whole city.
static func city_rank(d: Dictionary) -> int:
	var r := 0
	for i in RANKS.size(): if crowns(d) >= RANKS[i]: r = i
	return r
static func king_ready(d: Dictionary, place: String, sport: String) -> bool: return Places.built(place, sport) and rep(d, place) >= KING_AT and not is_king(d, place, sport)
## Hue turn, saturation and brightness of what he wears, for the shader of CharModel.
static func kit(d: Dictionary) -> Vector3:
	for f: Dictionary in FITS: if f.id == d.fit: return Vector3(f.kit[0], f.kit[1], f.kit[2])
	return Vector3(0, 1, 1)
static func fits(d: Dictionary) -> Array: return FITS.filter(func(f: Dictionary) -> bool: return crowns(d) >= f.crowns).map(func(f: Dictionary) -> String: return f.id)

## The match he can start there. king: against the king and his team; otherwise whoever is at the ground today: a level lower, or as good as the king was once the crown is his.
## Basketball is what Main.start_match takes, football is {"sport": "football", "pitch", "home", "away", "level"}; both carry place and king for settle().
static func cfg(d: Dictionary, place: String, sport: String, king := false) -> Dictionary:
	var me: String = d.who; var not_me := [me] if me != MyPlayer.ID else [MyPlayer.look()]; var r := Places.rivals(place, sport, not_me); var away: Array = r.team; var level: int = r.level
	var all: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(i: String) -> bool: return not i in not_me)
	var n := int(d.won.get(key(place, sport), 0)) + int(d.lost.get(key(place, sport), 0)); var turn := Places.ids().find(place) * 3 + n * 5
	if not king:
		if not is_king(d, place, sport): level = maxi(level - 1, 0)          # who comes for his crown is as good as the king was
		var trio := []          # each time other faces: the step has no factor in common with the 165 (or 120) there are
		for i in all.size(): for j in range(i + 1, all.size()): for k in range(j + 1, all.size()): trio.append([all[i], all[j], all[k]])
		away = trio[(n * 47 + Places.ids().find(place) * 31) % trio.size()]
	var rest := all.filter(func(i: String) -> bool: return not i in away); var home := [me, rest[turn % rest.size()], rest[(turn + 3) % rest.size()]]
	var c := {"kind": "world", "sport": sport, "place": place, "king": king, "home": home, "away": away.duplicate(), "level": level, "mate_level": AIDirector.mate(level)}
	if sport == "basketball": c["court"] = Places.ground(place, sport); c["rules"] = RuleSet.make("street", {"target": 15 if king else 11})
	else: c["pitch"] = Places.ground(place, sport)
	return c
## After a match: reputation, crown, new places. Returns what to tell the player: {gain, rep, rank_up, crown, opened: [ids], fits: [ids]}.
static func settle(d: Dictionary, c: Dictionary, won: bool, margin := 0) -> Dictionary:
	var out := {"gain": 0, "rep": 0, "rank_up": false, "crown": false, "opened": [], "fits": []}; var place: String = c.get("place", ""); var sport: String = c.get("sport", "basketball")
	if not Places.has(place) or not Places.has_sport(place, sport): return out
	var before := open_places(d); var r0 := rank(d, place); var f0 := fits(d); var k := key(place, sport); var book: Dictionary = d.won if won else d.lost; book[k] = int(book.get(k, 0)) + 1
	var gain := WIN + clampi(margin / 2, 0, MARGIN) if won else LOSS
	if won and c.get("king", false) and not is_king(d, place, sport): d.kings.append(k); gain = CROWN; out.crown = true
	var was := rep(d, place); d.rep[place] = mini(was + gain, TOP); d.at = place; out.gain = rep(d, place) - was; out.rep = rep(d, place); out.rank_up = rank(d, place) > r0
	for i: String in open_places(d):                                 # a place where nothing is built yet can be walked through, but nobody is sent there
		if i in before or Places.ready(i).is_empty(): continue
		out.opened.append(i)
		if not i in d.news: d.news.append(i)
	out.fits = fits(d).filter(func(i: String) -> bool: return not i in f0); return out
## The story somebody in this street wants to tell now, {} when there is none. by: only what this one has to tell.
static func story(d: Dictionary, place: String, by := "") -> Dictionary:
	for s: Dictionary in stories(): if s.place == place and (by == "" or s.by == by) and _due(d, s): return s
	return {}
static func _due(d: Dictionary, s: Dictionary) -> bool: return not s.id in d.seen and (s.get("after", "") == "" or s.after in d.seen) and _time_for(d, s.when)
## Everything he can see for himself here now.
static func looks(d: Dictionary, place: String) -> Array: return stories().filter(func(s: Dictionary) -> bool: return s.place == place and s.by == "look" and _due(d, s))
## It is told, once. Returns the reputation it brings; whatever that opens is news, as after a match.
static func told(d: Dictionary, id: String) -> int:
	if id in d.seen: return 0
	d.seen.append(id); var s: Dictionary = stories()[stories().find_custom(func(q: Dictionary) -> bool: return q.id == id)]; var n: int = s.get("rep", 0); if n == 0: return 0
	var before := open_places(d); var was := rep(d, s.place); d.rep[s.place] = mini(was + n, TOP)
	for i: String in open_places(d): if not i in before and not Places.ready(i).is_empty() and not i in d.news: d.news.append(i)
	return rep(d, s.place) - was
## What he has asked for and is still waiting for, "" when it is nothing: he says it again to whoever comes back without it.
static func asked(d: Dictionary, place: String, by: String) -> String:
	for s: Dictionary in stories(): if s.get("after", "") != "" and s.after in d.seen and not s.id in d.seen: for q: Dictionary in stories(): if q.id == s.after and q.place == place and q.by == by: return q.id
	return ""
static func _sum(t: Dictionary, sport := "") -> int:
	var n := 0
	for k: String in t: if sport == "" or k.ends_with("/" + sport): n += int(t[k])
	return n
static func _time_for(d: Dictionary, w: String) -> bool:
	match w:
		"always": return true
		"win": return _sum(d.won) > 0
		"loss": return _sum(d.lost) > 0
		"both": return _sum(d.won, "basketball") > 0 and _sum(d.won, "football") > 0
		"crown": return crowns(d) > 0
		"taipa": return is_open(d, "taipa") and not Places.ready("taipa").is_empty()
		"king": return city_rank(d) >= 4
		"cat": return "cat" in d.seen
	return false
