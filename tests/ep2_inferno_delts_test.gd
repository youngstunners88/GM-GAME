extends Node
## FIX THE SHIT 4 J1 (founder 2026-12-14): "Inferno's side delts are still fucked. The texture is off and I noticed that it persists".
## Inferno is painted by projecting the founder's T-pose sheet from the front (tools/ep2_blender/rig_inferno_new.py). The deltoid's top,
## side and back faced away from that projection and took the sheet's rim light and, just past it, the blocky background fill the
## painter grew round him: the grey streak and the smeared cap he circled. tools/ep2_forge/fix_inferno_delts.py re-maps those UVs onto
## the black fur his own arm shows.
## This gate reads the model as the game imports it (src/episode2/assets/inferno_bull_rigged.glb): every vertex of each upper arm
## (skin weight on <Side>Shoulder + <Side>Arm > 0.5, from just over the shoulder joint to the elbow) samples the sheet at its UV:
##   - on the background fill (an 8x8 block of the sheet flatter than FLAT_SD, as the painter's 1/8-grid fill is): <= 1%
##   - on the rim light (luminance > RIM_LUM): <= 2%
## and the rest of him is untouched (the vertex count, the four clips); and (R1, 2026-12-17) no light streaks over the arm's black fur.
const GLB := "res://src/episode2/assets/inferno_bull_rigged.glb"
const SHEET := "res://src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg"   # the same image the GLB embeds
const CLOTH := "res://src/episode2/assets/inferno_bull_rigged_bandana_cloth.jpg"   # his bandana, surface 1 of the body mesh
const GRAIN := "res://src/episode2/assets/inferno_bull_rigged_back_grain.jpg"   # his sides and back, surface 2
## R1 (2026-12-17): 0.02 -> 0.003. The painter's fill is constant per block (measured 8x8 luminance sd <= 0.001 over the fill); the
## R1 fur pass evens the arm's fur to one black with faint strands (median block sd 0.010, 20% under 0.006), which 0.02 called "fill".
## 0.003 keeps 3x above the real fill; the gate still fails J1's arm (9ec40f2^: the UVs that sampled the fill).
const FLAT_SD := 0.003
const RIM_LUM := 0.42
const ARM_W := 0.5
const CAP_T := -0.35
var _checks := 0
var _fails := 0
var _img: Image
var _block_sd := {}


func check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	_img = Image.load_from_file(ProjectSettings.globalize_path(SHEET))
	check("the T-pose sheet loads (%s)" % SHEET, _img != null and _img.get_width() == 2048)
	var scene: Node = (load(GLB) as PackedScene).instantiate()
	add_child(scene)
	var mi: MeshInstance3D = null
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		if str(n.name) == "Inferno":
			mi = n
	check("Inferno's body mesh is in the model", mi != null and mi.skin != null)
	if mi == null or mi.skin == null or _img == null:
		_done()
		return
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / pos.size()
	var total := 0
	for k in mi.mesh.get_surface_count():
		total += (mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	check("his body is the shipped mesh (%d vertices)" % total, total > 20000)
	var anim: AnimationPlayer = scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	check("his four clips are still there", anim != null and anim.get_animation_list().size() >= 4)
	var skel: Skeleton3D = mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var bind := {}
	var bind_index := {}
	for i in mi.skin.get_bind_count():
		var name: String = str(mi.skin.get_bind_name(i))
		if name == "" and skel != null:
			name = skel.get_bone_name(mi.skin.get_bind_bone(i))
		bind[name] = mi.skin.get_bind_pose(i).affine_inverse().origin
		bind_index[name] = i
	for side in ["Left", "Right"]:
		var a0: Vector3 = bind.get(side + "Arm", Vector3.ZERO)
		var a1: Vector3 = bind.get(side + "ForeArm", Vector3.ZERO)
		var axis: Vector3 = a1 - a0
		var length: float = axis.length()
		axis = axis.normalized()
		var want := [int(bind_index.get(side + "Shoulder", -1)), int(bind_index.get(side + "Arm", -1))]
		var n := 0
		var fill := 0
		var rim := 0
		for v in pos.size():
			var w := 0.0
			for k in per:
				if want.has(bones[v * per + k]):
					w += weights[v * per + k]
			if w <= ARM_W:
				continue
			var t: float = (pos[v] - a0).dot(axis) / length
			if t <= CAP_T or t >= 1.02:
				continue
			n += 1
			var px := Vector2i(clampi(int(uv[v].x * 2048.0), 0, 2047), clampi(int(uv[v].y * 2048.0), 0, 2047))
			if not _is_him(px):
				fill += 1
			if _img.get_pixelv(px).get_luminance() > RIM_LUM:
				rim += 1
		check("%s upper arm (%d vertices): %.1f%% sample the sheet's background fill (<= 1%%)" % [side, n, 100.0 * fill / maxf(1, n)],
			n > 200 and float(fill) / float(n) <= 0.01)
		check("%s upper arm: %.1f%% sample the sheet's rim light (<= 2%%)" % [side, 100.0 * rim / maxf(1, n)], float(rim) / float(maxi(n, 1)) <= 0.02)
	_no_zebra(arrays, per, bind_index)
	_every_inferno()
	_done()


## R1 (founder 2026-12-17: "Why is there always an new issue with Inferno's arms!!! ... He's not a fucking zebra!!!"). The checks above
## ask whether the arm's UVs land on the painted figure; J1's arm and K1's both passed them while the founder saw stripes, because
## what striped him was ON the figure: the painter's grey sheen and light fur strands, smeared round the arm by its UVs into light
## lines over the black. This samples the sheet across every arm triangle (Shoulder + Arm + ForeArm weight > 0.5 on all three
## corners, 10 points each, where the game draws them) and counts the colourless texels (his fur, its sheen) brighter than his fur by
## more than ZEBRA_DL. Measured (the same rule in Python over the rasterised triangles): J1 33.7%, K1 18.5%, R1 4.7%.
const ZEBRA_DL := 0.06
const ZEBRA_MAX := 0.08


func _no_zebra(arrays: Array, per: int, bind_index: Dictionary) -> void:
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var want: Array = []
	for side in ["Left", "Right"]:
		for b in ["Shoulder", "Arm", "ForeArm"]:
			want.append(int(bind_index.get(side + b, -1)))
	var arm := PackedByteArray()
	arm.resize(uv.size())
	for v in uv.size():
		var w := 0.0
		for k in per:
			if want.has(bones[v * per + k]):
				w += weights[v * per + k]
		arm[v] = 1 if w > 0.5 else 0
	var lums := PackedFloat32Array()
	var bary: Array = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 1, 1) / 3.0, Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5),
		Vector3(0.5, 0, 0.5), Vector3(0.66, 0.17, 0.17), Vector3(0.17, 0.66, 0.17), Vector3(0.17, 0.17, 0.66)]
	for t in range(0, idx.size(), 3):
		var a: int = idx[t]
		var b: int = idx[t + 1]
		var c: int = idx[t + 2]
		if arm[a] == 0 or arm[b] == 0 or arm[c] == 0:
			continue
		for w3 in bary:
			var p: Vector2 = uv[a] * w3.x + uv[b] * w3.y + uv[c] * w3.z
			var col: Color = _img.get_pixel(clampi(int(p.x * 2048.0), 0, 2047), clampi(int(p.y * 2048.0), 0, 2047))
			if maxf(col.r, maxf(col.g, col.b)) - minf(col.r, minf(col.g, col.b)) < 0.13:
				lums.append(_lum(col))
	if lums.size() < 1000:
		check("R1: the arms' fur sampled (%d points)" % lums.size(), false)
		return
	var sorted: PackedFloat32Array = lums.duplicate()
	sorted.sort()
	var base: float = sorted[sorted.size() / 2]
	var light := 0
	for l in lums:
		if l > base + ZEBRA_DL:
			light += 1
	var share: float = float(light) / float(lums.size())
	check("R1: no zebra - %.1f%% of the arms' fur is a light streak over the black (fur %.3f, <= %.0f%%, %d points)" % [100.0 * share, base,
		100.0 * ZEBRA_MAX, lums.size()], share <= ZEBRA_MAX)


## FIX THE SHIT 5 K1 (founder 2026-12-15, image7: "The consistency of the texture on inferno is troublesome and still has not been
## resolved"). J1's fix was checked on the GLB; what the founder sees is Inferno as the ROOMS build him, from the pack. Two things
## had gone wrong between the two: CI excluded the sheet his skin samples from the web pack (0fda85b - the importer extracts
## it from the GLB and the imported scene points at the loose file, so without it he is untextured), and J1's re-mapped UVs
## marbled his arm from the side and back. This builds him exactly as the hideout and every interlude room do (Ep2Actor +
## walk/run/sit clip GLBs + the rooms' material pass) and checks every mesh he shows.
func _every_inferno() -> void:
	var rooms := {
		"res://src/episode2/chamber/smelting_facility.gd": "const BULL_RIG_MODEL := \"%s\"" % GLB,
		"res://src/episode2/chamber/interlude_base.gd": "b.setup(SmeltingFacilityChamber.BULL_RIG_MODEL",
		"res://src/episode2/cinematic/cliff_jump_cinematic.gd": "const BULL_MODEL := \"%s\"" % GLB,
	}
	for path in rooms:
		check("%s builds Inferno from %s" % [path.get_file(), GLB.get_file()], FileAccess.get_file_as_string(path).contains(rooms[path]))
	var b := Ep2Actor.new()
	add_child(b)
	var ok: bool = b.setup(GLB, SmeltingFacilityChamber.BULL_RIG_H, SmeltingFacilityChamber.BULL_HEIGHT,
		{"walk": SmeltingFacilityChamber.BULL_WALK_CLIP, "run": SmeltingFacilityChamber.BULL_RUN_CLIP}, ["Idle_02"])
	b.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
	Ep2Interlude._fix_bull_materials(b.model)
	check("Inferno builds as the rooms build him", ok and b.model != null)
	var skinned := 0
	var textured := 0
	var wrong := []
	for node in b.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.name == "MouthInside":
			continue
		if mi.skin != null:
			skinned += 1
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as BaseMaterial3D
			if m == null or m.albedo_texture == null:
				continue
			textured += 1
			if m.albedo_texture.resource_path != [SHEET, CLOTH, GRAIN][mini(k, 2)]:
				wrong.append("%s:%d %s" % [mi.name, k, m.albedo_texture.resource_path])
	check("one skinned body (the clip GLBs give animations, never a second mesh): %d" % skinned, skinned == 1)
	check("his front samples %s, his bandana %s, his back %s %s" % [SHEET.get_file(), CLOTH.get_file(), GRAIN.get_file(), wrong], textured == 3 and wrong.is_empty())
	var tex: Texture2D = load(SHEET)
	check("the sheet is an imported texture (%s)" % SHEET.get_file(), tex != null and tex.get_width() == 2048)
	var stored := true
	for path in [SHEET, CLOTH, GRAIN]:
		var imp := FileAccess.get_file_as_string(path + ".import")
		stored = stored and imp.contains("compress/mode=1") and imp.contains("mipmaps/generate=true")
	check("the sheet, the cloth and the grain are lossy-compressed and mipmapped (pack budget, no sparkle)", stored)
	var ci := FileAccess.get_file_as_string("res://.github/workflows/export-game.yml")
	var shipped := true
	for line in ci.split("\n"):
		if line.strip_edges().begins_with("exclude_filter=") and (line.contains(SHEET.trim_prefix("res://")) or line.contains(CLOTH.trim_prefix("res://")) or line.contains(GRAIN.trim_prefix("res://"))):
			shipped = false
	check("the web export does not leave the sheet, the cloth or the grain out of the pack (0fda85b)", ci != "" and shipped)
	b.queue_free()


## True on the founder's painted pixels: the painter's background fill is constant per 8x8 block; a flat block counts as his when most of
## its 5x5 block neighbourhood is detailed (closes flat patches of dark fur), as tools/ep2_forge/fix_inferno_delts.py measures it.
func _is_him(px: Vector2i) -> bool:
	var bx: int = px.x / 8
	var by: int = px.y / 8
	if _sd(bx, by) >= FLAT_SD:
		return true
	var detailed := 0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if _sd(bx + dx, by + dy) >= FLAT_SD:
				detailed += 1
	return detailed >= 15


func _sd(bx: int, by: int) -> float:
	if bx < 0 or by < 0 or bx >= 256 or by >= 256:
		return 0.0
	var key: int = by * 256 + bx
	if _block_sd.has(key):
		return _block_sd[key]
	var sum := 0.0
	var sq := 0.0
	for y in 8:
		for x in 8:
			var l: float = _lum(_img.get_pixel(bx * 8 + x, by * 8 + y))
			sum += l
			sq += l * l
	var mean: float = sum / 64.0
	var sd: float = sqrt(maxf(0.0, sq / 64.0 - mean * mean))
	_block_sd[key] = sd
	return sd


func _lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b


func _done() -> void:
	print("EP2_INFERNO_DELTS: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
