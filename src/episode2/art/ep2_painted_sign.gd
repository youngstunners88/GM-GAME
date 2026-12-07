class_name Ep2PaintedSign
extends RefCounted
## FIX THE SHIT F5 + F12 (founder 2026-12-06, image5: the auction signs read as "plastic" game text floating on the facade).
## Every sign in the town's own style: a weathered painted board (tools/ep2_forge/paint_town_signs.py, sign_<KEY>.png, the same painter
## as SALOON / ASSAY / AUCTIONS) on a timber backing with an iron edge, lit by the scene like any other wood - never an unlit Label3D.
## `hang` adds two chains up to an iron bracket rod (a board hung from a porch beam or a gate's cross-timber).
## Built facing +Z (the painted face looks down +Z); rotate the returned node to face the street.

const TEX_DIR := "res://src/episode2/assets/town/"
const DEPTH := 0.07                          # the backing board's thickness


## The painted texture for `key`, or null when it is not in the build.
static func texture(key: String) -> Texture2D:
	var path: String = TEX_DIR + "sign_%s.png" % key
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## A board `width` metres wide carrying sign_<key>.png. Returns null when the painted board is missing (the caller then shows nothing,
## never a fallback floating label).
## `post_len` > 0 stands it on two timber posts of that length below the board (propped on a wagon bed or in the ground, never floating).
static func board(key: String, width: float, hang: bool = false, chain_len: float = 0.5, post_len: float = 0.0) -> Node3D:
	var tex: Texture2D = texture(key)
	if tex == null:
		return null
	var height: float = width * float(tex.get_height()) / float(tex.get_width())     # the painted aspect
	var root := Node3D.new()
	root.name = "PaintedSign_" + key
	root.set_meta("ep2_painted_sign", key)
	var timber: StandardMaterial3D = Ep2GoldTown._tex_mat("", Color(0.40, 0.27, 0.16), 0.9, Ep2GoldTown.TIMBER_TEX)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.15, 0.14)
	iron.metallic = 0.6
	iron.roughness = 0.6
	_box(root, "Backing", Vector3(width + 0.08, height + 0.08, DEPTH), Vector3(0, 0, -DEPTH * 0.5), timber)
	# the iron strap round the edge (nail heads at the corners): a board, not a sticker
	for k in [[Vector3(width + 0.1, 0.025, DEPTH + 0.01), Vector3(0, height * 0.5 + 0.04, -DEPTH * 0.5)],
			[Vector3(width + 0.1, 0.025, DEPTH + 0.01), Vector3(0, -height * 0.5 - 0.04, -DEPTH * 0.5)],
			[Vector3(0.025, height + 0.1, DEPTH + 0.01), Vector3(-width * 0.5 - 0.04, 0, -DEPTH * 0.5)],
			[Vector3(0.025, height + 0.1, DEPTH + 0.01), Vector3(width * 0.5 + 0.04, 0, -DEPTH * 0.5)]]:
		_box(root, "Strap", k[0], k[1], iron)
	var face := MeshInstance3D.new()
	face.name = "Face"
	var qm := QuadMesh.new()
	qm.size = Vector2(width, height)
	face.mesh = qm
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = tex
	paint.roughness = 0.92                    # flat old paint on wood: lit and shadowed by the sun like the town's boards
	paint.metallic_specular = 0.2
	face.material_override = paint
	face.position = Vector3(0, 0, 0.002)
	root.add_child(face)
	if post_len > 0.0:
		for x in [-width * 0.4, width * 0.4]:
			_box(root, "Post", Vector3(0.09, post_len + height * 0.5, 0.09), Vector3(x, -(post_len + height * 0.5) * 0.5, -DEPTH - 0.045), timber)
	if hang:
		var top: float = height * 0.5 + 0.04
		for x in [-width * 0.38, width * 0.38]:
			for i in int(ceil(chain_len / 0.07)):          # links: small iron boxes, alternate turns
				var link := _box(root, "Chain", Vector3(0.018, 0.06, 0.035 if i % 2 == 0 else 0.012), Vector3(x, top + 0.035 + i * 0.07, -DEPTH * 0.5), iron)
				link.rotation.y = 0.0 if i % 2 == 0 else PI * 0.5
		_box(root, "Bracket", Vector3(width * 0.9, 0.04, 0.04), Vector3(0, top + chain_len + 0.04, -DEPTH * 0.5), iron)
	return root


static func _box(parent: Node3D, n: String, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi
