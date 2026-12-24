class_name Ep2LilBluntArms
extends RefCounted

const SKIN_ALBEDO := "res://src/episode2/assets/lil_blunt_forearm_skin_albedo.png"
const SKIN_NORMAL := "res://src/episode2/assets/lil_blunt_forearm_skin_normal.png"
## The skin tile is wrapped this many times round the arm (the baked tile is 144 x 384 texels: 2 x 2 mirrored copies of one 72 x 192 island).
const TILES_AROUND := 3.0
## The grown arm starts this far back inside the glove's own forearm (the cut ring of the Tripo mesh is not round: the overlap hides the seam).
const OVERLAP := 0.05
## Grown forearm from the glove's cut to the elbow, in the glove's model metres (fist to cut is 0.40: his forearm is a hand and a half).
const ELBOW_AT := 0.26
## No tighter than the arm is thick: a tighter turn folds the inside of the elbow through itself.
const ELBOW_TURN_R := 0.12
const SEGS := 20

## The surface that is his glove on a weapon whose scan includes the hands (tools/ep2_forge/olive_gloves.py). It wears his leather as baked:
## the passes that gild or polish the gun leave it alone.
const GLOVE_SURFACE := "LilBluntGlove"

static var _skin: StandardMaterial3D = null


static func is_glove(m: Material) -> bool:
	return m != null and m.resource_name == GLOVE_SURFACE


## His glove (right, or the mirrored left), exactly as the guns use it. Marked "his_own" so no pose re-tints it.
static func glove(left: bool) -> Node3D:
	var packed: PackedScene = load(Ep2Extras.GUN_HAND) as PackedScene
	if packed == null:
		return null
	var hand: Node3D = Ep2ArmoryGunView.left_hand(packed) if left else packed.instantiate() as Node3D
	hand.name = "GunHandLeft" if left else "GunHand"
	hand.set_meta("his_own", true)
	return hand


## The glove's own material with its atlas swapped for the forearm tile: same roughness, colour, normal strength, shading: his complexion.
static func skin_material() -> StandardMaterial3D:
	if _skin != null:
		return _skin
	var base: StandardMaterial3D = null
	var packed: PackedScene = load(Ep2Extras.GUN_HAND) as PackedScene
	if packed != null:
		var h: Node = packed.instantiate()
		for mi in h.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh != null and m.mesh.surface_get_material(0) is StandardMaterial3D:
				base = m.mesh.surface_get_material(0) as StandardMaterial3D
				break
		h.free()
	_skin = base.duplicate() as StandardMaterial3D if base != null else StandardMaterial3D.new()
	_skin.resource_name = "ForearmSkin"
	_skin.albedo_texture = load(SKIN_ALBEDO) as Texture2D
	_skin.normal_enabled = true
	_skin.normal_texture = load(SKIN_NORMAL) as Texture2D
	_skin.texture_repeat = true
	_skin.uv1_scale = Vector3.ONE
	_skin.uv1_offset = Vector3.ZERO
	return _skin


## Grow his bare arm out of a glove placed in its parent: from the glove's cut (Ep2ArmoryGunView.HAND_CUT) along its forearm, at its own radius,
## bent at the elbow so the upper arm heads along `upper_parent` (a direction in the glove's PARENT frame). `upper_len` is the upper arm's
## length in glove metres: long enough to leave the frame, short enough that its end is never in front of the eye.
static func grow_arm(hand: Node3D, left: bool, upper_parent: Vector3, upper_len: float = 0.9, min_deg: float = 0.0) -> MeshInstance3D:
	var axis: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FOREARM, left).normalized()
	var cut: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_CUT, left) - axis * OVERLAP
	var to_local: Vector3 = (hand.transform.basis.inverse() * upper_parent).normalized()
	var bend := {"at": ELBOW_AT + OVERLAP, "to": to_local, "r": ELBOW_TURN_R, "min_deg": min_deg}
	var arm := MeshInstance3D.new()
	arm.name = "ForearmSkin"
	arm.mesh = arm_mesh(cut, axis, Ep2ArmoryGunView.HAND_CUT_R, ELBOW_AT + OVERLAP, upper_len, bend)
	arm.set_meta("his_own", true)
	var e: Dictionary = Ep2BowView._elbow(cut, axis, bend)
	arm.set_meta("arm_cut", {"at": cut, "axis": axis, "elbow": ELBOW_AT + OVERLAP, "to": e.get("to", axis), "bend": bend,
		"r": Ep2ArmoryGunView.HAND_CUT_R, "r_max": Ep2ArmoryGunView.HAND_CUT_R * 1.01, "len": ELBOW_AT + OVERLAP + float(e.get("arc", 0.0)) + upper_len})
	hand.add_child(arm)
	return arm


static var _arms: Dictionary = {}

## One tube of constant radius `r` (no flare, no folds): `fore` along `axis` to the elbow, round the elbow, `upper` along the upper arm.
## UVs run continuously round and along it (u: TILES_AROUND tiles per turn; v at the tile's own aspect), so the leaf pattern is one skin.
## The same arm is one shared mesh, however many rooms and weapons wear it.
static func arm_mesh(cut: Vector3, axis: Vector3, r: float, fore: float, upper: float, bend: Dictionary) -> ArrayMesh:
	var key: Array = [cut, axis, r, fore, upper, bend]
	if not _arms.has(key):
		_arms[key] = _grow_arm(cut, axis, r, fore, upper, bend)
	return _arms[key]


static func _grow_arm(cut: Vector3, axis: Vector3, r: float, fore: float, upper: float, bend: Dictionary) -> ArrayMesh:
	var e: Dictionary = Ep2BowView._elbow(cut, axis, bend)
	var total: float = fore + (float(e["arc"]) if not e.is_empty() else 0.0) + upper
	var stations: Array = []
	var d: float = 0.0
	while d < total:
		stations.append(d)
		var in_arc: bool = not e.is_empty() and d >= fore - 0.02 and d <= fore + float(e["arc"]) + 0.02
		d += 0.012 if in_arc else 0.05
	stations.append(total)
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
	var up: Vector3 = side.cross(axis).normalized()
	var around: float = TAU * r
	var tile_h: float = around / TILES_AROUND * (384.0 / 144.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in stations.size():
		var dk: float = stations[k]
		var centre: Vector3 = cut + axis * dk
		var turn := Basis.IDENTITY
		if not e.is_empty():
			var fr: Array = Ep2BowView._ring_at(e, dk)
			centre = fr[0]
			turn = fr[1]
		for i in SEGS + 1:
			var a: float = TAU * float(i) / float(SEGS)
			var radial: Vector3 = turn * (side * cos(a) + up * sin(a))
			st.set_normal(radial)
			st.set_uv(Vector2(float(i) / float(SEGS) * TILES_AROUND, dk / tile_h))
			st.add_vertex(centre + radial * r)
	var row: int = SEGS + 1
	for k in stations.size() - 1:
		for i in SEGS:
			var a0: int = k * row + i
			var b0: int = (k + 1) * row + i
			for idx in [a0, b0 + 1, b0, a0, a0 + 1, b0 + 1]:               # clockwise seen from outside (Godot's front)
				st.add_index(idx)
	st.generate_tangents()
	st.set_material(skin_material())
	return st.commit()


## Open a glove's closed fist round something of radius `r` (glove metres) that stands along the fist's axis: every point keeps its
## direction from the axis and moves out just enough to clear it, fading to nothing at `reach`. Skin, colour and texture stay his own.
static func open_round(hand: Node3D, left: bool, r: float, reach: float = 0.34) -> void:
	var axis: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_AROUND, left).normalized()
	var fist: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FIST, left)
	for n in hand.find_children("*", "MeshInstance3D", true, false) + ([hand] if hand is MeshInstance3D else []):
		var mi: MeshInstance3D = n
		if mi.mesh == null or mi.name == "ForearmSkin":
			continue
		var to_hand := Transform3D()
		var up: Node = mi
		while up != hand:
			to_hand = (up as Node3D).transform * to_hand
			up = up.get_parent()
		var back: Transform3D = to_hand.affine_inverse()
		var out := ArrayMesh.new()
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for k in v.size():
				var p: Vector3 = to_hand * v[k] - fist
				var along: Vector3 = axis * p.dot(axis)
				var off: Vector3 = p - along
				var d: float = off.length()
				if d < reach and d > 1e-5:
					v[k] = back * (fist + along + off / d * (r + d * (reach - r) / reach))
			a[Mesh.ARRAY_VERTEX] = v
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(i, mi.mesh.surface_get_material(i))
		mi.mesh = out


# --- the muscled forearm --------------------------------------------------------------------------------------------------

const ARM_MAPS := "res://src/episode2/extras/armory/lil_blunt_forearm_%s.png"
## The bracer's mouth on the glove (right hand, glove metres): its centre and the way it opens. The glove's own arm is cut off here.
const MOUTH := Vector3(0.262, 0.175, 0.0)
const MOUTH_OUT := Vector3(0.946, -0.324, 0.0)
## White where the glove's texture is its own short arm (tools/ep2_forge/bake_glove_arm_mask.py); no arm skin lies deeper in than STUB_FROM.
const STUB_MASK := "res://src/episode2/extras/armory/lil_blunt_glove_arm_mask.png"
const STUB_FROM := -0.07
## Past here there is no leather left: everything goes.
const STUB_ALL := 0.045
## The arm starts this far inside the bracer and runs ARM_LEN to past the elbow.
const ARM_INSIDE := 0.07
const ARM_LEN := 0.9
const WRIST_R := 0.107
const BELLY_R := 0.165
## The outline wrist to elbow, printed by tools/ep2_forge/bake_forearm.py: half width and middle, in widest half widths.
const PROFILE := [Vector2(0.570, 0.000), Vector2(0.563, 0.010), Vector2(0.603, 0.016), Vector2(0.641, 0.018), Vector2(0.726, 0.039), Vector2(0.829, 0.073), Vector2(0.907, 0.089), Vector2(0.973, 0.096), Vector2(1.000, 0.098), Vector2(0.982, 0.098), Vector2(0.919, 0.096), Vector2(0.830, 0.091), Vector2(0.780, 0.115), Vector2(0.751, 0.127), Vector2(0.787, 0.121), Vector2(0.808, 0.123), Vector2(0.792, 0.117)]
## How far veins, leaves and muscle stand out of the skin (glove metres), and the arm's depth against its width.
const RELIEF := 0.009
const DEPTH := 0.92
## Where the elbow is in the picture (0 wrist .. 1 its end), the upper arm's half width past it, and how tight a bent elbow turns.
const ELBOW_K := 0.8
const UPPER_R := 0.158
const BEND_R := 0.17
## The skin picture is studio-lit: this brings it to the picture's depth of green under the game's sun.
const FOREARM_TONE := Color(0.62, 0.66, 0.60)
const ARM_AROUND := 72
const ARM_ALONG := 110

static var _muscle_skin: StandardMaterial3D = null


static func forearm_material() -> StandardMaterial3D:
	if _muscle_skin == null:
		_muscle_skin = skin_material().duplicate() as StandardMaterial3D
		_muscle_skin.albedo_texture = load(ARM_MAPS % "albedo") as Texture2D
		_muscle_skin.normal_texture = load(ARM_MAPS % "normal") as Texture2D
		_muscle_skin.texture_repeat = false
		_muscle_skin.roughness_texture = null
		_muscle_skin.metallic_texture = null
		_muscle_skin.metallic = 0.0
		_muscle_skin.roughness = 0.82
		_muscle_skin.metallic_specular = 0.3
		_muscle_skin.albedo_color = FOREARM_TONE
	return _muscle_skin


static func mouth(left: bool) -> Vector3:
	return Ep2ArmoryGunView._side(MOUTH, left)


## His half width (x) and sideways middle (y) at `k` (0 wrist .. 1 past the elbow), in glove metres.
static func arm_outline(k: float) -> Vector2:
	var f: float = clampf(k, 0.0, 1.0) * float(PROFILE.size() - 1)
	var i: int = mini(int(f), PROFILE.size() - 2)
	var p: Vector2 = (PROFILE[i] as Vector2).lerp(PROFILE[i + 1], f - float(i))
	var thin: float = (PROFILE[0] as Vector2).x
	return Vector2(lerpf(WRIST_R, BELLY_R, (p.x - thin) / (1.0 - thin)), p.y * BELLY_R)


## Cut the glove's own arm off at the bracer's mouth and grow his muscled arm out of it. `front` (glove frame) is the side with the veins and
## leaves: turn it to his eye. `length` past ARM_LEN runs on into the upper arm; `along` (glove frame) is where it heads, by default the way the
## bracer opens.
static func grow_forearm(hand: Node3D, left: bool, front: Vector3, length: float = ARM_LEN, along: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	_cut_at_bracer(hand, mouth(left), Ep2ArmoryGunView._side(MOUTH_OUT, left).normalized())
	var arm := MeshInstance3D.new()
	arm.name = "ForearmSkin"
	arm.mesh = _forearm_mesh(length)
	arm.set_meta("his_own", true)
	arm.set_meta("arm_cut", {"at": Vector3.ZERO, "axis": Vector3.UP, "to": Vector3.UP, "bend": {}, "elbow": ELBOW_K * ARM_LEN, "r": WRIST_R, "r_max": BELLY_R, "len": length})
	hand.add_child(arm)
	place_arm(arm, left, front, along)
	return arm


## Set a grown arm in the bracer's mouth, heading `along`, its veined side toward `front` (all glove frame).
static func place_arm(arm: MeshInstance3D, left: bool, front: Vector3, along: Vector3 = Vector3.ZERO) -> void:
	var out: Vector3 = (along if along != Vector3.ZERO else Ep2ArmoryGunView._side(MOUTH_OUT, left)).normalized()
	var face: Vector3 = (front - out * front.dot(out)).normalized()
	arm.transform = Transform3D(Basis(out.cross(face), out, face), mouth(left) - out * ARM_INSIDE)


## His arm bent at the elbow, on a glove that moves: forearm toward `elbow`, upper arm on to `shoulder` (glove frame). One mesh per arm, built again
## only when the elbow has turned or stretched enough to see.
static func bend_arm(hand: Node3D, left: bool, elbow: Vector3, shoulder: Vector3, front: Vector3) -> MeshInstance3D:
	var arm: MeshInstance3D = hand.get_node_or_null("ForearmSkin") as MeshInstance3D
	if arm == null:
		_cut_at_bracer(hand, mouth(left), Ep2ArmoryGunView._side(MOUTH_OUT, left).normalized())
		arm = MeshInstance3D.new()
		arm.name = "ForearmSkin"
		arm.mesh = ArrayMesh.new()
		arm.set_meta("his_own", true)
		hand.add_child(arm)
	place_arm(arm, left, front, elbow - mouth(left))
	var fore: float = elbow.distance_to(mouth(left)) + ARM_INSIDE
	var goal: Vector3 = arm.transform.affine_inverse() * shoulder
	var last: Dictionary = arm.get_meta("arm_cut", {})
	if last.is_empty() or (last["goal"] as Vector3).distance_to(goal) > 0.03 or absf(float(last["elbow"]) - fore) > 0.01:
		# the curve takes up room, so the upper arm is aimed at the shoulder from where the curve ends
		var bend := {"at": fore, "to": (goal - Vector3.UP * fore).normalized(), "r": BEND_R}
		var e: Dictionary = {}
		var rest: float = 0.0
		for k in 8:
			e = Ep2BowView._elbow(Vector3.ZERO, Vector3.UP, bend)
			var on: Vector3 = goal - (Vector3(e["arc_end"]) if not e.is_empty() else Vector3.UP * fore)
			rest = on.length()
			bend["to"] = on.normalized()
		var length: float = fore + float(e.get("arc", 0.0)) + rest
		limb_mesh(length, bend, 40, 48, arm.mesh)
		arm.set_meta("arm_cut", {"at": Vector3.ZERO, "axis": Vector3.UP, "to": bend["to"], "bend": bend, "elbow": fore, "r": WRIST_R, "r_max": BELLY_R,
			"goal": goal, "len": length})
	return arm


static var _cuts: Dictionary = {}


## The cut glove is one shared mesh for every hand of that side.
static func _cut_at_bracer(hand: Node3D, from: Vector3, out: Vector3) -> void:
	var stub: Image = (load(STUB_MASK) as Texture2D).get_image()
	if stub.is_compressed():
		stub.decompress()
	stub.convert(Image.FORMAT_L8)
	var mask: PackedByteArray = stub.get_data()
	var w: int = stub.get_width()
	var tall: int = stub.get_height()
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		if _cuts.has(mi.mesh):
			mi.mesh = _cuts[mi.mesh]
			continue
		var to_hand := Transform3D()
		var up: Node = mi
		while up != hand:
			to_hand = (up as Node3D).transform * to_hand
			up = up.get_parent()
		var trimmed := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx := PackedInt32Array()
			if a[Mesh.ARRAY_INDEX] != null:
				idx = a[Mesh.ARRAY_INDEX]
			else:
				idx.resize(v.size())
				for i in v.size():
					idx[i] = i
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var dir: Vector3 = to_hand.basis.transposed() * out
			var edge: float = (to_hand.affine_inverse() * (from + out * STUB_FROM)).dot(dir)
			var clear: float = (to_hand.affine_inverse() * (from + out * STUB_ALL)).dot(dir)
			var kept := PackedInt32Array()
			for t in range(0, idx.size() - 2, 3):
				var i0: int = idx[t]
				var deep: float = v[i0].dot(dir)
				if deep > clear:
					continue
				if deep > edge:
					var c: Vector2 = (uv[i0] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
					if mask[int(fposmod(c.y, 1.0) * tall) * w + int(fposmod(c.x, 1.0) * w)] > 127:
						continue
				kept.append(i0)
				kept.append(idx[t + 1])
				kept.append(idx[t + 2])
			a[Mesh.ARRAY_INDEX] = kept
			trimmed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			trimmed.surface_set_material(s, mi.mesh.surface_get_material(s))
		_cuts[mi.mesh] = trimmed
		mi.mesh = trimmed


static var _limbs: Dictionary = {}


## The forearm on its own (ARM_LEN), or run on past the elbow into the upper arm when it has to leave the frame in one straight line.
static func _forearm_mesh(length: float = ARM_LEN) -> ArrayMesh:
	if not _limbs.has(length):
		var long: bool = length > ARM_LEN                                 # seen from further off, and mostly out of the frame
		_limbs[length] = limb_mesh(length, {}, 48 if long else ARM_AROUND, int(length / 0.018) if long else ARM_ALONG)
	return _limbs[length]


## His half width and sideways middle `d` along the arm. A forearm shorter than his own (`fore` to the elbow) swells less, so it never balloons.
static func _limb_at(d: float, fore: float) -> Vector2:
	var own: float = ELBOW_K * ARM_LEN
	var past: float = d - fore
	if past <= 0.0:
		var o: Vector2 = arm_outline(d / fore * ELBOW_K)
		var full: float = minf(1.0, fore / own)
		return Vector2(lerpf(WRIST_R, o.x, full), o.y * full)
	var bent: Vector2 = _limb_at(fore, fore)
	return Vector2(lerpf(bent.x, UPPER_R, smoothstep(0.0, 0.35, past)), bent.y * (1.0 - smoothstep(0.0, 0.35, past)))


## His arm as one mesh in its own frame: the wrist at the origin, the forearm up +y, the veined front +z. `bend` (Ep2BowView._elbow's keys, in this
## frame) turns it at the elbow; empty = straight. The skin keeps its own scale however long the arm is, mirrored where the picture ends.
static func limb_mesh(length: float, bend: Dictionary, around: int, rings: int, into: ArrayMesh = null) -> ArrayMesh:
	var relief: Image = _relief()
	var bytes: PackedByteArray = relief.get_data()
	var w: int = relief.get_width()
	var tall: int = relief.get_height()
	var e: Dictionary = Ep2BowView._elbow(Vector3.ZERO, Vector3.UP, bend)
	var fore: float = float(bend["at"]) if bend.has("at") else ELBOW_K * ARM_LEN
	var row: int = around + 1
	var ring := PackedVector3Array()
	var column := PackedInt32Array()
	var across := PackedFloat32Array()
	for i in row:
		var turn: float = TAU * float(i) / float(around)
		ring.append(Vector3(-cos(turn), 0.0, sin(turn) * DEPTH))
		# the back of the arm wears the front's skin mirrored, so it closes with no seam
		across.append(1.0 - turn / PI if turn <= PI else turn / PI - 1.0)
		column.append(roundi(across[i] * (w - 1)))
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for k in rings + 1:
		var d: float = length * float(k) / float(rings)
		var v: float = pingpong(d / ARM_LEN, 1.0)
		var o: Vector2 = _limb_at(d, fore)
		var centre := Vector3(0.0, d, 0.0)
		var frame := Basis.IDENTITY
		if not e.is_empty():
			var at: Array = Ep2BowView._ring_at(e, d)
			centre = at[0]
			frame = at[1]
		var line: int = roundi(v * (tall - 1)) * w
		for i in row:
			points.append(centre + frame * (Vector3(-o.y, 0.0, 0.0) + ring[i] * (o.x + (float(bytes[line + column[i]]) / 255.0 - 0.5) * 2.0 * RELIEF)))
			uvs.append(Vector2(across[i], v))
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var idx := PackedInt32Array()
	for k in rings + 1:
		var above: int = mini(k + 1, rings) * row
		var below: int = maxi(k - 1, 0) * row
		var rising: bool = fposmod(length * float(k) / float(rings) / ARM_LEN, 2.0) <= 1.0
		for i in row:
			var round_it: Vector3 = points[k * row + (i + 1 if i < around else 1)] - points[k * row + (i - 1 if i > 0 else around - 1)]
			var along: Vector3 = points[above + i] - points[below + i]
			var n: Vector3 = along.cross(round_it).normalized()
			normals.append(n)
			# u falls round the front half and rises round the back
			var tan: Vector3 = (round_it - n * round_it.dot(n)).normalized() * (-1.0 if i * 2 < around else 1.0)
			tangents.append_array([tan.x, tan.y, tan.z, 1.0 if (n.cross(tan).dot(along) < 0.0) == rising else -1.0])
			if k < rings and i < around:
				var a0: int = k * row + i
				idx.append_array([a0, a0 + row + 1, a0 + row, a0, a0 + 1, a0 + row + 1])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_TANGENT] = tangents
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_INDEX] = idx
	var mesh: ArrayMesh = into if into != null else ArrayMesh.new()
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, forearm_material())
	return mesh


static var _relief_image: Image = null


static func _relief() -> Image:
	if _relief_image == null:
		_relief_image = (load(ARM_MAPS % "height") as Texture2D).get_image()
		if _relief_image.is_compressed():
			_relief_image.decompress()
		_relief_image.convert(Image.FORMAT_L8)
	return _relief_image
