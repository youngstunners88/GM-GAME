class_name Ep2HammerLoadout
extends RefCounted

## The pistol man (rigged), and the coats that keep the gang from looking like copies: "" is the cloth baked into the model.
const OUTLAW_MODEL := "res://src/episode2/extras/people/hammer_outlaw.glb"
const PISTOL_MODELS: Array = [OUTLAW_MODEL, "res://src/episode2/extras/people/townsman_rancher.glb"]
const OUTLAW_COATS: Array = ["", "res://src/episode2/extras/people/hammer_outlaw_coat_b.jpg", "res://src/episode2/extras/people/hammer_outlaw_coat_c.jpg"]
const RIFLEMAN_MODEL := "res://src/episode2/extras/river_assets/hammer_rifleman.glb"
## Muzzle in the aimed pose as a fraction of his height (measured in the bake; RiverCoverChamber.RIFLE_MUZZLE is the same point).
const RIFLE_MUZZLE := Vector3(-0.194, 0.836, 0.422)

## Lake trail: the gun each ambusher carries, by BANDIT_SPECS index. A Borchardt man charges; an 1886 man holds his rock.
const LAKE_TRAIL: Array = [
	Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.WIN,
	Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH,
	Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN,
]
## The ridge top, by RiverCoverChamber.WATCH_POSTS index.
const RIDGE: Array = [Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN,
	Ep2ArmoryState.WIN, Ep2ArmoryState.WIN, Ep2ArmoryState.WIN,
	Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF]
## What a dead man's gun holds: one magazine / one tube.
const ROUNDS: Dictionary = {Ep2ArmoryState.BORCH: 8, Ep2ArmoryState.WIN: 6, Ep2ArmoryState.BUFF: 4}

## The rifle in each baked pose, in the GLB's own units (model space, Y up): muzzle point, barrel direction (toward the muzzle).
const RIFLE_LINE: Dictionary = {
	"idle": [Vector3(-0.2008, 0.6059, 0.4089), Vector3(-0.3418, -0.4384, 0.8313)],
	"draw": [Vector3(-0.2008, 0.8310, 0.4202), Vector3(-0.3480, 0.0215, 0.9373)],
}
const RIFLE_RADIUS := 0.03          # a triangle whose three corners are all this close to the rifle's line is rifle
const RIFLE_BACK := 0.55            # the rifle runs this far behind its muzzle (butt plate)
const RIFLE_PAST := 0.01

const SHARPS_MODEL := Ep2Extras.SHARPS_SCOPED
const SHARPS_MUZZLE_Z := 0.749
const SHARPS_BUTT_Z := -0.459
const HELD_SHARPS := "HammerSharps"
const WIN_MODEL := "res://src/episode2/assets/winchester_1886.glb"
const WIN_BUTT_Z := -0.600
const WIN_MUZZLE_Z := 0.742
const WIN_BARREL_END_Z := 0.600                            # where the model's barrel stops: the glint, the flash and the smoke sit here
const WIN_SCALE := 1.15 / (WIN_MUZZLE_Z - WIN_BUTT_Z)    # 1.15 m overall: an 1886 rifle with its 26-inch barrel
const WIN_BORE_Y := 0.072
const HELD_WIN := "HammerWinchesterHeld"

static var _split_cache: Dictionary = {}
static var _coat_mats: Dictionary = {}           # coat index -> the one material every man in that coat shares
## Held so the room's background build pays the loads, never the frame he walks in on (cargo hill gate: one frame <= 60 ms).
static var _sharps_scene: PackedScene = null
static var _win_scene: PackedScene = null
static var _rifleman_scene: PackedScene = null       # "<mesh rid>" -> [body ArrayMesh, rifle ArrayMesh, rifle centre, basis]


## The pistol man's model in this build, "" when neither is streamed in.
static func pistol_model() -> String:
	for path in PISTOL_MODELS:
		if Ep2Extras.has(str(path)):
			return str(path)
	return ""


## Puts coat `coat` on an outlaw. False when `folk` is another body (the caller tints that one).
static func wear_coat(folk: Ep2TownFolk, coat: int) -> bool:
	if folk == null or folk.model == null or folk.model.scene_file_path != OUTLAW_MODEL:
		return false
	var index: int = posmod(coat, OUTLAW_COATS.size())
	folk.set_meta("coat", index)
	var path: String = str(OUTLAW_COATS[index])
	if path == "" or not Ep2Extras.has(path):
		return true
	for node in folk.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for k in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var base := mi.mesh.surface_get_material(k) as BaseMaterial3D
			if base == null:
				continue
			if not _coat_mats.has(index):
				var mat := base.duplicate() as BaseMaterial3D
				mat.albedo_texture = load(path) as Texture2D
				_coat_mats[index] = mat
			mi.set_surface_override_material(k, _coat_mats[index])
	return true


static func gun_for(zone: Array, index: int) -> String:
	return str(zone[index]) if index >= 0 and index < zone.size() else Ep2ArmoryState.BORCH


static func rounds_for(gun: String) -> int:
	return int(ROUNDS.get(gun, 6))


## A Winchester man can be drawn only when the streamed rifleman is mounted; otherwise he is a pistol man (never an empty slot).
static func rifle_available() -> bool:
	return Ep2Extras.has(RIFLEMAN_MODEL)


## His muzzle in his own (folk) frame at `height`: where the flash and the glint belong, never his chest.
static func muzzle_local(height: float) -> Vector3:
	return RIFLE_MUZZLE * height


## Lift the rifle out of the dead man's visible pose. Returns the rifle as its own node (centred on the rifle, barrel along +z, at his
## scale), or null when he is not a rifleman. His body keeps everything else, hands included.
static func split_rifle(folk: Ep2TownFolk) -> Node3D:
	if folk == null or folk.model == null:
		return null
	var held: Node3D = _take_held_sharps(folk)
	if held != null:
		return held
	var mi: MeshInstance3D = null
	for node in folk.model.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).visible and RIFLE_LINE.has(String(node.name).to_lower()):
			mi = node
			break
	if mi == null or mi.mesh == null:
		return null
	var key: String = str(mi.mesh.get_rid().get_id())
	if not _split_cache.has(key):
		var line: Array = RIFLE_LINE[String(mi.name).to_lower()]
		_split_cache[key] = _split(mi.mesh, line[0], (line[1] as Vector3).normalized())
	var parts: Array = _split_cache[key]
	if parts.is_empty():
		return null
	mi.mesh = parts[0]
	var rifle := MeshInstance3D.new()
	rifle.name = "HammerWinchester"
	rifle.mesh = parts[1]
	# his size lives on the nodes above the mesh (the folk's height fit): the rifle keeps the size it had in his hands
	var s: float = mi.global_transform.basis.get_scale().y if mi.is_inside_tree() else absf(folk.model.scale.y)
	rifle.scale = Vector3(s, s, s)
	return rifle


## The barrel's turn off his own facing in the aimed pose: he stands bladed, so his body faces this much away from what he aims at.
static func aim_yaw_offset() -> float:
	var d: Vector3 = RIFLE_LINE["draw"][1]
	return -atan2(d.x, d.z)


const BEND_STEP := 10
const BEND_MAX := 40
const BEND_WAIST := Vector3(0.0, 0.54, 0.0)
const BEND_CHEST := Vector3(0.0, 0.77, 0.0)
const BEND_SHARE := 0.4                      # of the lift taken at the waist; the shoulders and arms take the rest
static var _bend_cache: Dictionary = {}      # level mesh id -> {step: ArrayMesh}


## Lifts an aiming rifleman's barrel `pitch` radians above level: he leans back from the waist and raises the rifle, feet planted.
static func aim_up(folk: Ep2TownFolk, pitch: float) -> void:
	if folk == null or folk.model == null:
		return
	var deg: int = clampi(roundi(rad_to_deg(pitch) / float(BEND_STEP)) * BEND_STEP, 0, BEND_MAX)
	for node in folk.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if String(mi.name).to_lower() != "draw" or mi.mesh == null:
			continue
		if int(mi.get_meta("aim_deg", 0)) == deg:
			return
		if not mi.has_meta("level_mesh"):
			mi.set_meta("level_mesh", mi.mesh)
		var level: Mesh = mi.get_meta("level_mesh")
		mi.mesh = level if deg == 0 else bent_mesh(level, deg)
		mi.set_meta("aim_deg", deg)
		for held_name in [HELD_WIN, HELD_SHARPS]:
			var wrap: Node3D = mi.get_node_or_null(held_name)
			if wrap != null:
				if not wrap.has_meta("level_xf"):
					wrap.set_meta("level_xf", wrap.transform)
				wrap.transform = _bend_whole(deg_to_rad(float(deg))) * (wrap.get_meta("level_xf") as Transform3D)
		return


## The muzzle of the long gun in his aimed hands, in the world; INF when he holds none.
static func held_muzzle(folk: Ep2TownFolk) -> Vector3:
	if folk == null or folk.model == null:
		return Vector3.INF
	for held_name in [HELD_WIN, HELD_SHARPS]:
		for node in folk.model.find_children(held_name, "Node3D", true, false):
			var wrap: Node3D = node
			if String(wrap.get_parent().name).to_lower() == "draw" and wrap.has_meta("length") and wrap.is_inside_tree():
				return wrap.to_global(Vector3(0.0, 0.0, float(wrap.get_meta("length"))))
	return Vector3.INF


static func _bend_axis() -> Vector3:
	return (RIFLE_LINE["draw"][1] as Vector3).cross(Vector3.UP).normalized()


static func _about(pivot: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, pivot - b * pivot)


static func _bend_whole(pitch: float) -> Transform3D:
	var axis: Vector3 = _bend_axis()
	return _about(BEND_WAIST, axis, pitch * BEND_SHARE) * _about(BEND_CHEST, axis, pitch * (1.0 - BEND_SHARE))


## `level` with everything above the waist bent `deg` upward, built once per mesh and step.
static func bent_mesh(level: Mesh, deg: int) -> Mesh:
	var id: String = str(level.get_rid().get_id())
	var steps: Dictionary = _bend_cache.get(id, {})
	if steps.has(deg):
		return steps[deg]
	var axis: Vector3 = _bend_axis()
	var ahead: Vector3 = Vector3.UP.cross(axis).normalized()
	if ahead.dot(RIFLE_LINE["draw"][1]) < 0.0:
		ahead = -ahead
	var pitch: float = deg_to_rad(float(deg))
	var out := ArrayMesh.new()
	for si in level.get_surface_count():
		var arrays: Array = level.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		for i in verts.size():
			var v: Vector3 = verts[i]
			if v.y < 0.46:
				continue
			var waist: float = smoothstep(0.46, 0.62, v.y)
			var arms: float = smoothstep(0.07, 0.15, v.dot(ahead)) * smoothstep(0.52, 0.62, v.y)
			var chest: float = maxf(smoothstep(0.68, 0.82, v.y), arms)
			var turn: Transform3D = _about(BEND_WAIST, axis, pitch * BEND_SHARE * waist) * _about(BEND_CHEST, axis, pitch * (1.0 - BEND_SHARE) * chest)
			verts[i] = turn * v
			if not normals.is_empty():
				normals[i] = turn.basis * normals[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(si, level.surface_get_material(si))
	steps[deg] = out
	_bend_cache[id] = steps
	return out


## Background build step: bends the rifleman's aimed pose to one step, so a raft man costs nothing to raise in play.
static func warm_bend(deg: int) -> void:
	if _rifleman_scene == null:
		return
	var probe: Node = _rifleman_scene.instantiate()
	for node in probe.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if String(mi.name).to_lower() == "draw" and mi.mesh != null:
			var parts: Array = _split_cache.get(str(mi.mesh.get_rid().get_id()), [])
			bent_mesh(parts[0] if not parts.is_empty() else mi.mesh, deg)
	probe.free()


static func arm_sharps(folk: Ep2TownFolk) -> Vector3:
	return arm_long_gun(folk, Ep2ArmoryState.BUFF)


## A Winchester man (H13): the same, with the real 1886 in place of the baked stick.
static func arm_winchester(folk: Ep2TownFolk) -> Vector3:
	return arm_long_gun(folk, Ep2ArmoryState.WIN)


## The held gun for `gun` (BUFF or WIN), cut into both of his poses along the baked rifle's line. Vector3.INF when the model is missing.
static func arm_long_gun(folk: Ep2TownFolk, gun: String) -> Vector3:
	var is_win: bool = gun == Ep2ArmoryState.WIN
	var path: String = WIN_MODEL if is_win else SHARPS_MODEL
	if folk == null or folk.model == null or not Ep2Extras.has(path):
		return Vector3.INF
	if is_win:
		warm_winchester()
	else:
		warm_sharps()
	var ps: PackedScene = _win_scene if is_win else _sharps_scene
	if ps == null:
		return Vector3.INF
	var muzzle_at := Vector3.INF
	for node in folk.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var key: String = String(mi.name).to_lower()
		if not RIFLE_LINE.has(key) or mi.mesh == null:
			continue
		var line: Array = RIFLE_LINE[key]
		var d: Vector3 = (line[1] as Vector3).normalized()
		var rid: String = str(mi.mesh.get_rid().get_id())
		if not _split_cache.has(rid):
			_split_cache[rid] = _split(mi.mesh, line[0], d)
		var parts: Array = _split_cache[rid]
		if parts.is_empty():
			continue
		mi.mesh = parts[0]
		var wrap := Node3D.new()
		wrap.name = HELD_WIN if is_win else HELD_SHARPS
		mi.add_child(wrap)
		# metres -> his model units: the mesh's own world scale is how big one unit of the GLB is on him
		var s: float = mi.global_transform.basis.get_scale().y if mi.is_inside_tree() else absf(folk.model.scale.y)
		var k: float = 1.0 / maxf(s, 0.001)
		wrap.transform = Transform3D(bore_basis(d), (line[0] as Vector3) - d * RIFLE_BACK)
		wrap.scale = Vector3(k, k, k)
		var g: Node3D = ps.instantiate() as Node3D
		var length: float
		if is_win:
			# muzzle along +z, its butt plate on the baked butt plate, the bore on the baked rifle's line
			g.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * WIN_SCALE),
				Vector3(0.0, -WIN_BORE_Y * WIN_SCALE, -WIN_BUTT_Z * WIN_SCALE))
			length = (WIN_BARREL_END_Z - WIN_BUTT_Z) * WIN_SCALE
		else:
			g.position = Vector3(0.0, 0.0, -SHARPS_BUTT_Z)          # his butt on the butt plate
			length = SHARPS_MUZZLE_Z - SHARPS_BUTT_Z
		wrap.add_child(g)
		wrap.set_meta("length", length)
		if key == "draw" and folk.is_inside_tree() and wrap.is_inside_tree():
			muzzle_at = folk.to_local(wrap.to_global(Vector3(0.0, 0.0, length)))
	return muzzle_at


## The real long gun for a man whose own fingers hold it (Ep2 rifle stances): origin at the wrist on the grip, barrel along +z. Meta "muzzle"
## is the barrel's end along +z. An empty node when the model is missing.
static func long_gun_in_hand(gun: String) -> Node3D:
	const GRIP_BACK := 0.30
	const UNDER_BORE := 0.075
	var is_win: bool = gun == Ep2ArmoryState.WIN
	var root := Node3D.new()
	root.name = HELD_WIN if is_win else HELD_SHARPS
	if is_win:
		warm_winchester()
	else:
		warm_sharps()
	var ps: PackedScene = _win_scene if is_win else _sharps_scene
	root.set_meta("muzzle", 0.75)
	if ps == null:
		return root
	var g: Node3D = ps.instantiate() as Node3D
	if is_win:
		g.scale = Vector3.ONE * WIN_SCALE
		g.position = Vector3(0.0, UNDER_BORE - WIN_BORE_Y * WIN_SCALE, -WIN_BUTT_Z * WIN_SCALE - GRIP_BACK)
		root.set_meta("muzzle", (WIN_BARREL_END_Z - WIN_BUTT_Z) * WIN_SCALE - GRIP_BACK)
	else:
		g.position = Vector3(0.0, UNDER_BORE, -SHARPS_BUTT_Z - GRIP_BACK)
		root.set_meta("muzzle", SHARPS_MUZZLE_Z - SHARPS_BUTT_Z - GRIP_BACK)
	root.add_child(g)
	return root


## Background build step: load the ridge Winchester once and hold it (main pack, never streamed).
static func warm_winchester() -> void:
	if _win_scene == null and ResourceLoader.exists(WIN_MODEL):
		_win_scene = load(WIN_MODEL) as PackedScene


## Background build step (RiverCoverChamber._build_steps): load the Sharps once and hold it.
static func warm_sharps() -> void:
	if _sharps_scene == null and Ep2Extras.has(SHARPS_MODEL):
		_sharps_scene = load(SHARPS_MODEL) as PackedScene


## Background build step: hold the rifleman and cut the Winchester out of both of his poses now, so a Sharps man costs nothing to arm
## when the room goes live (the poses' meshes are shared by every instance, so the cut is keyed once per pose).
static func warm_rifleman_cut() -> void:
	if not rifle_available():
		return
	if _rifleman_scene == null:
		_rifleman_scene = load(RIFLEMAN_MODEL) as PackedScene
	if _rifleman_scene == null:
		return
	var probe: Node = _rifleman_scene.instantiate()
	for node in probe.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var key: String = String(mi.name).to_lower()
		if RIFLE_LINE.has(key) and mi.mesh != null:
			var rid: String = str(mi.mesh.get_rid().get_id())
			if not _split_cache.has(rid):
				var line: Array = RIFLE_LINE[key]
				_split_cache[rid] = _split(mi.mesh, line[0], (line[1] as Vector3).normalized())
	probe.free()


## A dead Sharps man's gun: the held Sharps of the pose he fell in, lifted out as the drop's gun (centred, barrel along +z, at his size);
## the other pose's copy is freed.
static func _take_held_sharps(folk: Ep2TownFolk) -> Node3D:
	var out: Node3D = null
	var held: Array = folk.model.find_children(HELD_SHARPS, "Node3D", true, false)
	held.append_array(folk.model.find_children(HELD_WIN, "Node3D", true, false))
	for node in held:
		var wrap: Node3D = node
		var mi: Node3D = wrap.get_parent() as Node3D
		if out == null and mi != null and mi.visible:
			var size: float = wrap.global_transform.basis.get_scale().y if wrap.is_inside_tree() else 1.0
			mi.remove_child(wrap)
			wrap.transform = Transform3D.IDENTITY
			wrap.scale = Vector3(size, size, size)
			var gun: Node3D = wrap.get_child(0) as Node3D
			if gun != null:
				if String(wrap.name) == HELD_WIN:
					gun.position = Vector3(0.0, -WIN_BORE_Y * WIN_SCALE, -(WIN_MUZZLE_Z + WIN_BUTT_Z) * 0.5 * WIN_SCALE)   # centred
				else:
					gun.position = Vector3(0.0, 0.0, -(SHARPS_MUZZLE_Z + SHARPS_BUTT_Z) * 0.5)
			out = wrap
		else:
			wrap.queue_free()
	return out


static func bore_basis(d: Vector3) -> Basis:
	var x: Vector3 = Vector3.UP.cross(d).normalized()
	if x.length() < 0.5:
		x = Vector3.RIGHT
	return Basis(x, d.cross(x).normalized(), d)


static func _split(mesh: Mesh, muzzle: Vector3, d: Vector3) -> Array:
	var tip: Vector3 = muzzle + d * RIFLE_PAST
	var butt: Vector3 = muzzle - d * RIFLE_BACK
	var centre: Vector3 = (tip + butt) * 0.5
	var basis: Basis = bore_basis(d)
	var to_rifle := Transform3D(basis, centre).affine_inverse()
	var body := ArrayMesh.new()
	var rifle := ArrayMesh.new()
	var found: int = 0
	for si in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			for i in verts.size():
				idx.append(i)
		var near := PackedByteArray()
		near.resize(verts.size())
		var seg: Vector3 = tip - butt
		var seg_l2: float = seg.length_squared()
		for i in verts.size():
			var w: Vector3 = verts[i] - butt
			var t: float = clampf(w.dot(seg) / seg_l2, 0.0, 1.0)
			near[i] = 1 if (w - seg * t).length() < RIFLE_RADIUS else 0
		var keep := PackedInt32Array()
		var take := PackedInt32Array()
		for t in idx.size() / 3:
			var a: int = idx[t * 3]
			var b: int = idx[t * 3 + 1]
			var c: int = idx[t * 3 + 2]
			if near[a] == 1 and near[b] == 1 and near[c] == 1:
				take.append_array([a, b, c])
			else:
				keep.append_array([a, b, c])
		found += take.size() / 3
		var mat: Material = mesh.surface_get_material(si)
		if not keep.is_empty():
			var ba: Array = arrays.duplicate()
			ba[Mesh.ARRAY_INDEX] = keep
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ba)
			body.surface_set_material(body.get_surface_count() - 1, mat)
		if not take.is_empty():
			# only the rifle's own vertices, in the rifle's frame (so its bounds are the rifle, not the whole man)
			var remap: Dictionary = {}
			var order := PackedInt32Array()
			var ri := PackedInt32Array()
			for v in take:
				if not remap.has(v):
					remap[v] = order.size()
					order.append(v)
				ri.append(int(remap[v]))
			var ra: Array = []
			ra.resize(Mesh.ARRAY_MAX)
			var rv := PackedVector3Array()
			for v in order:
				rv.append(to_rifle * verts[v])
			ra[Mesh.ARRAY_VERTEX] = rv
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var nn: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var rn := PackedVector3Array()
				for v in order:
					rn.append((to_rifle.basis * nn[v]).normalized())
				ra[Mesh.ARRAY_NORMAL] = rn
			if arrays[Mesh.ARRAY_TEX_UV] != null:
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				var ru := PackedVector2Array()
				for v in order:
					ru.append(uv[v])
				ra[Mesh.ARRAY_TEX_UV] = ru
			if arrays[Mesh.ARRAY_COLOR] != null:
				var col: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				var rc := PackedColorArray()
				for v in order:
					rc.append(col[v])
				ra[Mesh.ARRAY_COLOR] = rc
			ra[Mesh.ARRAY_INDEX] = ri
			rifle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ra)
			rifle.surface_set_material(rifle.get_surface_count() - 1, mat)
	if found == 0:
		return []
	return [body, rifle]
