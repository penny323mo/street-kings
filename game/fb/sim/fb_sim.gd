class_name FbSim
extends RefCounted
## One football match, 60 steps a second, the same result for the same seed and the same intents.
## Events (type, id, tick and what is named): KICKOFF, TOUCH foot, TRAP foot ok, PASS to kind foot, SHOT kind power foot, GOAL team by assist own, POST, BAR, NET v, WALL v, BOUNCE v,
## TACKLE ok, SLIDE ok, STEAL from, INTERCEPT, BLOCK, CLEAR (off his own line), SKILL skill side, BEAT on, NUTMEG on, STUMBLE, FALL, FOUL on, ULT, GOLDEN, TIME_UP, GAME_OVER winner
enum Phase { KICKOFF, LIVE, GOAL, OVER }
var tick := 0
var phase: int = Phase.KICKOFF
var phase_t := 0
var clock := 180.0                           # seconds left
var golden := false
var target := 5
var free := false                            # practice: no clock, no opponents needed
var score := [0, 0]
var players: Array[FbPlayer] = []
var n := 3                                   # per team
var ball := FbBall.new()
var owner := -1                              # who has it under control: he was the last to touch it and can reach it next. The ball is free all the same
var last_touch := -1
var events: Array[Dictionary] = []
func setup(_home: Array, _away: Array, _seed: int, _opts := {}) -> void: pass
func step(_intents: Array) -> void: pass
func emit(type: String, id := -1, more := {}) -> void: var e := {"type": type, "id": id, "tick": tick}; e.merge(more); events.append(e)
