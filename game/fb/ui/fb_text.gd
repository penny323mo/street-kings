class_name FbText
## Words of the football half, Chinese and English, in the manner of Tx (which stays the table of everything shared).
const TABLE := {
	"menu": ["街頭足球", "Street Football"], "menu_sub": ["開發中　三對三籠式足球", "In development: 3 v 3 cage football"],
	"alpha": ["開發中版本", "In development"],
	"setup.start": ["開波", "Kick off"], "setup.pitch": ["球場", "Pitch"], "setup.time": ["時間", "Time"], "setup.goal": ["入球", "Goals"], "setup.goals": ["先入 {0} 球", "First to {0}"], "setup.free": ["只計時間", "Time only"],
	"b.shoot": ["射門", "SHOOT"], "b.pass": ["傳球", "PASS"], "b.skill": ["花式", "SKILL"], "b.sprint": ["衝刺", "SPRINT"], "b.shield": ["護球", "SHIELD"], "b.ult": ["大招", "ULT"],
	"b.call": ["叫波", "CALL"], "b.first": ["即射", "FIRST"], "b.tackle": ["搶波", "TACKLE"], "b.slide": ["鏟波", "SLIDE"], "b.jockey": ["盯人", "JOCKEY"], "b.touch": ["即傳", "ONE-TWO"],
	"us": ["我方", "Us"], "them": ["對手", "Them"], "golden": ["黃金入球", "Golden goal"], "first": ["先入 {0} 球", "First to {0}"], "timed": ["計時", "Timed"],
	"goal": ["入波！", "GOAL!"], "goal.own": ["烏龍", "OWN GOAL"], "assist": ["{0}　助攻 {1}", "{0}   assist {1}"], "nutmeg": ["穿襠！", "NUTMEG!"], "post": ["中柱！", "POST!"], "bar": ["中楣！", "BAR!"], "block": ["封波", "BLOCKED"],
	"steal": ["搶截", "STOLEN"], "cut": ["截波", "CUT OUT"], "foul": ["犯規", "FOUL"], "nogoal": ["開波唔可以直接入", "Not straight from the kick-off"], "kickoff": ["開波", "KICK OFF"], "time": ["夠鐘", "TIME"], "beat": ["過咗！", "PAST HIM!"],
	"win": ["贏咗", "VICTORY"], "loss": ["輸咗", "DEFEAT"], "mvp": ["最佳球員　{0}", "MVP   {0}"], "again": ["再踢一場", "Play again"], "menu.back": ["返主選單", "Main menu"],
	"c.goals": ["入球", "G"], "c.assists": ["助攻", "A"], "c.shots": ["射門", "SH"], "c.on_target": ["中目標", "ON"], "c.passes": ["傳球", "PASS"], "c.tackles": ["搶截", "TKL"], "c.dribbles": ["過人", "DRB"],
	"tip.keys": ["WASD 走動　空白鍵射門（按住蓄力）　J 傳　U 高傳　M 直線　I 花式　K 護球　Shift 衝刺　L 鏟波", "WASD move, Space shoot (hold for power), J pass, U loft, M through, I skill, K shield, Shift sprint, L slide"],
	"tip.touch": ["按住射門蓄力，放手起腳。傳球掣向上掃係高波，向下掃係直線", "Hold SHOOT for power, let go to kick. Swipe PASS up for a lofted ball, down for a through ball"],
	"tip.pad": ["X 射門　A 傳球　LB＋A 高傳　RB＋A 直線　B 花式　LT 護球　RT 衝刺　Y 鏟波", "X shoot, A pass, LB+A loft, RB+A through, B skill, LT shield, RT sprint, Y slide"],
}
static func s(k: String, v := []) -> String:
	var t: String = TABLE[k][1 if Tx.en() else 0]
	for i in v.size(): t = t.replace("{%d}" % i, str(v[i]))
	return t
