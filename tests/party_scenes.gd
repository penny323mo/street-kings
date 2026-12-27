extends RefCounted
## Scenes for tests/fb_anim.gd: the winners of a basketball match come together (CR-132), every one of the six as the hero.
## godot --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/party_scenes.gd [why]
static var NAMES := {"three": 168, "one": 168}
static func make(n: String, who: int) -> Node:
	var p := Party.new(); var L := Roster.LIST; for j in 3 if n == "three" else 1: p.men.append(j)          # who stands where goes by it since CR-136
	p.gather([L[who], L[(who + 1) % 6], L[(who + 3) % 6]] if n == "three" else [L[who]]); return p
