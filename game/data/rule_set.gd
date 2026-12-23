class_name RuleSet
## The rules of a match in one place (REQ-CORE-003): length, points to win, shot clock and overtime. Every match the application starts takes its rules from here;
## a mode names a set and may change single values. The result is plain data, so a recording keeps the rules it was played with.
## time: seconds.  target: points to win, 0 = none.  shot_clock: on or off.  overtime: what follows a level score.  practice: endless, no clocks.  free: play never stops, a partner fetches the ball when asked.  house: rule of the day of a quick match (Hype.HOUSE), "" = none.
const SETS := {
	"street": {"time": 180.0, "target": 21, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": ""},      # quick match: about three minutes (CR-029)
	"road": {"time": 240.0, "target": 11, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": ""},        # street road; each stage sets its target
	"hold": {"time": 120.0, "target": 7, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": ""},         # hold the court
	"practice": {"time": 180.0, "target": 11, "shot_clock": false, "overtime": "golden", "practice": true, "free": false, "house": ""},    # tutorial
	"court": {"time": 180.0, "target": 11, "shot_clock": false, "overtime": "golden", "practice": true, "free": true, "house": ""},        # the free practice court: no whistle, the ball stays in play after a basket
	"demo": {"time": 600.0, "target": 0, "shot_clock": true, "overtime": "golden", "practice": false, "free": false, "house": ""}}         # the match behind the menus
const OVERTIME := ["golden"]               # the kinds MatchSim can play: next basket wins
const SHOT_SECONDS := 12.0                 # length of the shot clock in MatchSim
const TIMES := [120, 180, 300]             # choices of the quick match
const TARGETS := [7, 11, 15, 21]

## A set with single values changed. Unknown names and values of the wrong kind are dropped, so a typing error can never start a broken match.
static func make(id: String, change := {}) -> Dictionary:
	var r: Dictionary = SETS.get(id, SETS.street).duplicate()
	for k: String in change:
		var v: Variant = change[k]
		match k:
			"time": if (v is float or v is int) and v > 0: r.time = float(v)
			"target": if (v is float or v is int) and v >= 0: r.target = int(v)
			"shot_clock", "practice", "free": if v is bool: r[k] = v
			"overtime": if v in OVERTIME: r.overtime = v
			"house": if v is String and v in Hype.HOUSE: r.house = v
	return r
## Rules of a match request: its own set, or the street rules with the loose "time" and "target" values that tools and tests pass.
static func of(cfg: Dictionary) -> Dictionary:
	if cfg.has("rules"): return cfg.rules
	return make({"practice": "court", "tutorial": "practice"}.get(cfg.get("kind", ""), "street"), cfg)
## What MatchSim.setup reads; it knows one overtime, which is why OVERTIME has one entry.
static func opts(r: Dictionary) -> Dictionary: return {"time": r.time, "target": r.target, "shot_clock": r.shot_clock, "practice": r.practice, "free": r.get("free", false), "overtime": r.overtime, "house": r.get("house", "")}
