class_name Wx
## The words of the map and of the free-roam street, one column per language in the order of Tx.LANGS. Kept apart from text.gd so that this module can be built by itself.
const TABLE := {
	"map.title": ["澳門街場", "Courts of Macau"],
	"map.crowns": ["{0} 個皇冠", "{0} crown|{0} crowns"],
	"map.all": ["全圖", "Overview"],
	"map.near": ["近看", "Close up"],
	"map.back": ["返回", "Back"],
	"map.keys": ["方向鍵：走到下一站　Enter：揀場　M：全圖　Esc：返回", "Arrows: walk   Enter: choose   M: overview   Esc: back"],
	"map.pad": ["搖桿：走到下一站　A：揀場　Y：全圖　B：返回", "Stick: walk   A: choose   Y: overview   B: back"],
	"map.touch": ["掂一掂波場就行過去", "Tap a court to walk there"],
	"map.new": ["新地點開放：{0}", "New place open: {0}"],
	"sport.basketball": ["籃球", "Basketball"],
	"sport.football": ["足球", "Football"],
	"card.rep": ["名聲", "Reputation"],
	"card.play": ["開波：{0}", "Play {0}"],
	"card.next": ["下一隊：{0}　贏了名聲 +{1}", "Next team: {0}   Win: +{1} rep"],
	"card.next_full": ["下一隊：{0}", "Next team: {0}"],
	"card.next_king": ["下一個挑戰者：{0}　守住王座", "Next challenger: {0}   Defend your crown"],
	"card.next_king_rep": ["下一個挑戰者：{0}　守得住名聲 +{1}", "Next challenger: {0}   Win: +{1} rep"],
	"card.king": ["挑戰場主 {0}", "Challenge {0}"],
	"card.king_sub": ["程度：{0}　贏了得皇冠，名聲 +{1}", "Level: {0}   Win: the crown, +{1} rep"],
	"card.holder": ["場主：{0}", "King: {0}"],
	"card.you": ["你是場主", "You are the king"],
	"card.need_king": ["名聲到 {0}，場主就會應戰", "At {0} reputation the king accepts"],
	"card.soon": ["{0}：即將開放", "{0}: coming soon"],
	"card.walk": ["四處走走", "Walk around"],
	"card.walk_sub": ["在街上自由走動", "Explore the street"],
	"card.locked": ["未開放", "Not open yet"],
	"card.locked_d": ["先在{0}打出名堂（名聲 {1}）", "Make a name at {0} first (reputation {1})"],
	"street.map": ["地圖", "Map"],
	"street.take": ["拿波", "Get ball"],
	"street.put": ["放低波", "Put down"],
	"street.game": ["開波", "Play"],
	"street.ask": ["三個夠人，打返場？", "We are three. Want a game?"],
	"street.yes": ["開波", "Let's play"],
	"street.later": ["遲啲先", "Later"],
	"street.hint_keys": ["WASD：行　Shift：跑　Q、E：望周圍　M：地圖", "WASD: walk   Shift: run   Q, E: look around   M: map"],
	"street.hint_pad": ["左搖桿：行　RT：跑　右搖桿：望周圍　B：地圖", "Left stick: walk   RT: run   Right stick: look   B: map"],
	"street.hint_touch": ["左邊推住行，推盡就跑；右邊拖動望周圍", "Left thumb walks, push far to run; drag on the right to look"],
	"rank.0": ["無名小卒", "Nobody"],
	"rank.1": ["街坊識你", "Known face"],
	"rank.2": ["波地常客", "Regular"],
	"rank.3": ["區內紅人", "Local star"],
	"rank.4": ["地區之王", "King of the ground"],
	"city.0": ["無名小卒", "Nobody"],
	"city.1": ["街頭新人", "New name"],
	"city.2": ["街場好手", "Street player"],
	"city.3": ["全城知名", "Known all over town"],
	"city.4": ["街頭之王", "King of the street"]}
static var missing := {}
static func s(key: String, args: Array = []) -> String:
	if not TABLE.has(key): missing[key] = true; return key
	return Tx.fill(TABLE[key][Tx.col], args)
## Who comes next and what a win brings: the line under every button that starts a match.
static func brings(d: Dictionary, c: Dictionary) -> String:
	var lv := Tx.s("level.%d" % c.level); var gain := mini(Journey.WIN, Journey.TOP - Journey.rep(d, c.place))
	if Journey.is_king(d, c.place, c.sport): return s("card.next_king", [lv]) if gain <= 0 else s("card.next_king_rep", [lv, gain])
	return s("card.next", [lv, gain]) if gain > 0 else s("card.next_full", [lv])
## A sound of the game's own, when the game is there.
static func ping(name_: String, v := 0.6) -> void: if Main.inst != null and Main.inst.sound != null: Main.inst.sound.play(name_, v)
## One of the small pictures of tools/pipeline/world_icons.py, r is half its side. All of them lie in one texture, so they are drawn in one go.
const ICONS := ["basketball", "football", "crown", "lock", "bus", "talk", "eye", "walk"]
static var tex: Texture2D
static func icon(c: CanvasItem, name_: String, at: Vector2, r: float, a := 1.0) -> void:
	if tex == null: tex = load("res://assets/world/icons.png")
	c.draw_texture_rect_region(tex, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(ICONS.find(name_) * 96 + 1, 1, 94, 94), Color(1, 1, 1, a))
