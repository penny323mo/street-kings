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
	"map.touch": ["輕觸地點就會走過去，拖動地圖看看四周", "Tap a place to walk there, drag to look around"],
	"map.new": ["新地點開放：{0}", "New place open: {0}"],
	"sport.basketball": ["籃球", "Basketball"],
	"sport.football": ["足球", "Football"],
	"card.rep": ["名聲", "Reputation"],
	"card.play": ["開波：{0}", "Play {0}"],
	"card.play_sub": ["對手程度：{0}", "Level: {0}"],
	"card.king": ["挑戰場主 {0}", "Challenge {0}"],
	"card.king_sub": ["贏了就是{0}之王", "Win and be king of {0}"],
	"card.holder": ["場主：{0}", "King: {0}"],
	"card.you": ["你是場主", "You are the king"],
	"card.need_king": ["名聲到 {0}，場主就會應戰", "At {0} reputation the king accepts"],
	"card.soon": ["{0}場興建中，遲些再來", "{0}: being built, come back later"],
	"card.walk": ["四處走走", "Walk around"],
	"card.walk_sub": ["在街上自由走動", "Explore the street"],
	"card.locked": ["未開放", "Not open yet"],
	"card.locked_d": ["先在{0}打出名堂（名聲 {1}）", "Make a name at {0} first (reputation {1})"],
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
## A sound of the game's own, when the game is there.
static func ping(name_: String, v := 0.6) -> void: if Main.inst != null and Main.inst.sound != null: Main.inst.sound.play(name_, v)
## One of the small pictures of tools/pipeline/world_icons.py, r is half its side. All of them lie in one texture, so they are drawn in one go.
const ICONS := ["basketball", "football", "crown", "lock", "bus", "talk", "eye", "walk"]
static var tex: Texture2D
static func icon(c: CanvasItem, name_: String, at: Vector2, r: float, a := 1.0) -> void:
	if tex == null: tex = load("res://assets/world/icons.png")
	c.draw_texture_rect_region(tex, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(ICONS.find(name_) * 96 + 1, 1, 94, 94), Color(1, 1, 1, a))
