class_name Intent
extends RefCounted
## The only way a human, the AI or a replay can influence a player.
enum Skill { NONE, CROSS, HESI, BEHIND, SPIN, STEPBACK, COMBO, INOUT, HOP }        # COMBO: on the spot, the simulation picks the hand change
var move := Vector2.ZERO        # world x,z, length 0..1
var sprint := false
var shoot := false              # held
var pass_ball := false          # held; edge starts a pass, off ball it calls for the ball
var pass_kind := 0              # 0 chest, 1 lob, 2 bounce
var pass_to := -1               # explicit receiver, -1 = automatic
var skill: int = Skill.NONE     # one-tick request
var guard := false              # defensive stance / box out / set a screen
var call_screen := false
var screen_go := 0              # to the team-mate who set my screen: 1 roll to the hoop, 2 pop out behind the arc. Heard by the AI only
var ult := false                # the signature move
var alert := false              # the defender has read the pass in flight
var hand := 0                   # ticks he keeps a hand up for the ball: a pass without a direction goes to a raised hand (CR-160)
var no := false                 # he shakes his head at the one who calls: there is a man in the way
var sub_ms := 0.0               # release time inside the tick, from the input event time stamp

func copy_from(o: Intent) -> void:
	move = o.move; sprint = o.sprint; shoot = o.shoot; pass_ball = o.pass_ball; pass_kind = o.pass_kind
	pass_to = o.pass_to; skill = o.skill; guard = o.guard; call_screen = o.call_screen; screen_go = o.screen_go; alert = o.alert; ult = o.ult; sub_ms = o.sub_ms; hand = o.hand; no = o.no

func same(o: Intent) -> bool: return move == o.move and sprint == o.sprint and shoot == o.shoot and pass_ball == o.pass_ball and pass_kind == o.pass_kind and pass_to == o.pass_to and skill == o.skill and guard == o.guard and call_screen == o.call_screen and alert == o.alert and ult == o.ult and sub_ms == o.sub_ms and hand == o.hand and no == o.no
func clear() -> void:
	move = Vector2.ZERO; sprint = false; shoot = false; pass_ball = false; pass_kind = 0; pass_to = -1
	skill = Skill.NONE; guard = false; call_screen = false; screen_go = 0; alert = false; ult = false; sub_ms = 0.0; hand = 0; no = false
