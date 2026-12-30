class_name FbStreet
extends RefCounted
## Street rules for football (CR-238). A match has one of them or none; FbSim.house names it.
## bank: tricks put points by, a goal brings one point and all that lies there; when the others score first it is gone.
## out: who scores leaves the pitch, the captain last of all; the side that has nobody left has won.
const HOUSES := ["bank", "out"]
const WORTH := {"NUTMEG": 3, "BEAT": 1, "FOOLED": 1}
const MOST := 5                              # that much can lie in the bank: from then on only a goal is of use
const AWAY := 1 << 30                        # FbPlayer.out of somebody who does not come back
const FAR := Vector2(0.0, 80.0)              # and where he is meanwhile: near nothing

## Every event of the match goes by here.
static func heard(m: FbSim, type: String, id: int, more: Dictionary) -> void:
	if m.house != "bank" or m.phase != FbSim.Phase.LIVE or not WORTH.has(type): return
	var by: int = more.by if type == "FOOLED" else id; var t := m.players[by].team; var add := mini(int(WORTH[type]), MOST - int(m.bank[t]))
	if add > 0: m.bank[t] += add; m.emit("BANK", by, {"team": t, "add": add, "n": m.bank[t], "of": type})
## What a goal of this side counts. The bank of both is empty afterwards.
static func goal(m: FbSim, team: int) -> int:
	if m.house != "bank": return 1
	var n: int = 1 + int(m.bank[team]); m.bank = [0, 0]; return n
static func left(m: FbSim, team: int) -> int: return m.players.filter(func(p: FbPlayer) -> bool: return p.team == team and not p.gone).size()
## Who has to go after a goal: he who scored it, but the captain only when he is alone. For him, and after an own goal, the last in the row goes. -1: nobody.
static func goes(m: FbSim, team: int, by: int) -> int:
	if m.house != "out": return -1
	var men := m.players.filter(func(p: FbPlayer) -> bool: return p.team == team and not p.gone)
	if men.size() < 2: return -1
	var cap: int = m.first_of(team); return by if by >= 0 and by != cap and m.players[by].team == team else int(men[-1].id)
## They line up again: who is out stays out.
static func absent(m: FbSim) -> void:
	for p in m.players: if p.gone: p.out = AWAY; p.pos = FAR; p.vel = Vector2.ZERO
