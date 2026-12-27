class_name Places
extends RefCounted
## The street courts of the map: real places in Macau (sources in docs/25-MACAU-PLACES.md). Words are [zh, en] in the order of Tx.LANGS.
## real: "seen" the ground is real and named in a source, "part" it is or was real but how it looked there is not verified, "ours" we invented the ground and only its surroundings are real.
## pt: the lower line of its tile plate (TilePlate). Our own wording in Portuguese after the name of the place, not an official name.
## sports: what is played there in reality.  court: Stage.COURTS id for basketball, pitch: football pitch id (the id of the place). An id may be planned before anybody has built it: ask built(), never the field.
## at: place on the map (x right, z towards the player), north is up and to the left.  next: neighbours along the paths.  way: bends of the path to a neighbour, told once per pair.
## need: what opens the place: reputation in one of its neighbours (Journey).  b, f: the king of the ground in each sport and how strong his team is (0..4).
const LIST: Array[Dictionary] = [
	{"id": "tapseac", "name": ["塔石球場", "Tap Seac"], "pt": "CAMPO DO TAP SEAC", "area": ["望德堂區", "St. Lazarus"], "real": "part", "sports": ["basketball", "football"], "court": "macau", "pitch": "tapseac", "at": Vector2(-2.0, -1.5), "next": ["guia", "sankio", "kuniam"], "need": {}, "street": true,
		"b": {"king": "mika", "team": ["mika", "rocco", "imani"], "level": 1}, "f": {"king": "rocco", "team": ["rocco", "mika", "imani"], "level": 1},
		"about": ["九十年代，這裏有兩個籃球場和一個五人足球場，每日爆滿。二〇〇五年拆了，在這裏它仍然開着。", "Two basketball courts and a five-a-side pitch, full every day until 2005. Here it is still open."]},
	{"id": "guia", "name": ["松山天台", "Guia Rooftop"], "pt": "TERRAÇO DA GUIA", "area": ["松山", "Guia Hill"], "real": "ours", "sports": ["basketball"], "court": "rooftop", "pitch": "", "at": Vector2(3.6, -7.6), "next": ["tapseac"], "need": {"tapseac": 20}, "street": true,
		"b": {"king": "imani", "team": ["imani", "chiu", "lok"], "level": 2},
		"about": ["唐樓天台，抬頭就是燈塔。天台是我們虛構的，燈塔不是。", "A rooftop below the lighthouse. The roof is ours; the lighthouse is real."]},
	{"id": "sankio", "name": ["新橋籃球場", "San Kio Court"], "pt": "CAMPO DE SAN KIO", "area": ["新橋", "San Kio"], "real": "seen", "sports": ["basketball"], "court": "", "pitch": "", "at": Vector2(-9.0, -3.6), "next": ["tapseac", "lammau", "areia"], "need": {"tapseac": 20},
		"b": {"king": "lok", "team": ["lok", "mika", "bao"], "level": 2},
		"about": ["打纜前地旁邊的有蓋球場，落雨照打。隔籬是舊戲院。", "A covered court beside the old rope-makers' square and a cinema. Rain does not stop play."]},
	{"id": "areia", "name": ["永寧廣場波地", "Tranquilidade Court"], "pt": "CAMPO DA TRANQUILIDADE", "area": ["黑沙環", "Areia Preta"], "real": "seen", "sports": ["basketball", "football"], "court": "", "pitch": "areia", "at": Vector2(-13.2, -10.6), "next": ["sankio", "patos"], "need": {"sankio": 20}, "street": true,
		"b": {"king": "bao", "team": ["bao", "rocco", "mika"], "level": 2}, "f": {"king": "bao", "team": ["bao", "imani", "lok"], "level": 2},
		"about": ["大廈之間的自由波地，學校就在旁邊。樓上街坊個個都是評判。", "A free ground between the towers, next to a school. Every neighbour upstairs is a referee."]},
	{"id": "patos", "name": ["鴨涌馬路波地", "Canal dos Patos"], "pt": "CANAL DOS PATOS", "area": ["青洲、筷子基", "Ilha Verde"], "real": "seen", "sports": ["football", "basketball"], "court": "", "pitch": "", "at": Vector2(-20.4, -4.6), "next": ["areia", "lammau"], "need": {"lammau": 20},
		"b": {"king": "rocco", "team": ["rocco", "bao", "lok"], "level": 3}, "f": {"king": "imani", "team": ["imani", "rocco", "chiu"], "level": 3},
		"about": ["鴨涌河邊，一邊踢波一邊打籃球，對岸已經是珠海。", "Football next to basketball by the border canal, with Zhuhai on the other bank."]},
	{"id": "lammau", "name": ["林茂塘球場", "Lam Mau Court"], "pt": "CAMPO DE LAM MAU", "area": ["林茂塘、沙梨頭", "Patane"], "real": "seen", "sports": ["basketball"], "court": "", "pitch": "", "at": Vector2(-14.2, 2.4), "next": ["sankio", "patos"], "need": {"sankio": 20},
		"b": {"king": "chiu", "team": ["chiu", "lok", "imani"], "level": 2},
		"about": ["內港船塘旁邊的臨時休憩區，海風大，三分要計埋風。", "A temporary leisure ground beside the inner harbour dock. Allow for the wind on a three."]},
	{"id": "kuniam", "name": ["觀音像海濱球場", "Kun Iam Waterfront"], "pt": "CAMPO KUN IAM", "area": ["新口岸", "Outer Harbour"], "real": "seen", "sports": ["basketball", "football"], "court": "kuniam", "pitch": "", "street": true, "at": Vector2(8.6, -1.4), "next": ["tapseac", "southshore"], "need": {"tapseac": 40},
		"b": {"king": "mika", "team": ["mika", "chiu", "bao"], "level": 2}, "f": {"king": "mika", "team": ["mika", "lok", "chiu"], "level": 2},
		"about": ["科學館旁邊的多功能場，籃球、足球、排球共用一塊地。", "One court for basketball, football and volleyball beside the Science Center."]},
	{"id": "southshore", "name": ["南岸波地", "South Shore"], "pt": "CAMPO DA MARGEM SUL", "area": ["南灣海濱", "Nam Van Waterfront"], "real": "seen", "sports": ["football", "basketball"], "court": "", "pitch": "southshore", "at": Vector2(8.4, 6.0), "next": ["kuniam", "saivan", "taipa"], "need": {"kuniam": 20}, "street": true,
		"b": {"king": "imani", "team": ["imani", "mika", "rocco"], "level": 3}, "f": {"king": "lok", "team": ["lok", "imani", "rocco"], "level": 3},
		"about": ["舊大橋腳下的海濱波地，免費，二〇二五年底才開。", "A free seaside ground at the foot of the old bridge, opened at the end of 2025."]},
	{"id": "saivan", "name": ["西灣湖波地", "Sai Van Lake"], "pt": "LAGO SAI VAN", "area": ["西灣、媽閣", "Sai Van"], "real": "seen", "sports": ["basketball", "football"], "court": "harbor", "pitch": "", "at": Vector2(-0.6, 9.8), "next": ["southshore"], "need": {"tapseac": 60}, "street": true,
		"b": {"king": "chiu", "team": ["chiu", "bao", "rocco"], "level": 2}, "f": {"king": "chiu", "team": ["chiu", "mika", "bao"], "level": 2},
		"about": ["湖畔夜場，望着西灣大橋和觀光塔的燈。", "Night games by the lake, with the lights of the bridge and the tower."]},
	{"id": "taipa", "name": ["氹仔中央公園", "Taipa Central Park"], "pt": "PARQUE CENTRAL DA TAIPA", "area": ["氹仔", "Taipa"], "real": "seen", "sports": ["football", "basketball"], "court": "", "pitch": "taipa", "at": Vector2(23.6, 7.0), "next": ["southshore", "coloane"], "need": {"southshore": 20}, "street": true,
		"b": {"king": "lok", "team": ["lok", "imani", "chiu"], "level": 3}, "f": {"king": "rocco", "team": ["rocco", "chiu", "bao"], "level": 3},
		"about": ["公園裏面有籃球場，也有足球場，晚上有燈。", "A court and a pitch inside the park, lit in the evening."]},
	{"id": "coloane", "name": ["路環市政球場", "Coloane Village"], "pt": "CAMPO DE COLOANE", "area": ["路環市區", "Coloane"], "real": "seen", "sports": ["basketball", "football"], "court": "coloane", "pitch": "", "at": Vector2(32.6, 18.6), "next": ["taipa", "hacsa"], "need": {"taipa": 20}, "street": true,
		"b": {"king": "bao", "team": ["bao", "chiu", "imani"], "level": 3}, "f": {"king": "imani", "team": ["imani", "lok", "bao"], "level": 3},
		"about": ["漁村巷尾的小球場，廟在旁邊，海在前面。", "A small ground at the end of the fishing village lanes, temples beside it and water in front."]},
	{"id": "hacsa", "name": ["黑沙公園波地", "Hac Sa Park"], "pt": "PARQUE DE HAC SÁ", "area": ["黑沙", "Hac Sa Beach"], "real": "seen", "sports": ["football", "basketball"], "court": "", "pitch": "", "at": Vector2(43.4, 13.4), "next": ["coloane"], "need": {"coloane": 20},
		"b": {"king": "rocco", "team": ["rocco", "imani", "bao"], "level": 4}, "f": {"king": "bao", "team": ["bao", "rocco", "imani"], "level": 4},
		"about": ["黑色沙灘後面的公園球場。地圖的最後一站。", "The park behind the black sand beach. The last stop on the map."]}]

static var _ix := {}
static func by_id(id: String) -> Dictionary:
	if _ix.is_empty(): for p in LIST: _ix[p.id] = p
	return _ix.get(id, LIST[0])
static func has(id: String) -> bool: return LIST.any(func(p: Dictionary) -> bool: return p.id == id)
static func ids() -> Array: return LIST.map(func(p: Dictionary) -> String: return p.id)
static func word(p: Dictionary, k: String) -> String: return p[k][Tx.col]
static func title(id: String) -> String: return word(by_id(id), "name")
static func area(id: String) -> String: return word(by_id(id), "area")
static func about(id: String) -> String: return word(by_id(id), "about")
static func ground(id: String, sport: String) -> String: var p := by_id(id); return p.court if sport == "basketball" else p.pitch
## Does this ground exist in the game? Football is asked from its own stage class, by name, because it lives in another module and may not be there at all: then nothing is built.
static func built(id: String, sport: String) -> bool:
	var g := ground(id, sport)
	if g == "" or not sport in by_id(id).sports: return false
	return Stage.COURTS.has(g) if sport == "basketball" else g in _pitches()
static var _pitch_ids: Variant = null
static func _pitches() -> Array:
	if _pitch_ids == null:
		_pitch_ids = []
		for c: Dictionary in ProjectSettings.get_global_class_list():
			if c["class"] != &"FbStage": continue
			var all: Variant = (load(c["path"]) as GDScript).get_script_constant_map().get("PITCHES", []); _pitch_ids = all.keys() if all is Dictionary else all if all is Array else []
	return _pitch_ids
## The sports that can be started there now.
static func ready(id: String) -> Array: return by_id(id).sports.filter(func(s: String) -> bool: return built(id, s))
static func has_street(id: String) -> bool: return by_id(id).get("street", false)
static func has_sport(id: String, sport: String) -> bool: return sport in by_id(id).sports
## The king's side: {king, team, level}. Whoever the player has chosen does not play against himself: the first of the roster who is free takes that shirt.
static func rivals(id: String, sport: String, not_ids: Array = []) -> Dictionary:
	var p := by_id(id); var r: Dictionary = p.get("b" if sport == "basketball" else "f", {})
	if r.is_empty(): return {}
	var free: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(i: String) -> bool: return not i in r.team and not i in not_ids); var team := []
	for i: String in r.team: team.append(i if not i in not_ids or free.is_empty() else free.pop_front())
	return {"king": team[0], "team": team, "level": r.level}
