class_name TouchLook
## How a button for a thumb looks, the same in both sports (CR-087 FS-05): a picture that says what it does, the word under it, and light on the one that is worth pressing now.
const HOLD := 0.6                            # s a button stays lit at least: advice that flickers is no advice
const SURE := 0.2                            # s something has to be the best thing before it is lit; a chance to shoot or to block does not wait
var best := ""                               # the button that is worth pressing now, "" = none
var glow := {}                               # button -> 0..1
var kept := 0.0
var shown := ""
var next := ""
var since := 0.0
var of := ""
## mode: what the buttons mean; when that changes, what was lit before says nothing any more
func step(dt: float, names: Array, mode := "") -> void:
	kept -= dt; since += dt; if mode != of: of = mode; shown = best; next = best; kept = HOLD
	if best != next: next = best; since = 0.0
	if next != shown and (next == "shoot" or kept <= 0.0 and since >= SURE): shown = next; kept = HOLD
	for k: String in names: glow[k] = move_toward(glow.get(k, 0.0), 1.0 if k == shown else 0.0, dt * 8.0)
func lit(k: String) -> float: return glow.get(k, 0.0)

## u: a hundredth of the height of the screen. veil: somebody stands behind it. alpha: what the player has chosen in the settings.
static func button(c: CanvasItem, u: float, at: Vector2, r: float, pic: String, word: String, col: Color, light: float, press: bool, alpha: float, veil := 1.0, foot := false) -> void:
	r = shell(c, u, at, r, col, light, press, alpha, veil); var a := alpha / 0.55
	var ink := Color(Kit.MIST, minf(1.0, a) * lerpf(0.55, 1.0, veil)); TouchGlyph.draw(c, pic, at + Vector2(0, -0.17) * r, r * 0.45, ink, col.lerp(Kit.INK, 0.42 * (1.0 - light)), foot)
	name_(c, word, at, r, ink)
## The disc and its rim alone; the button of the street puts a picture of its own on it (CR-099). Gives the radius that was drawn.
static func shell(c: CanvasItem, u: float, at: Vector2, r: float, col: Color, light: float, press: bool, alpha: float, veil := 1.0) -> float:
	var a := alpha / 0.55; r *= (0.93 if press else 1.0) * (1.0 + 0.05 * light)
	if light > 0.0: Ink.disc(c, at, r + 1.5 * u, Color(Kit.GOLD, 0.30 * light * veil))
	Ink.disc(c, at, r, Color(Kit.INK, minf(1.0, 0.52 * a) * veil)); Ink.disc(c, at, r * 0.90, Color(col.lerp(Kit.INK, 0.42 * (1.0 - light)), minf(1.0, (0.48 + 0.46 * maxf(light, float(press))) * a) * veil))
	Ink.ring(c, at, r, (0.45 + 0.35 * light) * u, Color(Kit.MIST.lerp(Kit.GOLD, maxf(light, float(press))), minf(1.0, 0.85 * a)))
	return r
## A skill waits under the button (CR-141): the whole button is gold, with the picture and the name of the skill. k: 0..1, how far it has turned.
static func art(c: CanvasItem, u: float, at: Vector2, r: float, a: String, word: String, k: float, press: bool, alpha: float, veil := 1.0) -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.010); r *= (0.93 if press else 1.0) * lerpf(1.0, 1.10, k); var b := minf(1.0, alpha / 0.55); var in_ := Color("2a1c02")
	Ink.ring(c, at, r + (1.2 + 1.8 * beat) * u, 0.7 * u, Color(Kit.GOLD, (0.85 - 0.55 * beat) * k)); Ink.disc(c, at, r, Color(in_, minf(1.0, b + 0.2))); Ink.disc(c, at, r * 0.93, Color(Kit.GOLD, minf(1.0, b + 0.35) * maxf(veil, 0.80)))
	Ink.ring(c, at, r * 0.86, 0.35 * u, Color(in_, 0.55)); ArtGlyph.draw(c, a, at + Vector2(0, -0.20) * r, r * 0.44, in_, Kit.GOLD); Kit.text(c, word, at + Vector2(0, 0.50) * r, maxi(18, int(r * 0.33)), in_, null, 1, 0, in_, r * 1.72)
static func name_(c: CanvasItem, word: String, at: Vector2, r: float, ink: Color) -> void: Kit.text(c, word, at + Vector2(0, 0.56) * r, maxi(18, int(r * 0.32)), ink, null, 1, 5, Color(Kit.INK, 0.85), r * 1.62)
## The signature move: a ring that fills with energy, bright when it is ready, and runs down while the move lasts.
static func ult(c: CanvasItem, u: float, at: Vector2, r: float, word: String, energy: float, left: float, press: bool, call_: bool, alpha: float, veil := 1.0) -> void:
	var full := energy >= 1.0; var now := left > 0.0; var on := full or now; var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009); var a := alpha / 0.55
	if press: r *= 0.93
	Ink.disc(c, at, r, Color(Kit.INK, minf(1.0, 0.62 * a) * veil)); if on: Ink.disc(c, at, r * 0.90, Color(Kit.RED, 0.95 * veil))
	Ink.ring(c, at, r, 1.2 * u, Color(Kit.INK, minf(1.0, a))); Ink.ring(c, at, r, 1.2 * u, Color(Kit.GOLD, 0.95), -PI / 2, -PI / 2 + TAU * clampf(left if now else energy, 0.0, 1.0))
	if call_ and full: Ink.ring(c, at, r + (1.0 + 1.6 * beat) * u, 0.6 * u, Color(Kit.GOLD, 0.9 - 0.6 * beat))
	var ink := Color(Kit.MIST, 1.0 if on else 0.55); Glyph.star(c, at + Vector2(0, -0.18) * r, r * 0.46, Color(Kit.GOLD if on else Kit.MIST, ink.a)); Kit.text(c, word, at + Vector2(0, 0.56) * r, maxi(18, int(r * 0.32)), ink, null, 1, 5, Color(Kit.INK, 0.85), r * 1.62)
