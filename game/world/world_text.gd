class_name Wx
## The words of the map and of the free-roam street, one column per language in the order of Tx.LANGS. Kept apart from text.gd so that this module can be built by itself.
const TABLE := {
	"map.title": ["澳門街場", "Courts of Macau"],
	"map.crowns": ["{0} 個皇冠", "{0} crown|{0} crowns"],
	"map.all": ["全圖", "Overview"],
	"map.near": ["近看", "Close up"],
	"map.back": ["返回", "Back"],
	"map.keys": ["方向鍵：走到下一站　Enter：選擇　M：全圖　Esc：返回", "Arrows: walk   Enter: choose   M: overview   Esc: back"],
	"map.pad": ["搖桿：走到下一站　A：選擇　Y：全圖　B：返回", "Stick: walk   A: choose   Y: overview   B: back"],
	"map.touch": ["輕觸球場，走過去", "Tap a court to walk there"],
	"map.new": ["新地點開放：{0}", "New place open: {0}"],
	"sport.basketball": ["籃球", "Basketball"],
	"sport.football": ["足球", "Football"],
	"card.rep": ["名聲", "Reputation"],
	"card.play": ["開波：{0}", "Play {0}"],
	"card.next": ["下一隊：{0}　贏了名聲 +{1}", "Next team: {0}   Win: +{1} rep"],
	"card.next_full": ["下一隊：{0}", "Next team: {0}"],
	"card.next_king": ["下一個挑戰者：{0}　守住王座", "Next challenger: {0}   Defend your crown"],
	"card.next_king_rep": ["下一個挑戰者：{0}　守得住名聲 +{1}", "Next challenger: {0}   Win: +{1} rep"],
	"card.king": ["挑戰{1}場主 {0}", "{1} king: {0}"],
	"card.king_sub": ["程度：{0}　贏了得皇冠，名聲 +{1}", "Level: {0}   Win: the crown, +{1} rep"],
	"card.holder": ["場主：{0}", "King: {0}"],
	"card.you": ["你是場主", "You are the king"],
	"card.need_king": ["名聲到 {0}，場主就會應戰", "At {0} reputation the king accepts"],
	"card.soon": ["{0}：即將開放", "{0}: coming soon"],
	"card.walk": ["四處走走", "Walk around"],
	"card.walk_sub": ["在街上自由走動", "Explore the street"],
	"card.locked": ["未開放", "Not open yet"],
	"card.locked_d": ["先在{0}打出名氣（名聲 {1}）", "Make a name at {0} first (reputation {1})"],
	"street.map": ["地圖", "Map"],
	"street.take": ["取球", "Get ball"],
	"street.put": ["放下球", "Put down"],
	"street.game": ["開賽", "Play"],
	"street.ask": ["我們三個人齊了，來一場？", "We are three. Want a game?"],
	"street.ask_f": ["波在這裏，籠是空的。三對三？", "Ball is here, the cage is free. Three on three?"],
	"street.call": ["這邊！來一場籃球？", "Over here! Basketball?"],
	"street.call_f": ["這邊！來一場足球？", "Over here! Football?"],
	"street.talk": ["聊天", "Talk"],
	"street.pet": ["摸貓", "Pet cat"],
	"street.bus": ["搭巴士", "Take bus"],
	"street.bye": ["好", "OK"],
	"street.yes": ["開賽", "Let's play"],
	"street.later": ["下次吧", "Later"],
	"street.hint_keys": ["WASD：走　Shift：跑　Q、E：看四周　M：地圖", "WASD: walk   Shift: run   Q, E: look around   M: map"],
	"street.hint_pad": ["左搖桿：走　RT：跑　右搖桿：看四周　B：地圖", "Left stick: walk   RT: run   Right stick: look   B: map"],
	"street.hint_touch": ["左邊推着走，推盡便跑；右邊拖動看四周", "Left thumb walks, push far to run; drag on the right to look"],
	"by.keeper": ["看場伯伯", "Court keeper"],
	"by.auntie": ["樓上阿姨", "Lady upstairs"],
	"by.uncle": ["下棋阿叔", "Chess uncle"],
	"by.kid": ["放學小孩", "Schoolkid"],
	"by.cat": ["籃板", "Backboard"],
	"say.keeper.0": ["六點才亮燈。趁還有太陽，多射幾球。", "The lights come on at six. Shoot a few while there is still sun."],
	"say.keeper.1": ["籃板又跑出去了。我說那隻貓。見到牠，叫牠回來吃飯。", "Backboard ran off again. The cat, I mean. If you see him, dinner is ready."],
	"say.keeper.2": ["這個籃框我上過三次油，它比我還硬朗。", "I have painted that rim three times. It is in better shape than I am."],
	"say.auntie.0": ["我家窗口正對籃框，你們每一球我都看得見。", "My window faces the hoop. I see every single shot."],
	"say.auntie.1": ["打完記得喝水，不要坐在風口。", "Drink something after the game, and keep out of the draught."],
	"say.auntie.2": ["巷口那家涼茶，輸了去喝，特別苦。", "The herbal tea on the corner tastes extra bitter after a loss."],
	"say.uncle.0": ["下棋和打波一樣，看三步才動一步。", "Chess is like ball. Look three moves ahead, then make one."],
	"say.uncle.1": ["別擋着光，我就快將軍了。", "Mind the light, please. I am about to mate him."],
	"say.uncle.2": ["鐵籠那邊踢得真響，就是沒有人傳球。", "Plenty of noise from that cage. Nobody passes, though."],
	"say.kid.0": ["媽媽說天黑就要回家。現在算天黑嗎？", "Mum says home when it gets dark. Does this count as dark?"],
	"say.kid.1": ["你見過一隻橙色的貓嗎？牠從來不讓我抱。", "Have you seen an orange cat? He never lets me hold him."],
	"say.kid.2": ["我長大要射三分，然後去踢足球。同一日。", "When I grow up I will shoot threes, and then play football. On the same day."],
	"say.cat.0": ["喵。", "Meow."],
	"say.cat.1": ["（牠翻了個身，繼續睡。）", "(He rolls over and goes on sleeping.)"],
	"story.hello": ["新面孔。球就在場中間，隨便拿。想比賽，問那三個。", "New face. The ball is on the court, help yourself. For a game, ask those three."],
	"story.first_win": ["我在樓上晾衣服，也聽到你入球。明天再來吧。", "I heard that basket from my laundry line. Come back tomorrow."],
	"story.first_loss": ["輸了又怎樣？有人記得你的樣子，已經贏了一半。", "So you lost. They remember your face now. That is half of it."],
	"story.both": ["籃球又行，足球又行，也留點機會給別人吧。", "Basketball and football too? Leave something for the rest of us."],
	"story.crown": ["你就是這裏的王？可以教我那一招嗎？", "You are the king here? Can you teach me that move?"],
	"story.bridge": ["過了大橋就是氹仔。那邊的人把我們當遊客。", "Over the bridge is Taipa. They think we are tourists over there."],
	"story.king": ["起初你問我球在哪裏。現在全城問我你在哪裏。", "You once asked me where the ball was. Now the whole city asks me where you are."],
	"story.cat": ["喵。（找到了，海報上那隻貓。牠讓你摸了兩下。）", "Meow. (Found him, the cat from the poster. You may stroke him twice.)"],
	"story.cat_home": ["你找到籃板了？牠自己會回來，每晚都是。多謝你。", "You found Backboard? He comes home by himself, every night. Thank you."],
	"fit.own": ["自己的球衣", "Own kit"],
	"fit.tile": ["瓷磚", "Tile"],
	"fit.lantern": ["燈籠", "Lantern"],
	"fit.banyan": ["榕樹", "Banyan"],
	"fit.wave": ["碎石路", "Wave paving"],
	"fit.gold": ["街王", "Street king"],
	"rank.0": ["無名小卒", "Nobody"],
	"rank.1": ["街坊認得你", "Known face"],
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
	var lv := Tx.s("level." + str(c.level)); var gain := mini(Journey.WIN, Journey.TOP - Journey.rep(d, c.place))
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
