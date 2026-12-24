class_name FbMoods
extends RefCounted
## Bodies of a man who is not in the game for a moment (FB-ANIM-03): he has gone for a feint, or he sits out after a foul. The simulation says when and how long (fooled, fool, slow, out); it goes on moving him, here is only what he looks like.
## PLAN: as in FbMoves.FREE, begun at once. wrong: the first number of a foot place is counted along the way he is going wrong, not to his side; each foot keeps its own side of him. The leg on that side is the one of the rows "foot".
const PLAN := {
	"bite": {"wrong": true, "fade": [0.08, 0.16], "end": 0.46, "leave": [0.0, 0.17], "body": [          # his weight goes with the feint: the outer foot catches it, the chest wants back already and the hips still go on
		[0.00, 0.0, 0.08, 0.0, 0.0, 0.04, 0.0, 0.0, 0.20, 0.0, 0.40, 0.10, 0.9, 0.40, 0.0, 0.9],
		[0.10, 0.06, 0.12, -0.10, 0.02, 0.09, 0.0, 0.05, 0.28, -0.18, 0.70, 0.25, 0.6, 0.55, -0.10, 0.8],
		[0.20, 0.14, 0.12, -0.12, 0.03, 0.16, 0.0, -0.10, 0.26, -0.24, 1.05, 0.05, 0.45, 0.95, 0.25, 0.6],
		[0.33, 0.04, 0.08, -0.02, 0.0, 0.14, 0.0, -0.42, 0.18, 0.14, 1.30, 0.20, 0.45, 1.25, 0.30, 0.4],
		[0.46, 0.0, 0.08, 0.04, 0.0, 0.08, 0.0, -0.25, 0.20, 0.06, 1.00, 0.15, 0.7, 0.90, 0.15, 0.6]],
		"foot": [[0.16, 0.46, -1.0, 0.03, 0.40, 0.0, 0.0, 1]], "other": [[0.36, 0.0, -1.0, -0.05, 0.15, 0.0, 0.0, 1]]},
	"lunge": {"wrong": true, "fade": [0.08, 0.16], "end": 0.48, "leave": [0.0, 0.20], "body": [          # he runs on at where the ball was: a long step, the heel goes in, he sits back over it
		[0.00, 0.0, 0.10, 0.0, 0.0, 0.04, 0.0, 0.0, 0.24, 0.0, 0.40, -0.10, 1.0, 0.40, 0.20, 1.0],
		[0.10, 0.06, 0.18, 0.0, 0.0, 0.08, 0.0, -0.10, 0.36, 0.0, 0.55, -0.35, 0.8, 0.55, 0.60, 0.8],
		[0.22, 0.0, 0.04, 0.0, 0.0, 0.15, 0.0, 0.0, 0.10, 0.04, 1.00, 0.20, 0.6, 0.95, 0.45, 0.6],
		[0.35, -0.06, -0.10, 0.0, 0.0, 0.16, -0.02, 0.18, -0.02, 0.08, 1.30, 0.35, 0.45, 1.20, 0.30, 0.45],
		[0.48, 0.0, 0.06, 0.0, 0.0, 0.08, 0.0, 0.10, 0.16, 0.03, 0.95, 0.15, 0.7, 0.90, 0.10, 0.7]],
		"foot": [[0.18, 0.56, -1.0, 0.0, 0.15, 0.0, 0.0, 1]], "other": [[0.40, -0.20, -1.0, 0.0, 0.30, 0.0, 0.0, 1]]}}
## Chest and arms over whatever his legs do; rows as in FbCheer.RUN.
const HEAVY := [[0.0, 0.0, 0.04, 0.0, 0.95, 0.10, 0.70, 0.0, 0.95, 0.10, 0.70, 0.0]]          # until his legs obey him again he keeps his balance with his arms
const ME := [          # the whistle: his hands go up, who, me? and fall down again
	[0.00, 0.0, 0.0, 0.0, 0.30, 0.10, 0.70, 0.0, 0.30, 0.10, 0.70, 0.0, 0.0, 0.0],
	[0.24, 0.0, -0.10, 0.0, 0.80, 0.55, 1.15, 0.45, 0.80, 0.55, 1.15, 0.45, 1.20, 0.0],
	[0.62, 0.0, -0.12, 0.0, 0.85, 0.60, 1.10, 0.50, 0.85, 0.60, 1.10, 0.50, 1.25, 0.0],
	[0.95, 0.0, 0.10, 0.0, 0.25, 0.05, 0.30, 0.0, 0.25, 0.05, 0.30, 0.0, 0.0, 0.0]]
const OFF := [          # walks to the side with his head down, the arms hang
	[0.00, 0.05, 0.16, 0.02, 0.20, 0.12, 0.30, 0.0, 0.20, -0.12, 0.30, 0.0],
	[0.50, -0.05, 0.18, -0.02, 0.20, -0.12, 0.30, 0.0, 0.20, 0.12, 0.30, 0.0],
	[1.00, 0.05, 0.16, 0.02, 0.20, 0.12, 0.30, 0.0, 0.20, -0.12, 0.30, 0.0]]
const WAIT := [          # hands on his hips, he watches the others play and breathes
	[0.00, 0.0, 0.05, 0.03, 0.85, -0.35, 1.70, -0.90, 0.85, -0.35, 1.70, -0.90],
	[0.90, 0.0, 0.01, 0.03, 0.89, -0.37, 1.70, -0.90, 0.89, -0.37, 1.70, -0.90],
	[1.80, 0.0, 0.05, 0.03, 0.85, -0.35, 1.70, -0.90, 0.85, -0.35, 1.70, -0.90]]
