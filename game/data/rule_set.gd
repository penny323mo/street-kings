class_name RuleSet
## The rules of a match in one place (REQ-CORE-003): length, points to win, shot clock and overtime. Every match the application starts takes its rules from here;
## a mode names a set and may change single values. The result is plain data, so a recording keeps the rules it was played with.
## time: seconds.  target: points to win, 0 = none.  shot_clock: on or off.  overtime: what follows a level score.  practice: endless, no clocks.  free: play never stops, a partner fetches the ball when asked.  house: rule of the day of a quick match (Hype.HOUSE), "" = none.
## shot_seconds: length of the shot clock.  keep: who scores attacks again.  margin: points one has to be ahead to win by the target.  clear: a ball won has to be taken behind the arc.  fouls: from this team foul on the others get a point as well, 0 = never (CR-065).
const SETS := {
	"street": {"time": 180.0, "target": 21, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": false},      # quick match: about three minutes (CR-029)
	"road": {"time": 240.0, "target": 11, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": false},        # street road; each stage sets its target
	"hold": {"time": 120.0, "target": 7, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": false},         # hold the court
	"practice": {"time": 180.0, "target": 11, "shot_clock": false, "overtime": "golden", "practice": true, "free": false, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": false},    # tutorial
	"court": {"time": 180.0, "target": 11, "shot_clock": false, "overtime": "golden", "practice": true, "free": true, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": false},        # the free practice court: no whistle, the ball stays in play after a basket
	"shootout": {"time": 180.0, "target": 11, "shot_clock": false, "overtime": "golden", "practice": true, "free": true, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": true},    # the shooting contest: Shootout keeps its own time and points
	"train": {"time": 180.0, "target": 0, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": "", "shot_seconds": 9.0, "keep": false, "margin": 0, "clear": true, "fouls": 0, "contest": false},      # an exercise (BbDrill): it sets clock and places itself (CR-239)
	"demo": {"time": 600.0, "target": 0, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": "", "shot_seconds": 12.0, "keep": false, "margin": 0, "clear": true, "fouls": 5, "contest": false}}         # the match behind the menus
const DUEL := {"target": 11, "time": 180.0}          # one against one, on top of "street" (CR-233)
const OVERTIME := ["golden", "four"]       # the kinds MatchSim can play: next basket wins, or the first four points
const SHOT_SECONDS := 12.0                 # length of the shot clock in MatchSim
const TIMES := [120, 180, 300]             # choices of the quick match
const TARGETS := [7, 11, 15, 21]
const SHOTS := [12, 8, 24, 0]              # 0: no shot clock
const MARGINS := [0, 2]
const CHOICES := {"shot": SHOTS, "keep": [false, true], "margin": MARGINS, "ot": OVERTIME}          # by the names SaveGame uses; the words are rule.<name>.<value>
## What people agree on before a game, as SaveGame keeps it in "last" (CR-065). The first one is the standard.
const AGREED := [
	{"id": "std", "shot": 12, "keep": false, "margin": 0, "ot": "golden", "house": ""},
	{"id": "old", "shot": 0, "keep": true, "margin": 2, "ot": "golden", "house": ""},
	{"id": "three", "shot": 12, "keep": false, "margin": 0, "ot": "four", "house": ""},
	{"id": "fast", "shot": 8, "keep": false, "margin": 0, "ot": "golden", "house": ""}]
## The rule that will be played: alone there is nobody to share with (CR-241).
static func house_of(l: Dictionary) -> String: return "" if l.house == "share" and int(l.get("mode", 3)) == 1 else l.house
static func agreed(l: Dictionary) -> Dictionary: return make("street", {"time": l.time, "target": l.target, "house": house_of(l), "shot_clock": int(l.shot) > 0, "shot_seconds": float(l.shot) if int(l.shot) > 0 else 12.0, "keep": l.keep, "margin": int(l.margin), "overtime": l.ot})
## Everything that is not the standard, as names for `words`, for the button of the quick match and the start of the game.
static func odd(r: Dictionary) -> Array:
	var o := []
	if not r.shot_clock: o.append("shot.0")
	elif int(r.shot_seconds) != 12: o.append("shot.%d" % int(r.shot_seconds))
	if r.keep: o.append("keep.true")
	if int(r.margin) > 0: o.append("margin.%d" % int(r.margin))
	if r.overtime != "golden": o.append("ot." + r.overtime)
	if r.house != "": o.append("house." + r.house)
	return o
static func words(o: Array) -> String: return Tx.s("list").join(o.map(func(k: String) -> String: return Tx.s("house." + k.trim_prefix("house.")) if k.begins_with("house.") else Tx.s("rule." + k)))
## Which of AGREED it is, "" when it is a mixture of one's own.
static func name_of(l: Dictionary) -> String:
	for a: Dictionary in AGREED: if ["shot", "keep", "margin", "ot", "house"].all(func(k: String) -> bool: return a[k] == house_of(l) if k == "house" else a[k] == l[k] if not a[k] is int else a[k] == int(l[k])): return a.id
	return ""

## A set with single values changed. Unknown names and values of the wrong kind are dropped, so a typing error can never start a broken match.
static func make(id: String, change := {}) -> Dictionary:
	var r: Dictionary = SETS.get(id, SETS.street).duplicate()
	for k: String in change:
		var v: Variant = change[k]
		match k:
			"time": if (v is float or v is int) and v > 0: r.time = float(v)
			"target": if (v is float or v is int) and v >= 0: r.target = int(v)
			"shot_clock", "practice", "free", "keep", "clear": if v is bool: r[k] = v
			"shot_seconds": if (v is float or v is int) and v >= 4: r.shot_seconds = float(v)
			"fouls": if (v is float or v is int) and v >= 0: r.fouls = int(v)
			"margin": if (v is float or v is int) and int(v) in MARGINS: r.margin = int(v)
			"overtime": if v in OVERTIME: r.overtime = v
			"house": if v is String and v in Hype.HOUSE: r.house = v
	return r
## Rules of a match request: its own set, or the street rules with the loose "time" and "target" values that tools and tests pass.
static func of(cfg: Dictionary) -> Dictionary:
	if cfg.has("rules"): return cfg.rules
	return make({"practice": "court", "tutorial": "practice", "shootout": "shootout", "train": "train"}.get(cfg.get("kind", ""), "street"), cfg)
## What MatchSim.setup reads.
static func opts(r: Dictionary) -> Dictionary: return {"time": r.time, "target": r.target, "shot_clock": r.shot_clock, "practice": r.practice, "free": r.get("free", false), "overtime": r.overtime, "house": r.get("house", ""), "shot_seconds": r.get("shot_seconds", 12.0), "keep": r.get("keep", false), "margin": r.get("margin", 0), "clear": r.get("clear", true), "fouls": r.get("fouls", 5), "contest": r.get("contest", false)}
