class_name Ep2ArmoryGunView
extends RefCounted
## First-person views of Rich & Utah's new stock (founder 2026-11-01): the coach gun, the Bergmann MP18 and the golden Thompson.
## Each is the Blender-built GLB (tools/ep2_blender/build_armory_new_guns.py, real size, muzzle +Z, up +Y, trigger at the origin)
## with Lil Blunt's leafy hands and leather bracers on the grip and the fore-end (Ep2ViewHands' procedural arms), so the equipped
## gun is always in his hands. The view carries the metas Ep2Viewmodel reads: carry offset, the ADS eye point, the forearm pivot,
## the muzzle (flash) and its own report sounds.

const DIR := "res://src/episode2/assets/weapons/armory/"
## The founder's Meshy guns (2026-11-01 evening): gun + Lil Blunt's gloved hands in ONE model, made from his "hands carrying the gun"
## images and shrunk for the game by tools/ep2_forge/meshy_gun_to_game.py (muzzle +Z, up +Y, the barrel line at y = 0, real length).
## They ride the streamed extras pack; until it has mounted (or if it never does) the Blender stand-ins below are used.
const MESHY := "res://src/episode2/extras/armory/meshy/"
const MESHY_MODELS := {
	Ep2ArmoryState.SHOT: MESHY + "lever_shotgun.glb",
	Ep2ArmoryState.MP18: MESHY + "mp18_drum.glb",
	Ep2ArmoryState.TOMMY: MESHY + "thompson_gold.glb",
	# gun only, since 2026-11-05: real size (the stranger's pistol is this same file), held by the arms below
	Ep2ArmoryState.BORCH: Ep2Extras.BORCHARDT_GUN,
	Ep2ArmoryState.BUFF: Ep2Extras.SHARPS_SCOPED,
}
## The GM bow for the showcase only (the bow in his hands stays the animated founder bow: draw, loose, nock).
const MESHY_BOW := MESHY + "gm_bow.glb"
const MODELS := {
	Ep2ArmoryState.SHOT: DIR + "coach_shotgun.glb",
	Ep2ArmoryState.MP18: DIR + "bergmann_mp18.glb",
	Ep2ArmoryState.TOMMY: DIR + "thompson_gold.glb",
	Ep2ArmoryState.BORCH: "",
	Ep2ArmoryState.BUFF: "",
}
const ICONS := {
	Ep2ArmoryState.SHOT: DIR + "coach_shotgun_icon.png",
	Ep2ArmoryState.MP18: DIR + "bergmann_mp18_icon.png",
	Ep2ArmoryState.TOMMY: DIR + "thompson_gold_icon.png",
	Ep2ArmoryState.BORCH: DIR + "borchardt_icon.png",
	Ep2ArmoryState.BUFF: DIR + "sharps_buffalo_icon.png",
}
## Meshy views: measured on the shrunk models (tools/ep2_forge, slice profile of the gun's top line). `eye` is the aimed eye: on the
## line over the rear sight and the front sight (the Sharps: through the gap of its raised ladder sight); `ads_rot` pitches the gun so
## that line is level with the view. `hip` places the carry; `muzzle` the flash.
const MESHY_ANCHORS := {
	Ep2ArmoryState.SHOT: {"muzzle": Vector3(0, 0.02, 0.52), "eye": Vector3(0, 0.115, -0.6), "hip": Vector3(0.03, -0.03, 0.04), "pivot": Vector3(0, -0.05, -0.15)},
	# the snail drum stands just left of the bore line (x -0.12..0.018): the eye looks past its right edge
	Ep2ArmoryState.MP18: {"muzzle": Vector3(0, 0.0, 0.42), "eye": Vector3(0.05, 0.105, -0.5), "hip": Vector3(0.03, -0.03, 0.06), "pivot": Vector3(0, -0.05, -0.15),
		"ads_rot": Vector3(-0.06, PI, 0.0)},
	Ep2ArmoryState.TOMMY: {"muzzle": Vector3(0, 0.0, 0.44), "eye": Vector3(0, 0.046, -0.44), "hip": Vector3(0.03, -0.03, 0.09), "pivot": Vector3(0, -0.05, -0.12)},
}
## HELD IN THE REMINGTON'S OWN HAND (founder 2026-11-05: the Borchardt "far too small"). The cause was the hand, not the gun: the old model baked a hand at the gun's scale, 0.35 m in all,
## against the Remington's 1.0 m of gun and arm. The Remington's own gun is 0.54 m in that model (1.5x a real 0.355 m C93). So these views use the very same glove, bracer and vine arm
## (lil_blunt_gun_hand.glb), and the real-size pistol gets the Remington's first-person size here only: `gun_scale` is on the view's Gun node, the GLB stays 0.355 m for the stranger's draw.
## `gun_at` puts the gun in the view. `hands` lists the arms: `at` is the arm model's origin, `size` its scale, `mirror` makes the support hand. The Borchardt's hand stays exactly where
## the Remington's is, trigger on trigger, its toggle overhanging the wrist as a real C93's does.
const HELD := {
	Ep2ArmoryState.BORCH: {"gun_scale": 1.527, "gun_at": Vector3(0.0, 0.045, -0.083), "muzzle": Vector3(0, 0.045, 0.264), "eye": Vector3(0, 0.095, -0.60),
		"hands": [{"at": Ep2RemingtonView.FOUNDER_OFFSET, "size": 1.0, "mirror": false}],
		"hip_rotation": Vector3(0.03, PI + 0.28, -0.04), "hip_offset": Vector3(0.015, 0.055, -0.08), "arm_pivot": Vector3(-0.14, -0.23, -0.33)},
	# trigger hand on the wrist with its finger at the set triggers, support hand under the fore-end. The eye is on the tube's axis, just behind the eyepiece (build_scoped_sharps.py
	# prints it), and the bore is parallel, so the aimed view looks level down the tube; `scoped` takes the rifle away at full aim, when Ep2FpsHud draws the lens.
	# 2026-11-14 (founder: "his left arm doesn't look like his original hand"): the support hand was the pistol fist mirrored and left as it lies on the
	# Remington, so it floated under the barrel pointing forward with its forearm running back along the gun into the trigger hand, and both arms
	# ended in a cut 0.25 m behind the wrist. It is now turned to HOLD the fore-end (`grip`: where the fist closes; `forearm`: the way the arm leaves,
	# down and to his left like the Winchester's; `around`: the axis the fingers wrap), and both arms run out of the frame in a sleeve.
	# 2026-11-23 (founder: "Sharps Improved" is the master; "the scope would take a person's eye out"; "his left hand and arm are not in sync with his
	# right"): the rifle is his Sharps Improved (tools/ep2_forge/bake_sharps_master.py), its brass tube cut to 0.24 m with the eyepiece at z -0.14, the aimed
	# eye 10 cm behind it on the tube's axis. The support hand is the SAME glove built as a real left hand (left_hand(): mirrored vertices, normals and
	# tangents, reversed winding, the same material resources), never the right hand under a negative scale.
	# 2026-11-30 (founder image15, "The hands are aweful!!!"): the Remington pistol glove at 0.6 plus a flat sleeve read as a green blob. The hands are now
	# his own, as on the MP18 and the Thompson: the gloves, studded cuff and leaf sleeve of his Meshy Sharps, cut off its gun and laid on this one in the
	# same frame (`hands_glb`, tools/ep2_forge/graft_sharps_hands.py). The pistol-glove `hands` stay only as the fallback if that file is missing.
	Ep2ArmoryState.BUFF: {"gun_scale": 1.0, "gun_at": Vector3.ZERO, "muzzle": Vector3(0, 0.0, 0.75), "eye": Vector3(0, 0.0794, -0.24), "scoped": true,
		"hands_glb": Ep2Extras.SHARPS_HANDS,
		"hands": [{"at": Vector3(0.0, -0.277, -0.128), "size": 0.6, "mirror": false, "sleeve": true},
			{"at": Vector3(0.0, -0.29, 0.229), "size": 0.6, "mirror": true, "sleeve": true,
				"grip": Vector3(0.0, -0.062, 0.23), "forearm": Vector3(0.38, -0.55, -0.74), "around": Vector3(0.0, 0.0, 1.0)}],
		"hip_rotation": Vector3(0.03, PI + 0.26, -0.04), "hip_offset": Vector3(0.02, -0.03, -0.02), "arm_pivot": Vector3(0.0, -0.075, -0.11)},
}
## Measured in the model frame (the build script prints its Blender anchors; game = (x, z, -y)): muzzle, the eye when aimed (on the
## line through the rear and front sights), the trigger-hand grip and the support hand.
const ANCHORS := {
	Ep2ArmoryState.SHOT: {"muzzle": Vector3(0, 0.036, 0.585), "eye": Vector3(0, 0.066, -0.06), "grip": Vector3(0, 0.0, -0.07), "fore": Vector3(0, 0.0, 0.2)},
	Ep2ArmoryState.MP18: {"muzzle": Vector3(0, 0.0, 0.352), "eye": Vector3(0, 0.035, -0.21), "grip": Vector3(0, -0.055, -0.18), "fore": Vector3(0, -0.045, 0.04)},
	Ep2ArmoryState.TOMMY: {"muzzle": Vector3(0, 0.022, 0.48), "eye": Vector3(0, 0.075, -0.2), "grip": Vector3(0, -0.07, -0.085), "fore": Vector3(0, -0.06, 0.22)},
	# measured on the baked Sharps Improved (bake_sharps_master.py ANCHOR lines): wrist centre, fore-end under the support fist, eye 10 cm behind the eyepiece
	Ep2ArmoryState.BUFF: {"muzzle": Vector3(0, 0.0, 0.75), "eye": Vector3(0, 0.0794, -0.24), "grip": Vector3(0, -0.0645, -0.11), "fore": Vector3(0, -0.052, 0.22)},
	Ep2ArmoryState.BORCH: {"muzzle": Vector3(0, 0.0, 0.347), "eye": Vector3(0, 0.055, -0.60), "grip": Vector3(0, -0.15, -0.02), "fore": Vector3(0, -0.16, 0.0)},
}
const SOUNDS := {
	Ep2ArmoryState.SHOT: ["ep2_shotgun_blast_1", "ep2_shotgun_blast_2"],
	Ep2ArmoryState.BORCH: ["ep2_revolver_blast_1", "ep2_revolver_blast_2", "ep2_revolver_blast_3"],
	Ep2ArmoryState.BUFF: ["ep2_winchester_shot_1", "ep2_winchester_shot_2", "ep2_winchester_shot_3"],
	Ep2ArmoryState.MP18: ["ep2_mp18_shot_1", "ep2_mp18_shot_2", "ep2_mp18_shot_3"],
	Ep2ArmoryState.TOMMY: ["ep2_tommy_shot_1", "ep2_tommy_shot_2", "ep2_tommy_shot_3"],
}
## The carry: the trigger 0.36 m ahead of the eye, low right (Ep2Viewmodel adds this to its hip position).
const HIP_OFFSET := Vector3(0.03, -0.03, 0.12)
## The founder's Winchester shows Lil Blunt in an olive leather glove with a green sleeve; the new guns' hands wear the same.
const GLOVE := Color(0.36, 0.34, 0.20)
const GLOVE_DARK := Color(0.27, 0.25, 0.14)
## Forearms leave the frame DOWNWARD (rifle-local, muzzle +Z): never across the middle of the view.
const RIGHT_FOREARM := Vector3(-0.42, -0.78, -0.48)
const LEFT_FOREARM := Vector3(0.28, -0.84, -0.46)


static func has_view(id: String) -> bool:
	return MODELS.has(id)


## True when the founder's Meshy model for `id` is mounted (streamed extras) and will be used.
static func meshy(id: String) -> bool:
	return MESHY_MODELS.has(id) and Ep2Extras.has(str(MESHY_MODELS[id]))


## The showcase piece: the founder's Meshy gun when mounted, else the Blender stand-in.
static func model(id: String) -> Node3D:
	var path: String = str(MESHY_MODELS[id]) if meshy(id) else str(MODELS.get(id, ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var node := (load(path) as PackedScene).instantiate() as Node3D
	if meshy(id) and id == Ep2ArmoryState.TOMMY:
		_gild(node)
	return node


## The Thompson's Meshy texture is colour only (no metal map): give its gold parts their metal so it does not read as cream plastic.
static func _gild(root: Node) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var g := m.duplicate() as BaseMaterial3D
			g.metallic = 0.55
			g.roughness = 0.38
			g.metallic_specular = 0.7
			g.albedo_color = Color(0.86, 0.7, 0.38)
			mi.set_surface_override_material(i, g)


static func icon(id: String) -> Texture2D:
	var path: String = str(ICONS.get(id, ""))
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


## The first-person view: gun + hands + metas. Never null (a missing model leaves the hands on an empty frame).
static func make(id: String) -> Node3D:
	if HELD.has(id) and meshy(id) and Ep2Extras.has(Ep2Extras.GUN_HAND):
		return _make_held(id)
	if meshy(id) and MESHY_ANCHORS.has(id):
		return _make_meshy(id)
	var root := Node3D.new()
	root.name = "View_" + id
	var gun: Node3D = model(id)
	if gun != null:
		gun.name = "Gun"
		root.add_child(gun)
	var a: Dictionary = ANCHORS[id]
	var hands := Node3D.new()
	hands.name = "Hands"
	root.add_child(hands)
	var skin := Ep2ViewHands._mat(GLOVE, 0.85, 0.04)
	var skin_dark := Ep2ViewHands._mat(GLOVE_DARK, 0.85, 0.03)
	var leather := Ep2ViewHands._mat(Ep2ViewHands.SLEEVE_GREEN, 0.88, 0.02)
	var brass := Ep2ViewHands._mat(Ep2ViewHands.BRASS, 0.35, 0.0)
	brass.metallic = 0.7
	# trigger hand around the wrist / pistol grip, forearm back to the right shoulder; support hand under the fore-end or the grip
	Ep2ViewHands._arm(hands, "Right", a["grip"], RIGHT_FOREARM, skin, skin_dark, leather, brass, false)
	Ep2ViewHands._arm(hands, "Left", a["fore"], LEFT_FOREARM, skin, skin_dark, leather, brass, true)
	root.set_meta("hip_offset", HIP_OFFSET)
	root.set_meta("ads_cam", a["eye"])
	root.set_meta("arm_pivot", a["grip"])
	root.set_meta("muzzle", a["muzzle"])
	root.set_meta("shot_sounds", SOUNDS.get(id, []))
	return root


## The gun in the Golden Remington's own hand and arm.
static func _make_held(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "View_" + id
	var a: Dictionary = HELD[id]
	var gun: Node3D = model(id)
	gun.name = "Gun"
	gun.scale = Vector3.ONE * float(a["gun_scale"])
	gun.position = a["gun_at"]
	root.add_child(gun)
	var hands := Node3D.new()
	hands.name = "Hands"
	root.add_child(hands)
	if a.has("hands_glb") and Ep2Extras.has(str(a["hands_glb"])):
		var own := (load(str(a["hands_glb"])) as PackedScene).instantiate() as Node3D
		own.name = "OwnHands"
		own.scale = Vector3.ONE * float(a["gun_scale"])
		own.position = a["gun_at"]
		hands.add_child(own, true)
	var packed: PackedScene = load(Ep2Extras.GUN_HAND) as PackedScene
	for spec in ([] if hands.get_child_count() > 0 else a["hands"]):
		var left: bool = spec["mirror"]
		# turned a quarter, the model's z is the view's x: the left hand is the glove mirrored in z, built as real geometry (no negative scale)
		var hand: Node3D = left_hand(packed) if left else packed.instantiate() as Node3D
		hand.name = "GunHandLeft" if left else "GunHand"
		hand.rotation.y = Ep2RemingtonView.FOUNDER_TURN
		hand.position = spec["at"]
		var size: float = float(spec["size"])
		hand.scale = Vector3.ONE * size
		if spec.has("grip"):
			_regrip(hand, spec["grip"], spec["forearm"], spec["around"], left)
		if spec.get("sleeve", false):
			_add_sleeve(hand, left)
		hands.add_child(hand, true)
	root.set_meta("meshy", true)
	root.set_meta("hip_offset", a["hip_offset"])
	root.set_meta("arm_pivot", a["arm_pivot"])
	root.set_meta("ads_cam", a["eye"])
	root.set_meta("muzzle", a["muzzle"])
	root.set_meta("shot_sounds", SOUNDS.get(id, []))
	if a.has("hip_rotation"):
		root.set_meta("hip_rotation", a["hip_rotation"])
	if a.get("scoped", false):
		root.set_meta("scoped", true)
	return root


## THE GUN HAND'S OWN SHAPE, in its model frame (measured from lil_blunt_gun_hand.glb, slices along its length): the fist closes around
## HAND_FIST, the fingers wrap the pistol grip's axis HAND_AROUND, the forearm leaves along HAND_FOREARM and is cut at HAND_CUT (radius HAND_CUT_R).
const HAND_FIST := Vector3(0.0, 0.255, 0.01)
const HAND_AROUND := Vector3(0.0, 1.0, 0.0)
const HAND_FOREARM := Vector3(0.988, -0.15, 0.03)
const HAND_CUT := Vector3(0.40, 0.165, 0.03)
const HAND_CUT_R := 0.112
const HAND_SLEEVE_LEN := 1.5


## Turn a placed gun hand about its fist so the fist closes at `grip`, the fingers wrap `around` and the forearm leaves along `forearm` (all in the
## view's frame). The hand keeps its size and its mirror.
static func _regrip(hand: Node3D, grip: Vector3, forearm: Vector3, around: Vector3, left: bool = false) -> void:
	var placed: Basis = hand.transform.basis
	var f0: Vector3 = (placed * _side(HAND_FOREARM, left)).normalized()
	var a0: Vector3 = placed * _side(HAND_AROUND, left)
	a0 = (a0 - f0 * a0.dot(f0)).normalized()
	var f1: Vector3 = forearm.normalized()
	var a1: Vector3 = (around - f1 * around.dot(f1)).normalized()
	var turn: Basis = Basis(f1, a1, f1.cross(a1)) * Basis(f0, a0, f0.cross(a0)).inverse()
	hand.transform.basis = turn * placed
	hand.position = grip - hand.transform.basis * _side(HAND_FIST, left)


## The arm model ends in a cut a hand's length behind the bracer; a sleeve in his own leafy green (the bow arms' sleeve) carries it out of the frame.
## `shoulder` (optional, in the hand's PARENT frame, the hand already placed): the sleeve bends at an elbow ELBOW_AT along it and the upper arm
## heads for that shoulder (FIX THE SHIT 3 H11: "the poles on his arms are unacceptable" - a straight 2 m sleeve from a hand is a pole).
static func _add_sleeve(hand: Node3D, left: bool = false, length: float = HAND_SLEEVE_LEN, shoulder: Variant = null) -> void:
	var axis: Vector3 = _side(HAND_FOREARM, left).normalized()
	if shoulder is Vector3:
		# founder 2026-12-13 "lil Blunt has never had sleeves ever": an arm with a shoulder to reach (the Shipment push) is his bare forearm,
		# grown from his own skin, bent at the elbow, the upper arm ending at the shoulder (Ep2LilBluntArms)
		var elbow_local: Vector3 = _side(HAND_CUT, left) - axis * Ep2LilBluntArms.OVERLAP + axis * (Ep2LilBluntArms.ELBOW_AT + Ep2LilBluntArms.OVERLAP)
		var dir_parent: Vector3 = Vector3(shoulder) - hand.transform * elbow_local
		Ep2LilBluntArms.grow_arm(hand, left, dir_parent, (hand.transform.basis.inverse() * dir_parent).length())
		return
	var hem: Array = [[0.0, 0.88, 0.0], [0.01, 1.0, 0.0], [0.04, 1.02, 0.0], [0.05, 0.98, 0.0]]
	var cloth: Array = [[0.046, 0.97, 0.0], [0.14, 1.0, 0.06], [0.30, 1.0, 0.05], [0.60, 0.98, 0.04], [length, 0.97, 0.03]]
	var cut: Vector3 = _side(HAND_CUT, left) - axis * 0.05
	var bend := {}
	if shoulder is Vector3:
		var elbow_local: Vector3 = cut + axis * ELBOW_AT
		var to_parent: Transform3D = hand.transform
		var dir_parent: Vector3 = Vector3(shoulder) - to_parent * elbow_local
		var dir_local: Vector3 = to_parent.basis.inverse() * dir_parent
		bend = {"at": ELBOW_AT, "to": dir_local.normalized(), "r": 0.06}
		# the upper arm ends AT the shoulder (out of frame, under the eye): run on past it and it sweeps across the lens as a green sheet
		var upper: float = dir_local.length()
		# the same rings as every other arm of his (the convention: same cloth, same thickness), cut where the upper arm reaches the shoulder
		var end: float = ELBOW_AT + upper
		var kept: Array = cloth.filter(func(ring): return float(ring[0]) < end)
		kept.append([end, 0.97, 0.03])
		cloth = kept
	var sleeve := MeshInstance3D.new()
	sleeve.name = "ArmSleeve"
	sleeve.mesh = Ep2BowView.sleeve_mesh(cut, axis, HAND_CUT_R * 1.14, hem, cloth, Ep2BowView.FOREARM_CLOTH, bend)
	sleeve.set_meta("arm_cut", {"at": cut, "axis": axis, "elbow": ELBOW_AT if not bend.is_empty() else length, "to": bend.get("to", axis),
		"bend": bend, "r_max": HAND_CUT_R * 1.14 * 1.02, "len": float(cloth[cloth.size() - 1][0])})
	hand.add_child(sleeve)


## Glove cut to elbow, in the glove's frame: with the glove's own forearm, about a forearm and a half of a fist (his proportions, not a pole).
const ELBOW_AT := 0.30


## A model-frame point or axis of the gun hand, for the right hand or its mirror image (the left hand is the glove mirrored in z).
static func _side(v: Vector3, left: bool) -> Vector3:
	return Vector3(v.x, v.y, -v.z) if left else v


static var _left_meshes: Dictionary = {}


## THE LEFT HAND (founder 2026-11-23: "his left hand and arm are not in sync with his right"). The right glove mirrored in its z as real geometry:
## positions and normals mirrored, tangent handedness flipped (so the normal map's leather and stitching light the same way), every triangle's winding
## reversed, and the SAME material resources as the right hand, so the two gloves match in colour, sleeve, bracer and scale. Built once per mesh, no pack bytes.
static func left_hand(packed: PackedScene) -> Node3D:
	var hand: Node3D = packed.instantiate() as Node3D
	for mi in hand.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		m.mesh = mirrored_mesh(m.mesh)
	return hand


static func mirrored_mesh(src: Mesh) -> ArrayMesh:
	var key: int = src.get_instance_id()
	if _left_meshes.has(key):
		return _left_meshes[key]
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] = Vector3(v[i].x, v[i].y, -v[i].z)
		arr[Mesh.ARRAY_VERTEX] = v
		if arr[Mesh.ARRAY_NORMAL] != null:
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in n.size():
				n[i] = Vector3(n[i].x, n[i].y, -n[i].z)
			arr[Mesh.ARRAY_NORMAL] = n
		if arr[Mesh.ARRAY_TANGENT] != null:
			var t: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for i in range(0, t.size(), 4):
				t[i + 2] = -t[i + 2]
				t[i + 3] = -t[i + 3]
			arr[Mesh.ARRAY_TANGENT] = t
		if arr[Mesh.ARRAY_INDEX] != null:
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size() - 2, 3):
				var b: int = idx[i + 1]
				idx[i + 1] = idx[i + 2]
				idx[i + 2] = b
			arr[Mesh.ARRAY_INDEX] = idx
		else:
			# unindexed: swap the 2nd and 3rd vertex of every triangle in every per-vertex array
			for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
				if arr[c] == null:
					continue
				var a = arr[c]
				for i in range(0, a.size() - 2, 3):
					var b = a[i + 1]
					a[i + 1] = a[i + 2]
					a[i + 2] = b
				arr[c] = a
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(si, src.surface_get_material(si))
	_left_meshes[key] = out
	return out


## The founder's Meshy view: his gun with Lil Blunt's gloved hands already on it (no procedural arms), and the same metas.
static func _make_meshy(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "View_" + id
	var gun: Node3D = model(id)
	gun.name = "Gun"
	root.add_child(gun)
	var a: Dictionary = MESHY_ANCHORS[id]
	root.set_meta("meshy", true)
	root.set_meta("hip_offset", a["hip"])
	root.set_meta("ads_cam", a["eye"])
	root.set_meta("arm_pivot", a["pivot"])
	root.set_meta("muzzle", a["muzzle"])
	# Place the aimed node directly so the eye point lands exactly on the camera for ANY aimed rotation (a pitched sight line, an
	# eye off the bore line): node = -(R * eye * scale) - sight drop.
	var rot: Vector3 = a.get("ads_rot", Vector3(0.0, PI, 0.0))
	root.set_meta("ads_rotation", rot)
	root.set_meta("ads_pos", -(Basis.from_euler(rot) * (Vector3(a["eye"]) * Ep2Viewmodel.VM_SCALE)) - Vector3(0.0, Ep2Viewmodel.VM_ADS_SIGHT_DROP, 0.0))
	root.set_meta("shot_sounds", SOUNDS.get(id, []))
	return root
