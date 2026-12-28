class_name FbIntent
extends RefCounted
## The only way a human, the AI or a replay can influence a football player.
enum Skill { NONE, STEP_OVER, SCISSORS, BODY_FEINT, BALL_ROLL, DRAG_BACK, ROULETTE, ELASTICO, REV_ELASTICO, NUTMEG, RAINBOW, HEEL_FLICK, FAKE_SHOT, FAKE_PASS, STOP_GO, CUT, AUTO, CROQUETA }          # AUTO: the simulation picks what suits the moment
enum PassKind { GROUND, LOFTED, THROUGH }
var move := Vector2.ZERO        # world x, z, length 0..1
var aim := Vector2.ZERO         # where a kick goes, if not the way he runs (a stick has only one direction: then this stays zero)
var sprint := false
var shoot := false              # held: power; released: the kick
var pass_ball := false          # held: weight of the pass; off the ball it calls for the ball
var pass_kind: int = PassKind.GROUND
var pass_to := -1               # explicit receiver, -1 = by direction, -2 = to nobody, just that way
var skill: int = Skill.NONE     # one-tick request
var shield := false             # with the ball: body between ball and man; without it: jockey
var tackle := false             # one-tick: stand-up tackle, a foot goes in
var slide := false              # one-tick: sliding tackle or block
var curl := 0.0                 # -1..1: bend asked for on a shot or a cross
var chip := false               # the shot is lifted
var ult := false                # the signature move
## The way a kick is meant to go.
func way() -> Vector2: return move if aim == Vector2.ZERO else aim
func copy_from(o: FbIntent) -> void:
	move = o.move; aim = o.aim; sprint = o.sprint; shoot = o.shoot; pass_ball = o.pass_ball; pass_kind = o.pass_kind; pass_to = o.pass_to; skill = o.skill
	shield = o.shield; tackle = o.tackle; slide = o.slide; curl = o.curl; chip = o.chip; ult = o.ult
func clear() -> void: copy_from(NEUTRAL)
## Nothing is asked for.
func still() -> bool: return move == Vector2.ZERO and skill == Skill.NONE and not (sprint or shoot or pass_ball or shield or tackle or slide or ult)
static var NEUTRAL := FbIntent.new()
