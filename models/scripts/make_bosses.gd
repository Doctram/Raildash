extends SceneTree
# Builds the boss models and saves them as .glb files (a common 3D model format) in glb/.
# It then packs those files into the game, ../index.html, so the game stays one file.
#   godot --headless --path models --script scripts/make_bosses.gd             (all bosses)
#   godot --headless --path models --script scripts/make_bosses.gd -- molgrath (just one)
const BOSSES := ["molgrath", "scyrus", "conductor"]
const GAME := "res://../index.html"

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for boss: String in BOSSES:
		if only.size() and not boss in only: continue
		if not FileAccess.file_exists("res://scripts/%s.gd" % boss): continue
		var t0 := Time.get_ticks_msec()
		var makers: Dictionary = load("res://scripts/%s.gd" % boss).build()
		var names := makers.keys()
		var done := []; done.resize(names.size())
		# sculpt all the parts at the same time, one per processor core
		var job := WorkerThreadPool.add_group_task(func(i: int) -> void: done[i] = makers[names[i]].call(), names.size())
		WorkerThreadPool.wait_for_group_task_completion(job)
		var root := Node3D.new(); root.name = boss
		var meshes := {}
		var tris := 0
		for i in names.size():
			var part: String = names[i]
			var s: Sculpt = done[i]
			if s == null: push_error("%s: the part '%s' failed to build" % [boss, part]); quit(1); return
			var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED
			meshes[part] = s.to_mesh(); meshes[part].surface_set_material(0, m)
			tris += s.idx.size() / 3
			print("   %s: %d points, %d triangles" % [part, s.verts.size(), s.idx.size() / 3])
		# put him together for the .glb file, so it looks right in any 3D viewer
		for spot: Array in load("res://scripts/%s.gd" % boss).pose():
			var mi := MeshInstance3D.new()
			if spot[0].begins_with("*"):                         # a plain glowing ball standing in for a core or a lamp
				var ball := SphereMesh.new(); ball.radius = spot[2]; ball.height = spot[2] * 2.0; ball.radial_segments = 20; ball.rings = 10
				var m := StandardMaterial3D.new(); m.emission_enabled = true
				m.albedo_color = {"*lamp0": Color(1, 0.2, 0.15), "*lamp1": Color(1, 0.75, 0), "*lamp2": Color(0.2, 0.9, 0.45)}.get(spot[0], Color(1, 0.65, 0.25)); m.emission = m.albedo_color
				ball.material = m; mi.mesh = ball; mi.position = spot[1]
			else:
				var part: String = spot[0]
				mi.transform = spot[1]
				if mi.transform.basis.determinant() < 0.0:           # a part for the other side: build a true mirror copy of it
					if not meshes.has(part + "_mirror"):
						meshes[part + "_mirror"] = done[names.find(part)].mirrored().to_mesh()
						meshes[part + "_mirror"].surface_set_material(0, meshes[part].surface_get_material(0))
					mi.mesh = meshes[part + "_mirror"]; mi.transform = mi.transform * Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
				else: mi.mesh = meshes[part]
			mi.name = spot[0].trim_prefix("*"); root.add_child(mi, true); mi.owner = root
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var path := ProjectSettings.globalize_path("res://glb/%s.glb" % boss)
		var err := doc.append_from_scene(root, state)
		if err == OK: err = doc.write_to_filesystem(state, path)
		if err != OK: push_error("Could not save %s: %s" % [path, error_string(err)]); quit(1); return
		print("%s: %d triangles, %d KB, %.1f s" % [boss, tris, FileAccess.get_file_as_bytes(path).size() / 1024, (Time.get_ticks_msec() - t0) / 1000.0])
		root.free()
		if not _put_in_game(boss, names, done): quit(1); return
	quit()

# Packs one boss small enough to live inside index.html, and swaps it in for the old copy there.
# Layout: a short text label (JSON: each part's name, sizes and position range), a line break, then for every part
# its points (3 whole numbers from 0 to 65535), its colours (4 numbers from 0 to 255) and its triangles.
# All of that is zipped and written as text letters, because a web page can only hold text.
func _put_in_game(boss: String, names: Array, done: Array) -> bool:
	var label := []
	var body := PackedByteArray()
	for i in names.size():
		var s: Sculpt = done[i]
		var lo := Vector3.ONE * 1e9
		var hi := -lo
		for v in s.verts: lo = lo.min(v); hi = hi.max(v)
		var size := (hi - lo).max(Vector3.ONE * 0.001)
		var pts := PackedByteArray(); pts.resize(s.verts.size() * 6)
		var cols := PackedByteArray(); cols.resize(s.verts.size() * 4)
		for k in s.verts.size():
			var q := (s.verts[k] - lo) / size * 65535.0
			pts.encode_u16(k * 6, roundi(q.x)); pts.encode_u16(k * 6 + 2, roundi(q.y)); pts.encode_u16(k * 6 + 4, roundi(q.z))
			cols.encode_u32(k * 4, s.cols[k].to_abgr32())
		var tris := PackedByteArray(); tris.resize(s.idx.size() * 2)
		for k in s.idx.size(): tris.encode_u16(k * 2, s.idx[k])
		label.append({n = names[i], v = s.verts.size(), i = s.idx.size(), lo = [snappedf(lo.x, 1e-4), snappedf(lo.y, 1e-4), snappedf(lo.z, 1e-4)],
			size = [snappedf(size.x, 1e-4), snappedf(size.y, 1e-4), snappedf(size.z, 1e-4)]})
		body.append_array(pts); body.append_array(cols); body.append_array(tris)
	var raw := (JSON.stringify(label) + "\n").to_utf8_buffer()
	raw.append_array(body)
	var text := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP))
	var html := FileAccess.get_file_as_string(GAME)
	var open := '<script type="text/plain" id="model-%s">' % boss
	var a := html.find(open)
	if a < 0: push_error("index.html has no slot for %s" % boss); return false
	a += open.length()
	var b := html.find("</script>", a)
	html = html.substr(0, a) + text + html.substr(b)
	var f := FileAccess.open(GAME, FileAccess.WRITE)
	if f == null: push_error("Could not write index.html"); return false
	f.store_string(html); f.close()
	print("   packed into index.html: %d KB" % (text.length() / 1024))
	return true
