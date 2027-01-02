class_name Ep2ArmoryGunView
extends RefCounted

const DIR := "res://src/episode2/assets/weapons/armory/"
const MESHY := "res://src/episode2/extras/armory/meshy/"
const MESHY_MODELS := {
	Ep2ArmoryState.SHOT: MESHY + "lever_shotgun.glb",
	Ep2ArmoryState.MP18: MESHY + "mp18_drum.glb",
	Ep2ArmoryState.TOMMY: MESHY + "thompson_gold.glb",
	Ep2ArmoryState.BORCH: Ep2Extras.BORCHARDT_GUN,
	Ep2ArmoryState.BUFF: Ep2Extras.SHARPS_SCOPED,
}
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
## Meshy views, measured on the shrunk models. `eye` is the aimed eye, on the line over both sights; `ads_rot` levels that line; `hip` places
## the carry; `muzzle` the flash. `reach` draws the view that much larger about his eye: the scan's gloves are his size, the aim is unmoved.
const MESHY_ANCHORS := {
	# the scan stands askew: its barrel runs 5.5 degrees off z and is rolled 25; the aim sets it upright and level, sight over barrel
	Ep2ArmoryState.SHOT: {"muzzle": Vector3(-0.0445, 0.0080, 0.522), "eye": Vector3(0.0934, 0.076, -0.5907), "reach": 1.44, "hip": Vector3(0.03, -0.03, 0.04), "pivot": Vector3(0, -0.05, -0.15),
		"ads_rot": Vector3(-0.0875, PI + 0.086, 0.4375)},
	# the scan stands askew: barrel 5 degrees aside and 6 down, rolled 38. Upright, the snail drum lies level on the right, clear of the crosshair
	Ep2ArmoryState.MP18: {"muzzle": Vector3(0, 0.0, 0.42), "eye": Vector3(0.0787, 0.1211, -0.4869), "reach": 1.75, "hip": Vector3(0.03, -0.03, 0.06), "pivot": Vector3(0, -0.05, -0.15),
		"ads_rot": Vector3(-0.1438, PI - 0.0016, 0.6625)},
	# the scan stands askew: barrel 5 degrees aside, rolled 8. The eye looks over the cocking knob, between the rear sight's ears
	Ep2ArmoryState.TOMMY: {"muzzle": Vector3(0, 0.0, 0.44), "eye": Vector3(0.0366, 0.0573, -0.4353), "reach": 1.72, "hip": Vector3(0.03, -0.03, 0.09), "pivot": Vector3(0, -0.05, -0.12),
		"ads_rot": Vector3(-0.0554, PI + 0.0854, 0.1437)},
}
## `view_scale` draws the whole view larger in his hands (Ep2Viewmodel applies the "vm_scale" meta); `size` is the glove's size on screen beside
## the Borchardt's, whatever the view's scale; `wrist_drop` lowers the wrist about the fist (radians). Every point is in the gun's own metres; `hip_offset` is in the camera's.
const HELD := {
	Ep2ArmoryState.BORCH: {"gun_scale": 2.0, "gun_at": Vector3(0.0, 0.008, -0.149), "muzzle": Vector3(0, 0.008, 0.305), "eye": Vector3(0, 0.073, -0.68),
		"hands": [{"at": Ep2RemingtonView.FOUNDER_OFFSET + Vector3(0.008, 0.0, 0.0), "size": 1.0, "mirror": false, "pistol": true, "wrist_drop": 0.23}],
		"hip_rotation": Vector3(0.03, PI + 0.28, -0.04), "hip_offset": Vector3(0.015, 0.09, -0.11), "arm_pivot": Vector3(-0.14, -0.27, -0.32), "reload_roll": -0.15},
	Ep2ArmoryState.BUFF: {"view_scale": 1.4, "gun_scale": 1.0, "gun_at": Vector3.ZERO, "muzzle": Vector3(0, 0.0, 0.75), "eye": Vector3(0, 0.0794, -0.24), "scoped": true,
		"hands": [{"at": Vector3.ZERO, "size": 1.0, "mirror": false, "forearm_grown": true, "open": 0.03,
				"grip": Vector3(-0.02, -0.115, -0.24), "forearm": Vector3(-0.82, -0.2, -0.54), "around": Vector3(0.12, 0.31, 0.94)},
			{"at": Vector3.ZERO, "size": 1.0, "mirror": true, "forearm_grown": true,
				"grip": Vector3(0.0, -0.057, 0.165), "forearm": Vector3(0.88, -0.26, -0.40), "around": Vector3(0.3, 0.45, 0.84)}],
		"hip_rotation": Vector3(0.03, PI + 0.26, -0.04), "hip_offset": Vector3(0.02, -0.02, -0.2), "arm_pivot": Vector3(0.0, -0.075, -0.11),
		"reload_roll": 0.06},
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
const GLOVE := Color(0.36, 0.34, 0.20)
const GLOVE_DARK := Color(0.27, 0.25, 0.14)
## Forearms leave the frame DOWNWARD (rifle-local, muzzle +Z): never across the middle of the view.
const RIGHT_FOREARM := Vector3(-0.42, -0.78, -0.48)
const LEFT_FOREARM := Vector3(0.28, -0.84, -0.46)


static func has_view(id: String) -> bool:
	return MODELS.has(id)


static func meshy(id: String) -> bool:
	return MESHY_MODELS.has(id) and Ep2Extras.has(str(MESHY_MODELS[id]))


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
			if m == null or Ep2LilBluntArms.is_glove(m):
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
	var packed: PackedScene = load(Ep2Extras.GUN_HAND) as PackedScene
	for spec in a["hands"]:
		var left: bool = spec["mirror"]
		# turned a quarter, the model's z is the view's x: the left hand is the glove mirrored in z, built as real geometry (no negative scale)
		var hand: Node3D = left_hand(packed) if left else packed.instantiate() as Node3D
		hand.name = "GunHandLeft" if left else "GunHand"
		hand.rotation.y = Ep2RemingtonView.FOUNDER_TURN
		hand.position = spec["at"]
		var size: float = float(spec["size"]) / float(a.get("view_scale", 1.0))
		hand.scale = Vector3.ONE * size
		if spec.has("wrist_drop"):
			var fist: Vector3 = hand.transform * HAND_FIST
			hand.transform.basis = Basis(Vector3.RIGHT, -float(spec["wrist_drop"])) * hand.transform.basis
			hand.position = fist - hand.transform.basis * HAND_FIST
		if spec.get("pistol", false):
			Ep2LilBluntArms.pistol_fist(hand)
		if spec.has("grip"):
			_regrip(hand, spec["grip"], spec["forearm"], spec["around"], left)
		if spec.get("forearm_grown", false):
			var carry := Transform3D(Basis.from_euler(a["hip_rotation"]), Ep2Viewmodel.VM_HIP_POS + Vector3(a["hip_offset"]))
			carry.basis = carry.basis.scaled(Vector3.ONE * Ep2Viewmodel.VM_SCALE * float(a.get("view_scale", 1.0)))
			var eye: Vector3 = (carry * hand.transform).affine_inverse() * Vector3.ZERO
			Ep2LilBluntArms.grow_forearm(hand, left, eye - Ep2LilBluntArms.mouth(left))
		if spec.has("open"):
			Ep2LilBluntArms.open_round(hand, left, spec["open"], OPEN_REACH)
		hands.add_child(hand, true)
	root.set_meta("meshy", true)
	root.set_meta("vm_scale", float(a.get("view_scale", 1.0)))
	root.set_meta("hip_offset", a["hip_offset"])
	root.set_meta("arm_pivot", a["arm_pivot"])
	root.set_meta("ads_cam", a["eye"])
	root.set_meta("muzzle", a["muzzle"])
	root.set_meta("shot_sounds", SOUNDS.get(id, []))
	if a.has("reload_roll"):
		root.set_meta("reload_roll", a["reload_roll"])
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
## A fist opened round thick wood moves only this near its grip axis (glove metres): fingers and thumb, never the bracer.
const OPEN_REACH := 0.2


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


## A model-frame point or axis of the gun hand, for the right hand or its mirror image (the left hand is the glove mirrored in z).
static func _side(v: Vector3, left: bool) -> Vector3:
	return Vector3(v.x, v.y, -v.z) if left else v


static var _left_meshes: Dictionary = {}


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


static func _make_meshy(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "View_" + id
	var gun: Node3D = model(id)
	gun.name = "Gun"
	root.add_child(gun)
	var a: Dictionary = MESHY_ANCHORS[id]
	var eye: Vector3 = Basis.from_euler(Ep2Viewmodel.VM_HIP_ROT).inverse() * -(Ep2Viewmodel.VM_HIP_POS + Vector3(a["hip"])) / Ep2Viewmodel.VM_SCALE
	Ep2LilBluntArms.grow_on_scan(gun, id, root, Transform3D.IDENTITY, eye)
	root.set_meta("meshy", true)
	root.set_meta("reach", a["reach"])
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
