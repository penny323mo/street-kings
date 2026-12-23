extends SceneTree
## Fewer triangles for the people round the court (CR-034): meshoptimizer, as the engine has it, picks which points stay. Every part has its own share, so no arm and no shoe is sacrificed for a sleeve.
## Usage: godot --headless --path game -s ../tools/pipeline/lod.gd -- in.bin out.bin
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var f := FileAccess.open(a[0], FileAccess.READ); var o := FileAccess.open(a[1], FileAccess.WRITE); var n := f.get_32(); var log := ""
	for i in n:
		var nv := f.get_32(); var V := f.get_buffer(nv * 12).to_vector3_array(); var N := f.get_buffer(nv * 12).to_vector3_array(); var np := f.get_32(); var out := [PackedInt32Array(), PackedInt32Array()]
		for k in np:
			for level in 2: var ni := f.get_32(); var want := f.get_32(); out[level].append_array(_less(V, N, f.get_buffer(ni * 4).to_int32_array(), want))
		o.store_32(2)
		for q: PackedInt32Array in out: o.store_32(q.size()); o.store_buffer(q.to_byte_array()); log += "%d " % (q.size() / 3)
	print("lod: ", log); quit()
func _less(V: PackedVector3Array, N: PackedVector3Array, ix: PackedInt32Array, want: int) -> PackedInt32Array:
	if ix.size() <= want * 3: return ix
	# the points of this part only, so that the error is measured against its own size
	var at := {}; var v := PackedVector3Array(); var n := PackedVector3Array(); var j := PackedInt32Array(); var back := PackedInt32Array()
	for q in ix:
		if not at.has(q): at[q] = v.size(); v.append(V[q]); n.append(N[q]); back.append(q)
		j.append(at[q])
	var m := []; m.resize(Mesh.ARRAY_MAX); m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_INDEX] = j; var st := SurfaceTool.new(); st.create_from_arrays(m); var best := j; var th := 0.002
	while th < 0.6 and best.size() > want * 3 * 1.05:
		var r := st.generate_lod(th, want * 3)
		if r.size() > 0 and r.size() < best.size(): best = r
		th *= 1.35
	var out := PackedInt32Array(); for q in best: out.append(back[q])
	return out
