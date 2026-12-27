class_name Photos
## Hands a photo to whoever plays (CR-136). In a browser the page shows it, to be kept or shared from there; elsewhere it is a file among the pictures. The game sends it nowhere.
static var dir := ""                         # tests put it somewhere else
static var last: PackedByteArray             # what has been given last, for the tests
static func give(im: Image, name: String) -> String:
	last = im.save_jpg_to_buffer(0.92); var d := dir if dir != "" else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Street Kings"); DirAccess.make_dir_recursive_absolute(d); var f := FileAccess.open(d.path_join(name), FileAccess.WRITE)
	if f == null: return "-"
	f.store_buffer(last); return d.path_join(name)
## In a browser: the page takes the picture out of its own canvas, for the engine there cannot write a JPEG. Only right after a picture has been drawn; the browser empties the canvas when it has shown it.
static func page(name: String) -> void: JavaScriptBridge.eval("window.__photo && window.__photo('%s', %s)" % [name, JSON.stringify({"hold": Tx.s("photo.hold"), "share": Tx.s("photo.share"), "save": Tx.s("photo.save"), "back": Tx.s("back")})])
static func name_of(place: String) -> String: var t := Time.get_datetime_dict_from_system(); return "street-kings-%s-%04d%02d%02d-%02d%02d%02d.jpg" % [place, t.year, t.month, t.day, t.hour, t.minute, t.second]
