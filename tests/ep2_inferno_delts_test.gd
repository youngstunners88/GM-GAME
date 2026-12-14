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
## and the rest of him is untouched (the vertex count, the four clips).
const GLB := "res://src/episode2/assets/inferno_bull_rigged.glb"
const SHEET := "res://src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg"   # the same image the GLB embeds
const FLAT_SD := 0.02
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
	check("his body is the shipped mesh (%d vertices)" % pos.size(), pos.size() > 20000)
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
	_done()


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
