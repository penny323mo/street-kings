class_name Faces
extends Node
## Small pictures of the characters for the menus (CR-092). Each is taken once, by a camera before the real model, so it always shows what he wears now and costs no download.
## of(id) gives the picture, or null while it is still being taken: whoever draws asks again.
const SIDE := 144
static var pics := {}                       # what it shows -> Texture2D
static var asked: Array[Array] = []
static var busy := {}                       # before the camera now
static var made := 0                       # goes up with every new picture
static func key(id: String, them: bool) -> String: return "%s %s %d" % [id, them, hash([SaveGame.data.wear.get(id), MyPlayer.data() if id == MyPlayer.ID else null])]
static func of(id: String, them := false) -> Texture2D:
	var k := key(id, them); if pics.has(k): return pics[k]
	if not Packs.here(Packs.of_people([id])): return null          # he has not come yet (CR-225); whoever draws asks again
	if not busy.has(k) and not asked.any(func(q: Array) -> bool: return q[0] == k): asked.append([k, id, them])
	return null
## Faces the next page will want. They are taken one by one while the first page stands there, so that no page opens with empty plates; an open page always goes first.
static var later: Array[Array] = []
const PAUSE := 0.25                          # s between two of them: each costs the work of a part of one picture
const FIRST := ["menu", "fb_hub"]
var rest := 1.0
static func ahead(ids: Array) -> void: later.assign(ids.map(func(id: String) -> Array: return [id, false]) + ids.map(func(id: String) -> Array: return [id, true]))
func _exit_tree() -> void: pics.clear(); asked.clear(); busy.clear(); later.clear()
func _process(dt: float) -> void:
	if asked.is_empty():
		if later.is_empty() or not get_parent().get("current") in FIRST: rest = 1.0; return
		rest -= dt; if rest > 0.0: return
		rest = PAUSE; var n: Array = later.pop_front(); of(n[0], n[1]); if not Packs.here(Packs.of_people([n[0]])): later.append(n)          # his turn comes again
	if asked.is_empty(): return
	var q: Array = asked.pop_front(); if DisplayServer.get_name() == "headless": pics[q[0]] = PlaceholderTexture2D.new(); made += 1; return
	_take(q[0], q[1], q[2])                 # one for each frame of the screen
func _take(k: String, id: String, them: bool) -> void:
	for old: String in pics.keys(): if old.begins_with("%s %s " % [id, them]): pics.erase(old)          # he has changed his clothes
	busy[k] = true; var v := CharView.new(Vector2(SIDE, SIDE)); v.visible = false; add_child(v); v.size = Vector2(SIDE, SIDE); v.set_process(false)
	v.bare = true; v.show_char(id); v.yaw = 0.42; v.model.expression(1)
	if them: v.model.dress(1); v.model.grey(true)
	v._process(0.4); var sk := v.model.skel; var at := v.model.transform * sk.get_bone_global_pose(sk.find_bone("head")).origin; v.cam.fov = 14; v.cam.position = at + Vector3(0, 0.10, 2.05)          # wherever the pose has put his head
	v.vp.render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	busy.erase(k); if not is_instance_valid(v): return
	var im := v.vp.get_texture().get_image(); if im != null and not im.is_empty(): im.convert(Image.FORMAT_RGBA8); im.generate_mipmaps(); pics[k] = ImageTexture.create_from_image(im); made += 1
	v.queue_free()
