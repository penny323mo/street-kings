extends RefCounted
## Scenes for tests/fb_anim.gd: every cheer done by everybody (CR-131, CR-225). The goal of tests/fb_anim_goals.gd from 6 m; he stands from tick 50 to 140 after it, so that the whole of it is seen.
## godot --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/fb_anim_cheers.gd [only=mika] [why]
static var NAMES := {"lok": 185, "chiu": 185, "bao": 185, "imani": 185, "mika": 185, "rocco": 185, "ning": 185, "nuno": 185, "hoi": 185, "teo": 185, "sena": 185, "lou": 185}
static func make(n: String, who: int) -> Node: var r: Node = load("res://../tests/fb_anim_goals.gd").make("d6h", who); r.set_meta("cheer", n); return r
