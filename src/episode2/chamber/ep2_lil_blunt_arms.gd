class_name Ep2LilBluntArms
extends RefCounted
## LIL BLUNT'S HANDS AND ARMS, the one source (founder lock 2026-12-13, design/ep2/lil_blunt/HANDS_AND_ARMS_design.md,
## skill ep2-lil-blunt-hands-arms):
##   "He has fucking gloves that don't change."  -> every first-person pose wears the SAME glove + bracer: lil_blunt_gun_hand.glb
##                                                  (Ep2Extras.GUN_HAND), the left one its mirror (Ep2ArmoryGunView.left_hand).
##   "lil Blunt has never had sleeves ever!!"     -> past the bracer he is bare forearm. No cloth, no cuff, no sleeve.
##   "So just extend that text he already has"    -> the arm past the glove's cut is grown from HIS forearm skin
##                                                  (lil_blunt_forearm_skin_*.png, baked from the gun hand's own atlas by
##                                                  tools/ep2_forge/bake_forearm_skin.gd), at the glove's own thickness, in the glove's own material.
##   "The poles on his arms are unacceptable."    -> the forearm runs a hand and a half, bends at the elbow, the upper arm heads for the shoulder.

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

static var _skin: StandardMaterial3D = null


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


## One tube of constant radius `r` (no flare, no folds): `fore` along `axis` to the elbow, round the elbow, `upper` along the upper arm.
## UVs run continuously round and along it (u: TILES_AROUND tiles per turn; v at the tile's own aspect), so the leaf pattern is one skin.
static func arm_mesh(cut: Vector3, axis: Vector3, r: float, fore: float, upper: float, bend: Dictionary) -> ArrayMesh:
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


## A STRAIGHT arm (FIX THE SHIT 4 J16, founder 2026-12-13: "straight up point with the left arm as it braces forward while the right arm
## extends backward out of frame"): his bare forearm on from the glove's cut along the glove's own forearm line, no elbow in view, `length`
## glove metres long. Aim it by turning the glove (Ep2ArmoryGunView._regrip): the arm turns with it.
static func grow_straight(hand: Node3D, left: bool, length: float, arm_name: String = "ForearmSkin") -> MeshInstance3D:
	var axis: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FOREARM, left).normalized()
	var cut: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_CUT, left) - axis * OVERLAP
	var arm := MeshInstance3D.new()
	arm.name = arm_name
	arm.mesh = arm_mesh(cut, axis, Ep2ArmoryGunView.HAND_CUT_R, length, 0.0, {})
	arm.set_meta("his_own", true)
	arm.set_meta("arm_cut", {"at": cut, "axis": axis, "elbow": length, "to": axis, "bend": {},
		"r": Ep2ArmoryGunView.HAND_CUT_R, "r_max": Ep2ArmoryGunView.HAND_CUT_R * 1.01, "len": length})
	hand.add_child(arm)
	return arm
