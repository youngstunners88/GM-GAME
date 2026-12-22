extends SceneTree
## tools/ep2_blender/rich_case_take.json (author_rich_case.py) -> src/episode2/extras/people/clips/rich_case.res: an AnimationLibrary with
## CaseOut / CaseBack on Rich's runtime skeleton. The lid, the rifle and the contact weights of the same frames ride along as metadata.
##   godot --headless --path . --script tools/ep2_motion/build_rich_case_take.gd
const SRC := "res://tools/ep2_blender/rich_case_take.json"
const OUT := "res://src/episode2/extras/people/clips/rich_case.res"
const TOL := 0.0006                      # rad / m: a key the neighbours already give is dropped


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC))
	var lib := AnimationLibrary.new()
	var fps: float = d["fps"]
	for name in d["takes"]:
		var tk: Dictionary = d["takes"][name]
		var an := Animation.new()
		an.length = tk["length"]
		var n: int = (tk["rot"] as Array).size()
		var keys := 0
		for b in (d["bones"] as Array).size():
			var qs: Array[Quaternion] = []
			for f in n:
				var a: Array = tk["rot"][f][b]
				qs.append(Quaternion(a[0], a[1], a[2], a[3]).normalized())
			var tr := an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(tr, NodePath("%s:%s" % [d["track_path"], d["bones"][b]]))
			var last := 0
			an.rotation_track_insert_key(tr, 0.0, qs[0])
			for f in range(1, n):
				var need := f == n - 1
				if not need:
					for m in range(last + 1, f + 1):                    # would the span last..f+1 still give every frame between?
						if qs[last].slerp(qs[f + 1], float(m - last) / float(f + 1 - last)).angle_to(qs[m]) > TOL:
							need = true
							break
				if need:
					an.rotation_track_insert_key(tr, minf(f / fps, an.length), qs[f])
					last = f
			keys += an.track_get_key_count(tr)
		var hp := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(hp, NodePath("%s:%s" % [d["track_path"], d["hips"]]))
		for f in n:
			var p: Array = tk["hips"][f]
			an.position_track_insert_key(hp, minf(f / fps, an.length), Vector3(p[0], p[1], p[2]))
		for k in ["lid", "grip", "pull"]: an.set_meta(k, PackedFloat32Array(tk[k]))
		for k in ["gun", "gun_in_hand"]:
			var flat := PackedFloat32Array()
			for row in tk[k]: flat.append_array(PackedFloat32Array(row))
			an.set_meta(k, flat)
		an.set_meta("fps", fps)
		an.set_meta("turn", Vector2(d["turn"][name][0], d["turn"][name][1]))
		lib.add_animation(name, an)
		print("RICH_CASE_TAKE ", name, " ", n, " frames ", keys, " keys")
	lib.set_meta("spot", Vector3(d["spot"][0], d["spot"][1], d["spot"][2]))
	lib.set_meta("case_yaw", float(d["case_yaw"]))
	lib.set_meta("rest", PackedFloat32Array(d["rest"]))
	lib.set_meta("lid_open", float(d["lid_open"]))
	var err := ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("RICH_CASE_TAKE saved ", err, " ", FileAccess.get_file_as_bytes(OUT).size(), " bytes")
	quit(err)
