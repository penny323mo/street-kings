class_name CageBall
extends Node3D
## A football that lies in the cage: whoever runs into it drives it before him, it rolls, comes back from the boards and can be run into a goal. A toy for those who only walk about; the match has a simulation of its own (game/fb).
const VIEW := "res://fb/view/fb_ball_view.gd"
const R := 0.11
var field := Rect2()                       # inside the boards
var mouth := 1.3                           # half a goal
var p := Vector3.ZERO
var v := Vector3.ZERO
var ball: Node3D                           # FbBallView
var shade: MeshInstance3D
var cool := 0
var in_goal := 0                           # ticks since it went in, 0 = it is in play
var goals := 0
var pinned := 0                            # ticks he has held it fast in a corner
## Null when the football half of the game is not there: then there is no football to draw.
static func make(cage: Array) -> CageBall:
	if not ResourceLoader.exists(VIEW): return null
	var c := CageBall.new(); c.field = Rect2(cage[0], cage[1], cage[2] - cage[0], cage[3] - cage[1]); c.ball = (load(VIEW) as GDScript).new(); c.ball.call("skin", "classic"); c.add_child(c.ball); c.ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.shade = MatchView.blob(0.17, 0.55); c.add_child(c.shade); c.spot(0.0); return c
func spot(h: float) -> void: var m := field.get_center(); p = Vector3(m.x - 1.1, R + h, m.y + 0.8); v = Vector3.ZERO; in_goal = 0
## One tick. who: the man in the street. Gives back what is to be heard: "", "kick", "board", "goal".
func tick(who: PlayerSim, street: Street) -> String:
	const DT := 1.0 / 60.0
	var out := ""; cool = maxi(cool - 1, 0); var air := p.y > R + 0.005 or absf(v.y) > 0.05; v.y -= 9.8 * DT if air else 0.0; p += v * DT
	if p.y < R: p.y = R; v.y = -v.y * 0.55 if v.y < -0.7 else 0.0
	if not air: var s := Vector2(v.x, v.z).length(); var k := maxf(s - (0.75 + 0.22 * s) * DT, 0.0) / s if s > 0.02 else 0.0; v.x *= k; v.z *= k
	var q := Vector2(p.x, p.z); var c := field.get_center()
	if in_goal > 0:
		in_goal += 1; if absf(p.x - c.x) > field.size.x * 0.5 + 0.72: p.x = c.x + signf(p.x - c.x) * (field.size.x * 0.5 + 0.72); v.x *= -0.10
		v.z *= 0.95; p.z = clampf(p.z, c.y - mouth + 0.15, c.y + mouth - 0.15); if in_goal > 170: spot(1.6)          # somebody throws it back
		return out
	var d := q - who.pos; var l := d.length()
	pinned = pinned + 1 if l < Explore.BODY + R + 0.02 and Vector2(v.x, v.z).length() < 0.6 and absf(q.x - c.x) > field.size.x * 0.5 - 0.6 and absf(q.y - c.y) > field.size.y * 0.5 - 0.6 else 0
	if pinned > 20: var w := (c - q).normalized().rotated(0.5 if goals % 2 == 0 else -0.5) * 3.6; v = Vector3(w.x, 4.4, w.y); p.y = R + 0.02; pinned = 0; cool = 30; out = "kick"          # out of the corner it goes over his foot
	elif l < Explore.BODY + R and p.y < 0.7 and not (cool > 9):
		var n := d / l if l > 0.001 else Vector2(0, 1); q = who.pos + n * (Explore.BODY + R); var pace := who.vel.length()
		if pace > 0.4 and who.vel.dot(n) > 0.0 and cool == 0: var w := (who.vel / pace * 0.85 + n * 0.45).normalized() * (pace * 1.36 + 0.5); v = Vector3(w.x, 0.35 if pace > 4.0 else 0.0, w.y); cool = 9; out = "kick"
	var lo := field.position + Vector2(R, R); var hi := field.end - Vector2(R, R)
	if q.y < lo.y or q.y > hi.y: q.y = clampf(q.y, lo.y, hi.y); out = "board" if absf(v.z) > 1.2 else out; v.z *= -0.60; v.x *= 0.92
	if q.x < lo.x or q.x > hi.x:
		if absf(q.y - c.y) < mouth - R: in_goal = 1; goals += 1; out = "goal"
		else: q.x = clampf(q.x, lo.x, hi.x); out = "board" if absf(v.x) > 1.2 else out; v.x *= -0.60; v.z *= 0.92
	for r: Array in street.rnd:                                 # the three who stand there
		var e := q - Vector2(r[0], r[1]); if e.length() < float(r[2]) + R and e.length() > 0.001: var n := e.normalized(); q = Vector2(r[0], r[1]) + n * (float(r[2]) + R); var w := Vector2(v.x, v.z); w -= n * minf(w.dot(n), 0.0) * 1.5; v.x = w.x; v.z = w.y
	p.x = q.x; p.z = q.y; return out
func show_(dt: float) -> void: ball.call("step", p, Vector3.ZERO, v, dt); shade.position = Vector3(p.x, 0.014, p.z); shade.scale = Vector3.ONE * (1.0 + p.y)
