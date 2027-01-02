class_name Ep2LilBluntArms
extends RefCounted

const SKIN_ALBEDO := "res://src/episode2/assets/lil_blunt_forearm_skin_albedo.png"
const SKIN_NORMAL := "res://src/episode2/assets/lil_blunt_forearm_skin_normal.png"
## The grown arm starts this far back inside the glove's own forearm (the cut ring of the Tripo mesh is not round: the overlap hides the seam).
const OVERLAP := 0.05
## No tighter than the arm is thick: a tighter turn folds the inside of the elbow through itself.
const ELBOW_TURN_R := 0.12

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
	_skin.cull_mode = BaseMaterial3D.CULL_DISABLED      # double-sided like the glove, loaded or not
	_skin.albedo_texture = load(SKIN_ALBEDO) as Texture2D
	_skin.normal_enabled = true
	_skin.normal_texture = load(SKIN_NORMAL) as Texture2D
	_skin.texture_repeat = true
	_skin.uv1_scale = Vector3.ONE
	_skin.uv1_offset = Vector3.ZERO
	return _skin


const THUMB_TURN := {true: -1.36, false: -1.0}       # rad his curled thumb straightens, left and right
const THUMB_TORN := 2.2                              # a face drawn out longer than this was fused to the fingers: it goes


## How much of the thumb's turn a point of the glove takes: all of it at the thumb, none in the palm and the fingers.
static func _thumb_part(point: Vector3, left: bool) -> float:
	var side_z := -point.z if left else point.z
	return smoothstep(0.008, 0.045, side_z) * smoothstep(0.27, 0.33, point.y) * (1.0 - smoothstep(0.0, 0.075, point.x))


## A point of the glove with its thumb laid out straight toward the muzzle.
static func sharps_thumb(point: Vector3, left: bool) -> Vector3:
	var part := _thumb_part(point, left)
	var base := Vector3(0.015, 0.355, point.z)
	var turned := base + (point - base).rotated(Vector3.BACK, float(THUMB_TURN[left]) * part)
	turned.z += (0.025 if left else -0.028) * part
	return turned


## The faces of a glove that its thumb's turn has not pulled apart.
static func _untorn(faces: PackedInt32Array, was: PackedVector3Array, now: PackedVector3Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in range(0, faces.size(), 3):
		var torn := false
		for e in 3:
			var a: int = faces[t + e]
			var b: int = faces[t + (e + 1) % 3]
			torn = torn or now[a].distance_to(now[b]) > maxf(was[a].distance_to(was[b]) * THUMB_TORN, 0.004)
		if not torn:
			out.append_array([faces[t], faces[t + 1], faces[t + 2]])
	return out


## Open a glove's closed fist round something of radius `r` (glove metres) that stands along the fist's axis: every point keeps its
## direction from the axis and moves out just enough to clear it, fading to nothing at `reach`. Skin, colour and texture stay his own.
static func open_round(hand: Node3D, left: bool, r: float, reach: float = 0.34, thumb_forward: bool = false) -> void:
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
		mi.set_meta("glove", mi.get_meta("glove", mi.mesh))          # the glove this bent copy is made from
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if thumb_forward:
				var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var was := PackedVector3Array()
				var now := PackedVector3Array()
				for k in v.size():
					was.append(to_hand * v[k])
					now.append(sharps_thumb(was[k], left))
					v[k] = back * now[k]
					normals[k] = (back.basis * (to_hand.basis * normals[k]).rotated(Vector3.BACK, float(THUMB_TURN[left]) * _thumb_part(was[k], left))).normalized()
				a[Mesh.ARRAY_NORMAL] = normals
				var faces: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
				a[Mesh.ARRAY_INDEX] = _untorn(faces, was, now)
				hand.set_meta("thumb_faces_cut", int(hand.get_meta("thumb_faces_cut", 0)) + (faces.size() - a[Mesh.ARRAY_INDEX].size()) / 3)
			for k in v.size():
				var point: Vector3 = to_hand * v[k]
				var p: Vector3 = point - fist
				var along: Vector3 = axis * p.dot(axis)
				var off: Vector3 = p - along
				var d: float = off.length()
				if d < reach and d > 1e-5:
					v[k] = back * (fist + along + off / d * (r + d * (reach - r) / reach))
			a[Mesh.ARRAY_VERTEX] = v
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(i, mi.mesh.surface_get_material(i))
		mi.mesh = out


# --- the glove with no gun in it ------------------------------------------------------------------------------------------

## A clean piece of his own leather in the glove's picture (the back of the hand).
const LEATHER_UV := Rect2(0.285, 0.645, 0.045, 0.045)
## The first finger, base to tip, and its half width (right hand, glove metres).
const FINGER := [Vector3(-0.135, 0.369, -0.046), Vector3(-0.226, 0.3735, -0.041)]
const FINGER_R := 0.0245
## The glove's own picture is burnt dark this near the first finger.
const BURNT_R := 0.075


static func _leather(hand: Node3D) -> Material:
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.name != &"ForearmSkin" and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			return mi.mesh.surface_get_material(0)
	return null


## A surface of revolution or tube from rings of points, in his glove's leather, laid into the hand. `level`: the leather lies flat across the
## rings instead of running round them.
static func _leather_piece(hand: Node3D, piece: String, rings: Array, level: bool = false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = rings[0].size()
	for k in rings.size():
		for i in n + 1:
			var u: float = pingpong(float(i) / float(n) * 4.0, 1.0)
			var v: float = pingpong(float(k) / float(maxi(rings.size() - 1, 1)) * 1.0, 1.0)
			if level:
				var p: Vector3 = rings[k][i % n]
				u = pingpong((p.x + p.y * 0.8) * 12.0, 1.0)
				v = pingpong((p.z + p.y * 0.6) * 12.0, 1.0)
			st.set_uv(LEATHER_UV.position + LEATHER_UV.size * Vector2(u, v))
			st.set_smooth_group(0)
			st.add_vertex(rings[k][i % n])
	for k in rings.size() - 1:
		for i in n:
			var a: int = k * (n + 1) + i
			for idx in [a, a + n + 2, a + n + 1, a, a + 1, a + n + 2]:
				st.add_index(idx)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = piece
	mi.mesh = st.commit()
	mi.mesh.surface_set_material(0, _leather(hand))
	hand.add_child(mi)
	return mi


static var _mended: Dictionary = {}


## Take off the triangles of the glove with any corner that satisfies `gone` (hand space), and lay clean leather on the ones that lie
## wholly in `burnt`. Every hand of that side shares the result.
static func _drop(hand: Node3D, gone: Callable, burnt: Callable) -> void:
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.name == &"ForearmSkin" or mi.mesh == null:
			continue
		if _mended.has(mi.mesh):
			mi.mesh = _mended[mi.mesh]
			continue
		var to_hand: Transform3D = _in_hand(hand, mi)
		var out := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var from := MeshDataTool.new()
			var whole := ArrayMesh.new()
			whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
			from.create_from_surface(whole, 0)
			var points := PackedVector3Array()
			var off := PackedByteArray()
			var dark := PackedByteArray()
			for i in from.get_vertex_count():
				points.append(to_hand * from.get_vertex(i))
				off.append(1 if gone.call(points[i]) else 0)
				dark.append(1 if burnt.call(points[i]) else 0)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for f in from.get_face_count():
				var c: Array[int] = [from.get_face_vertex(f, 0), from.get_face_vertex(f, 1), from.get_face_vertex(f, 2)]
				if off[c[0]] + off[c[1]] + off[c[2]] > 0:
					continue
				var clean: bool = dark[c[0]] + dark[c[1]] + dark[c[2]] == 3
				for i in c:
					var p: Vector3 = points[i]
					st.set_normal(from.get_vertex_normal(i))
					st.set_tangent(from.get_vertex_tangent(i))
					st.set_uv(LEATHER_UV.position + LEATHER_UV.size * Vector2(pingpong((p.x + p.z) * 12.0, 1.0), pingpong(p.y * 12.0, 1.0)) if clean else from.get_vertex_uv(i))
					st.add_vertex(from.get_vertex(i))
			st.index()
			st.commit(out)
			out.surface_set_material(s, mi.mesh.surface_get_material(s))
		_mended[mi.mesh] = out
		mi.mesh = out


static func _in_hand(hand: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D()
	var up: Node = node
	while up != hand:
		xf = (up as Node3D).transform * xf
		up = up.get_parent()
	return xf


## The first finger is torn and burnt dark where the trigger was cut away: that part comes off and a whole leather
## finger rises out of the knuckle in its place.
static func mend_finger(hand: Node3D, left: bool, reach: float = 1.0) -> void:
	var a: Vector3 = Ep2ArmoryGunView._side(FINGER[0], left)
	var b: Vector3 = Ep2ArmoryGunView._side(FINGER[1], left)
	var along: Vector3 = (b - a).normalized()
	var root: float = a.distance_to(b) * 0.12
	if reach >= 1.0:                                     # a trigger hand comes with its finger already off
		_drop(hand, func(p: Vector3) -> bool:
			var t: float = (p - a).dot(along)
			return t > root and (p - a - along * t).length() < FINGER_R * 2.1,
		func(p: Vector3) -> bool:
			return (p - Geometry3D.get_closest_point_to_segment(p, a, b)).length() < BURNT_R)
	b = a.lerp(b, reach)
	var x: Vector3 = along.cross(Vector3.UP).normalized()
	var y: Vector3 = x.cross(along)
	var rings: Array = []
	for step in [[-0.35, 0.0, 0.7], [-0.1, 0.0, 1.08], [0.12, 0.0, 1.16], [0.4, 0.0, 1.05], [0.55, 0.0, 0.97], [0.75, 0.0, 1.0], [1.0, 0.0, 0.98], [1.0, 0.45, 0.88], [1.0, 0.8, 0.58], [1.0, 1.0, 0.02]]:
		var ring := PackedVector3Array()
		for i in 14:
			var t: float = TAU * float(i) / 14.0
			ring.append(a.lerp(b, step[0]) + along * (FINGER_R * float(step[1])) + (x * cos(t) + y * sin(t)) * FINGER_R * float(step[2]))
		rings.append(ring)
	_leather_piece(hand, "FingerLeather", rings)


## The inside of a fist opened round a glass of radius `r`: leather from the glass's side up to the crest of the hand all the way round, so no
## gap or torn edge shows beside the glass. Call after open_round. `end` 1 is the thumb's end of the fist, -1 the little finger's;
## no leather is measured nearer the wrist than `wrist` (glove frame). `inside`: it stays just under the glove's own leather instead of over its crest.
static func line_fist(hand: Node3D, left: bool, r: float, end: float = 1.0, wrist: float = INF, inside: bool = false) -> MeshInstance3D:
	const AROUND := 48
	var up: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_AROUND, left).normalized() * end
	var fist: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FIST, left)
	var x: Vector3 = Vector3.RIGHT
	var z: Vector3 = x.cross(up).normalized()
	var high := PackedFloat32Array()
	var out := PackedFloat32Array()
	high.resize(AROUND)
	out.resize(AROUND)
	high.fill(-INF)
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.name == &"ForearmSkin" or mi.name == &"FingerLeather" or mi.name == &"FistLining" or mi.mesh == null:
			continue
		var to_hand: Transform3D = _in_hand(hand, mi)
		for v in mi.mesh.get_faces():
			var p: Vector3 = to_hand * v - fist
			var h: float = p.dot(up)
			var d := Vector2(p.dot(x), p.dot(z))
			var far: float = d.length()
			if far < r + 0.012 or far > r + 0.115 or p.x > wrist:
				continue
			var k: int = posmod(roundi(d.angle() / TAU * AROUND), AROUND)
			if h > high[k]:
				high[k] = h
				out[k] = far
	var rings: Array[Array] = [[], [], [], [], [], []]
	for k in AROUND:
		var h: float = 0.0
		var o: float = 0.0
		var w: float = 0.0
		for s in range(-3, 4):
			var j: int = posmod(k + s, AROUND)
			if high[j] > -INF:
				var g: float = 4.0 - absf(s)
				h += high[j] * g
				o += out[j] * g
				w += g
		h = h / maxf(w, 1.0) - 0.004
		o = o / maxf(w, 1.0)
		var t: float = TAU * float(k) / float(AROUND)
		var dir: Vector3 = x * cos(t) + z * sin(t)
		var wall: float = r + 0.002
		for step in [[0, wall, -0.06], [1, wall, h - 0.030], [2, lerpf(wall, o, 0.12), h - 0.012], [3, lerpf(wall, o, 0.45), h - 0.003], [4, o, h], [5, o + 0.022, h - 0.035]] if not inside else [[0, wall, -0.06], [1, wall, h - 0.022], [2, lerpf(wall, o, 0.2), h - 0.014], [3, lerpf(wall, o, 0.5), h - 0.009], [4, o, h - 0.007], [5, o + 0.012, h - 0.012]]:
			rings[step[0]].append(fist + dir * float(step[1]) + up * float(step[2]))
	return _leather_piece(hand, "FistLining", rings, inside)


## The glove was cut off a pistol: inside its closed fist stand the grip's filling and a second, straight first finger. Every loose piece that
## lies wholly this near the fingers (glove frame) is one of those.
const GUN_LEFT_TO := 0.06
## The half width of a rope in his fist, glove metres.
const LINE_R := 0.022
## Where the palm ends and the cuff starts (glove frame).
const PALM_TO := 0.085
## The curled first finger, knuckle to tip (right hand, glove frame): the leather inside it, half as wide and as high as this, and the part of the
## glove whose picture is burnt.
const FIRST_FINGER := [Vector3(-0.112, 0.350, -0.052), Vector3(-0.125, 0.350, -0.050), Vector3(-0.152, 0.345, -0.034), Vector3(-0.163, 0.342, -0.005),
	Vector3(-0.158, 0.340, 0.022), Vector3(-0.150, 0.340, 0.044), Vector3(-0.148, 0.340, 0.050)]
const FIRST_FINGER_R := Vector2(0.019, 0.025)
const BURNT_BOX := AABB(Vector3(-0.2, 0.305, -0.085), Vector3(0.115, 0.1, 0.155))
static var _bare: Dictionary = {}


## His closed fist with no gun in it: the gun's left-over pieces come off, the first finger's burnt leather is clean, and both ends of the fist
## close round a line. Every hand of that side shares the meshes.
static func bare_fist(hand: Node3D, left: bool) -> void:
	var glove_mesh: MeshInstance3D = hand.find_children("*", "MeshInstance3D", true, false)[0]
	if _bare.has(left):
		glove_mesh.mesh = _bare[left][0]
		for piece: Array in _bare[left][1]:
			var mi := MeshInstance3D.new()
			mi.name = piece[0]
			mi.mesh = piece[1]
			hand.add_child(mi, true)
		return
	glove_mesh.mesh = _without_gun(glove_mesh.mesh, _in_hand(hand, glove_mesh), left)
	var pieces: Array[MeshInstance3D] = [line_fist(hand, left, LINE_R, 1.0, PALM_TO, true), line_fist(hand, left, LINE_R, -1.0, PALM_TO, true), _fill_first_finger(hand, left)]
	_bare[left] = [glove_mesh.mesh, pieces.map(func(m: MeshInstance3D) -> Array: return [m.name, m.mesh])]


## Build one side's bare fist and its cut at the bracer ahead of the moment he needs it.
static func warm_bare_fist(left: bool) -> void:
	if _bare.has(left) or not Ep2Extras.has(Ep2Extras.GUN_HAND):
		return
	var hand: Node3D = glove(left)
	bare_fist(hand, left)
	_cut_at_bracer(hand, mouth(left), Ep2ArmoryGunView._side(MOUTH_OUT, left).normalized())
	hand.free()


## A fist closed round a fore-end: the pistol's left-over pieces come off and the burnt leather is clean.
static func support_fist(hand: Node3D, left: bool) -> void:
	var glove_mesh: MeshInstance3D = hand.find_children("*", "MeshInstance3D", true, false)[0]
	if not _support.has(left):
		_support[left] = _without_gun(glove_mesh.mesh, _in_hand(hand, glove_mesh), left)
	glove_mesh.set_meta("glove", glove_mesh.get_meta("glove", glove_mesh.mesh))
	glove_mesh.mesh = _support[left]


## How far along the straight first finger a hand on a trigger reaches: the tip bends just past the blade.
const TRIGGER_REACH := 0.42


## The hand on a trigger: the pistol's left-over pieces come off, and the first finger is whole and straight.
static func trigger_fist(hand: Node3D, left: bool) -> void:
	var glove_mesh: MeshInstance3D = hand.find_children("*", "MeshInstance3D", true, false)[0]
	if not _support.has(left):
		_support[left] = _without_gun(glove_mesh.mesh, _in_hand(hand, glove_mesh), left, true)
	glove_mesh.set_meta("glove", glove_mesh.get_meta("glove", glove_mesh.mesh))
	glove_mesh.mesh = _support[left]
	mend_finger(hand, left, TRIGGER_REACH)


static var _support: Dictionary = {}


static func _fill_first_finger(hand: Node3D, left: bool, size: float = 1.0) -> MeshInstance3D:
	var rings: Array = []
	var last: int = FIRST_FINGER.size() - 1
	for i in FIRST_FINGER.size():
		var ahead: Vector3 = (FIRST_FINGER[mini(i + 1, last)] - FIRST_FINGER[maxi(i - 1, 0)]).normalized()
		var side: Vector3 = ahead.cross(Vector3.UP).normalized()
		var full: float = 0.002 if i in [0, last] else 1.0
		var ring := PackedVector3Array()
		for k in 12:
			var turn: float = TAU * float(k) / 12.0
			ring.append(Ep2ArmoryGunView._side(FIRST_FINGER[i] + (side * cos(turn) * FIRST_FINGER_R.x + Vector3.UP * sin(turn) * FIRST_FINGER_R.y) * full * size, left))
		rings.append(ring)
	return _leather_piece(hand, "FingerLeather", rings)


static func _without_gun(mesh: Mesh, to_hand: Transform3D, left: bool, no_finger: bool = false) -> ArrayMesh:
	var a: Array = mesh.surface_get_arrays(0)
	var own: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var v: PackedVector3Array = to_hand * own
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var up: PackedInt32Array = _loose_pieces(v, idx)
	var stays := {}
	for i in v.size():
		if v[i].x > GUN_LEFT_TO: stays[_root(up, i)] = true
	# the burnt leather gets corners of its own, laid on the clean piece of the picture by the way each face looks
	var box: AABB = BURNT_BOX if not left else AABB(Vector3(BURNT_BOX.position.x, BURNT_BOX.position.y, -BURNT_BOX.end.z), BURNT_BOX.size)
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var kept := PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		var i0: int = idx[t]
		if not stays.has(_root(up, i0)):
			continue
		var c: Array[int] = [i0, idx[t + 1], idx[t + 2]]
		if not (box.has_point(v[c[0]]) and box.has_point(v[c[1]]) and box.has_point(v[c[2]])):
			kept.append_array(c)
			continue
		if no_finger:
			continue
		var n: Vector3 = (v[c[1]] - v[c[0]]).cross(v[c[2]] - v[c[0]]).abs()
		for i in c:
			var p: Vector3 = v[i]
			var flat := Vector2(p.y, p.z) if n.x >= n.y and n.x >= n.z else (Vector2(p.x, p.z) if n.y >= n.z else Vector2(p.x, p.y))
			kept.append(own.size())
			own.append(own[i])
			normals.append(normals[i])
			tangents.append_array(tangents.slice(i * 4, i * 4 + 4))
			uvs.append(LEATHER_UV.position + LEATHER_UV.size * Vector2(pingpong(flat.x * 12.0, 1.0), pingpong(flat.y * 12.0, 1.0)))
	var lean: Array = []
	lean.resize(Mesh.ARRAY_MAX)
	lean[Mesh.ARRAY_VERTEX] = own
	lean[Mesh.ARRAY_NORMAL] = normals
	lean[Mesh.ARRAY_TANGENT] = tangents
	lean[Mesh.ARRAY_TEX_UV] = uvs
	lean[Mesh.ARRAY_INDEX] = kept
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lean)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out


# --- the muscled forearm --------------------------------------------------------------------------------------------------

## The arm is built while the streamed pack is still downloading, so its maps live in the main pack.
const ARM_MAPS := "res://src/episode2/assets/lil_blunt_forearm_%s.png"
## The bracer's mouth on the glove (right hand, glove metres): its centre and the way it opens. The glove's own arm is cut off here.
const MOUTH := Vector3(0.262, 0.175, 0.0)
const MOUTH_OUT := Vector3(0.946, -0.324, 0.0)
## White where the glove's texture is its own short arm (tools/ep2_forge/bake_glove_arm_mask.py); no arm skin lies deeper in than STUB_FROM.
const STUB_MASK := "res://src/episode2/assets/lil_blunt_glove_arm_mask.png"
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
	Ep2GoldCoat.on_arm(arm)
	return arm


## The surface that is a weapon scan's own stub of forearm (tools/ep2_forge/part_scan_arm.py): never shown in first person.
const SCAN_ARM_SURFACE := "LilBluntScanArm"
## The surface that is a weapon scan's own bracer where it is not his (same tool): he wears his glove's bracer there.
const SCAN_BRACER_SURFACE := "LilBluntScanBracer"
## The arms of scanned hands, model metres. `cuff`, `mouth`: middle of the glove's cuff and of the bracer's mouth, each with the wrist's radius there.
## `along`: where the arm heads. `size`: his arm against its glove metres. `bracer`, `bracer_size`, `left`: mouth, size and side of his own glove's
## bracer, for a wrist whose scan lacks his.
const SCAN_ARMS := {
	Ep2ArmoryState.WIN: [{"cuff": Vector3(0.109, 0.137, -0.021), "cuff_r": 0.058, "mouth": Vector3(0.225, 0.034, -0.063), "mouth_r": 0.078,
		"along": Vector3(0.693, -0.686, -0.223), "size": 0.72}],
	Ep2ArmoryState.SHOT: [{"cuff": Vector3(-0.006, -0.120, 0.113), "cuff_r": 0.052, "mouth": Vector3(0.038, -0.246, 0.088), "mouth_r": 0.068,
		"along": Vector3(0.60, -0.77, -0.20), "size": 0.66}],
	Ep2ArmoryState.MP18: [{"cuff": Vector3(0.007, -0.089, 0.023), "cuff_r": 0.042, "mouth": Vector3(0.041, -0.185, -0.018), "mouth_r": 0.057,
		"along": Vector3(0.56, -0.74, -0.37), "size": 0.57}],
	Ep2ArmoryState.TOMMY: [{"cuff": Vector3(0.011, -0.110, 0.082), "cuff_r": 0.041, "mouth": Vector3(0.091, -0.193, 0.064), "mouth_r": 0.058,
		"along": Vector3(0.714, -0.681, -0.162), "size": 0.58, "bracer": Vector3(0.091, -0.193, 0.064), "bracer_size": 0.58, "left": true},
		{"cuff": Vector3(-0.078, -0.094, -0.217), "cuff_r": 0.033, "mouth": Vector3(-0.080, -0.107, -0.282), "mouth_r": 0.040,
		"along": Vector3(-0.016, -0.218, -0.976), "size": 0.46, "bracer": Vector3(-0.081, -0.115, -0.317), "bracer_size": 0.48, "left": false}],
	Ep2ArmoryState.PICK: [{"cuff": Vector3(0.261, 0.177, -0.036), "cuff_r": 0.050, "mouth": Vector3(0.343, 0.141, -0.046), "mouth_r": 0.058,
		"along": Vector3(0.85, -0.51, -0.14), "size": 0.57}],
}
const SCAN_ARM_LEN := 2.0
## Past the bracer the wrist eases into his own shape over this much of the arm (glove metres).
const WRIST_EASE := 0.16
const GLOVE_VALUES := ["albedo_color", "albedo_texture", "metallic", "metallic_specular", "metallic_texture", "roughness", "roughness_texture", "normal_scale", "normal_texture"]
static var _bare_scans: Dictionary = {}
## On the arm and bracer grown for the supporting hand of a scanned gun (Ep2OneHand hides them with it).
const SUPPORT_ARM := "support_arm"


## Take the scan's own forearm off a weapon model and grow his out of its bracer, under `holder`. `at` is the model's place in the holder and `eye`
## his eye in the model's frame: the veined side turns to it.
static func grow_on_scan(model: Node3D, id: String, holder: Node3D, at: Transform3D, eye: Vector3) -> void:
	drop_scan_arm(model)
	_one_shader(model)
	for spec: Dictionary in SCAN_ARMS[id]:
		var size: float = spec["size"]
		var out: Vector3 = (spec["along"] as Vector3).normalized()
		var mouth_at: Vector3 = spec["mouth"]
		var to_eye: Vector3 = eye - mouth_at
		var face: Vector3 = (to_eye - out * to_eye.dot(out)).normalized()
		var inside: float = (mouth_at - (spec["cuff"] as Vector3)).dot(out) / size
		var place := Transform3D(Basis(out.cross(face), out, face).scaled(Vector3.ONE * size), mouth_at - out * inside * size)
		var arm := MeshInstance3D.new()
		arm.name = "ForearmSkin"
		arm.mesh = _scan_arm_mesh(spec, inside, place.affine_inverse() * (spec["cuff"] as Vector3))
		arm.set_meta("his_own", true)
		arm.set_meta("arm_cut", {"at": Vector3.ZERO, "axis": Vector3.UP, "to": Vector3.UP, "bend": {}, "elbow": ELBOW_K * ARM_LEN, "r": WRIST_R, "r_max": BELLY_R,
			"len": SCAN_ARM_LEN, "inside": inside, "low_cuff": id == Ep2ArmoryState.PICK})
		arm.transform = at * place
		if mouth_at.x > 0.0: arm.set_meta(SUPPORT_ARM, true)
		holder.add_child(arm, true)
		Ep2GoldCoat.on_arm(arm)
		if spec.has("bracer"):
			_wear_bracer(spec, face, holder, at)


## His glove's own bracer on a scanned wrist, its mouth at spec "bracer", the leaf medallion turned to `face` (the model's frame).
static func _wear_bracer(spec: Dictionary, face: Vector3, holder: Node3D, at: Transform3D) -> void:
	var left: bool = spec["left"]
	var hand: Node3D = glove(left)
	if hand == null:
		return
	var band := MeshInstance3D.new()
	band.name = "Bracer"
	band.mesh = _bracer_mesh(hand, left)
	band.set_meta("his_own", true)
	hand.free()
	var out: Vector3 = (spec["along"] as Vector3).normalized()
	var opens: Vector3 = Ep2ArmoryGunView._side(MOUTH_OUT, left).normalized()
	var leaf: Vector3 = Ep2ArmoryGunView._side(MEDALLION, left)
	leaf = (leaf - opens * leaf.dot(opens)).normalized()
	var turn: Basis = Basis(out.cross(face), out, face) * Basis(opens.cross(leaf), opens, leaf).inverse()
	var size: float = spec["bracer_size"]
	band.transform = at * Transform3D(turn.scaled(Vector3.ONE * size), (spec["bracer"] as Vector3) - turn * mouth(left) * size)
	if left: band.set_meta(SUPPORT_ARM, true)
	holder.add_child(band, true)


## Where the leaf medallion sits on the bracer, from the arm's middle (right hand, glove frame).
const MEDALLION := Vector3(0.017, 0.050, 0.095)
## The bracer is the glove model's loose pieces that lie wholly this far up from its mouth and stand off the arm's middle.
const BRACER_FROM := -0.18
const BRACER_TO := 0.01
const BRACER_OFF := 0.08
static var _bracers: Dictionary = {}


static func _bracer_mesh(hand: Node3D, left: bool) -> ArrayMesh:
	if _bracers.has(left):
		return _bracers[left]
	var out := ArrayMesh.new()
	var opens: Vector3 = Ep2ArmoryGunView._side(MOUTH_OUT, left).normalized()
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var to_hand: Transform3D = _in_hand(hand, mi)
		var a: Array = mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = to_hand * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var up: PackedInt32Array = _loose_pieces(v, idx)
		var span := {}                      # piece -> [least along, most along, sum of distances off the arm's middle, corners]
		for i in v.size():
			var p: Vector3 = v[i] - mouth(left)
			var along: float = p.dot(opens)
			var r: int = _root(up, i)
			var s: Array = span.get_or_add(r, [INF, -INF, 0.0, 0])
			s[0] = minf(s[0], along)
			s[1] = maxf(s[1], along)
			s[2] += (p - opens * along).length()
			s[3] += 1
		var kept := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var s: Array = span[_root(up, idx[t])]
			if s[0] > BRACER_FROM and s[1] < BRACER_TO and s[2] / s[3] > BRACER_OFF:
				kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if kept.is_empty():
			continue
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, mi.mesh.surface_get_material(0))
	_bracers[left] = out
	return out


## Corner -> a corner that stands for its loose piece (follow it with _root): the corners that share a place are one.
static func _loose_pieces(v: PackedVector3Array, idx: PackedInt32Array) -> PackedInt32Array:
	var first := {}
	var up := PackedInt32Array()
	up.resize(v.size())
	for i in v.size():
		up[i] = first.get_or_add(Vector3i((v[i] * 1e5).round()), i)
	for t in range(0, idx.size() - 2, 3):
		var root: int = _root(up, idx[t])
		up[_root(up, idx[t + 1])] = root
		up[_root(up, idx[t + 2])] = root
	return up


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i


## His arm with its wrist drawn in to run from the middle of a scanned glove's cuff (`cuff`, arm frame) through the bracer's mouth, `inside` up the arm.
static func _scan_arm_mesh(spec: Dictionary, inside: float, cuff: Vector3) -> ArrayMesh:
	var key: Array = [spec, inside, cuff]
	if _limbs.has(key):
		return _limbs[key]
	var a: Array = _forearm_mesh(SCAN_ARM_LEN).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var size: float = spec["size"]
	var fore: float = ELBOW_K * ARM_LEN
	for i in v.size():
		var d: float = v[i].y
		if d > inside + WRIST_EASE:
			continue
		var own: Vector2 = _limb_at(d, fore)
		var round_it := Vector3(v[i].x + own.y, 0.0, v[i].z)
		var in_glove: float = clampf(1.0 - d / inside, 0.0, 1.0)
		var free: float = smoothstep(inside, inside + WRIST_EASE, d)
		var r: float = lerpf(lerpf(spec["mouth_r"], spec["cuff_r"], in_glove) / size, own.x, free)
		var middle := Vector3(cuff.x * in_glove - own.y * free, d, cuff.z * in_glove)
		v[i] = middle + round_it * (r / own.x)
	a[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, forearm_material())
	_limbs[key] = mesh
	return mesh


## The Compatibility renderer gives its lights only to the first of two surfaces of one mesh drawn in a row when their shaders differ, which can
## leave the steel black. So the glove wears a copy of the gun's material (one shader) that carries all of the glove's own values.
static func _one_shader(model: Node3D) -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var gun := mi.get_active_material(0) as StandardMaterial3D
		for s in mi.mesh.get_surface_count():
			var own := mi.get_active_material(s) as StandardMaterial3D
			if not is_glove(own):
				continue
			var m := gun.duplicate() as StandardMaterial3D
			m.resource_name = own.resource_name
			for value in GLOVE_VALUES:
				m.set(value, own.get(value))
			m.emission = Color.BLACK
			m.emission_texture = null
			mi.set_surface_override_material(s, m)


## The weapon's mesh without the scan's forearm and foreign bracer: one shared mesh however often it is drawn.
static func drop_scan_arm(model: Node3D) -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		if not _bare_scans.has(mi.mesh):
			var bare := ArrayMesh.new()
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				if m != null and m.resource_name in [SCAN_ARM_SURFACE, SCAN_BRACER_SURFACE]:
					continue
				bare.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
				bare.surface_set_material(bare.get_surface_count() - 1, m)
			_bare_scans[mi.mesh] = bare
			_bare_scans[bare] = bare
		mi.mesh = _bare_scans[mi.mesh]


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
		limb_mesh(length, bend, 40, 48, arm.mesh, BENT_WRIST)
		arm.set_meta("arm_cut", {"at": Vector3.ZERO, "axis": Vector3.UP, "to": bend["to"], "bend": bend, "elbow": fore, "r": WRIST_R, "r_max": BELLY_R,
			"goal": goal, "len": length})
		Ep2GoldCoat.on_arm(arm)
	return arm


## A bent arm turns in the bracer, so the wrist inside it is this much of its own width and never comes through the leather.
const BENT_WRIST := 0.78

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
		trimmed.set_meta("glove", mi.mesh)                          # the whole glove this one is cut from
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
## frame) turns it at the elbow; empty = straight. The skin keeps its own scale however long the arm is, mirrored where the picture ends. `wrist` narrows what lies
## inside the bracer.
static func limb_mesh(length: float, bend: Dictionary, around: int, rings: int, into: ArrayMesh = null, wrist: float = 1.0) -> ArrayMesh:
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
		o.x *= lerpf(wrist, 1.0, smoothstep(ARM_INSIDE * 0.45, ARM_INSIDE, d))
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
