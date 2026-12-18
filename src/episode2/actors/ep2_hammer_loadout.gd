class_name Ep2HammerLoadout
extends RefCounted
## What Jack Hammer's men carry, per zone - the ONE table (New Shit 1122 P3-C, 2026-11-24) - and how a Winchester man lets go of his
## rifle when he is shot.
##
## The riflemen are the founder's Hammer rifleman (river_assets/hammer_rifleman.glb, two baked poses: Idle = low ready, Draw = aimed),
## both hands on the 1886 in both poses (rifle_pose decision: route a, reuse - it passes the contact check by construction). The rifle is
## part of his mesh, so at death split_rifle() lifts the rifle's triangles out of the visible pose into their own node (no new asset in
## the pack): the body keeps its empty gripping hands, the rifle becomes the Ep2WeaponDrop's gun lying in the dirt. The capsule that
## selects the rifle was measured on the GLB (tools: p3/evidence/P3-C/cut.py, contact sheet cut9/sheet.png).

const RIFLEMAN_MODEL := "res://src/episode2/extras/river_assets/hammer_rifleman.glb"
## Muzzle in the aimed pose as a fraction of his height (measured in the bake; RiverCoverChamber.RIFLE_MUZZLE is the same point).
const RIFLE_MUZZLE := Vector3(-0.194, 0.836, 0.422)

## Lake trail: the gun each ambusher carries, by BANDIT_SPECS index (18 men; the chasing rider keeps his revolver). Riflemen are
## holdouts (they fight from their rock); the rushers (index % 5 in 1, 3) stay pistol men. Crew totals are unchanged.
const LAKE_TRAIL: Array = [
	Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN,
	Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH,
	Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.BORCH, Ep2ArmoryState.WIN,
]
## The day-88 ridge: Hammer's watchers at their lookouts above the river (RiverCoverChamber.WATCH_POSTS, by index). FIX THE SHIT 2 G10
## (founder 2026-12-09: "Some of hammer's men on the top of the ridge should have winchesters in conjunction with those who have Sharps"):
## the long guns (Sharps 1874) hold the far lookouts and reach out 160 m; the Winchester men hold the closer ones, quicker and deadlier
## up close. Every pair of neighbouring posts mixes the two.
## M3 (FIX THE SHIT 7, 2026-12-18: "more of hammer's men here on top that have winchesters"): posts 6-8 are three more Winchester men.
const RIDGE: Array = [Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN,
	Ep2ArmoryState.WIN, Ep2ArmoryState.WIN, Ep2ArmoryState.WIN]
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

## The Sharps a ridge Sharps man holds (G10, founder 2026-12-09): the founder's scoped Sharps, the one the armory shows and Lil Blunt holds
## (Ep2Extras.SHARPS_SCOPED; the bare sharps_1874.glb draws with half its faces culled), muzzle +z, butt -z, in metres.
const SHARPS_MODEL := Ep2Extras.SHARPS_SCOPED
const SHARPS_MUZZLE_Z := 0.749
const SHARPS_BUTT_Z := -0.459
const HELD_SHARPS := "HammerSharps"
## H13 (FIX THE SHIT 3, founder 2026-12-12: "some of hammers men on top of the ridge need to have winchesters. i stated this before so if
## it didnt ship make sure!!!"). G10 shipped them, but holding the lever rifle baked into the rifleman mesh: a thin dark stick at low
## ready that reads as a pistol or nothing at 20 m, even through the Sharps scope (docs/captures/fix-the-shit-3/h13/). A ridge Winchester
## man now holds the real 1886 (the one Inferno carries, in the main pack: no stream needed), set in his hands the way the Sharps men's
## Sharps is. Model frame (its root, the child node's own 1.2 scale and turn included, every surface measured): butt plate at z -0.600,
## muzzle at z +0.742 (1.342 m), bore at y 0.072.
const WIN_MODEL := "res://src/episode2/assets/winchester_1886.glb"
const WIN_BUTT_Z := -0.600
const WIN_MUZZLE_Z := 0.742
const WIN_SCALE := 1.15 / (WIN_MUZZLE_Z - WIN_BUTT_Z)    # 1.15 m overall: an 1886 rifle with its 26-inch barrel
const WIN_BORE_Y := 0.072
const HELD_WIN := "HammerWinchesterHeld"

static var _split_cache: Dictionary = {}
## Held so the room's background build pays the loads, never the frame he walks in on (cargo hill gate: one frame <= 60 ms).
static var _sharps_scene: PackedScene = null
static var _win_scene: PackedScene = null
static var _rifleman_scene: PackedScene = null       # "<mesh rid>" -> [body ArrayMesh, rifle ArrayMesh, rifle centre, basis]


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


## A Sharps man (G10): the baked Winchester comes out of BOTH poses (the hands stay) and Rich's Sharps goes in along the same line, butt
## on the Winchester's butt plate, so the longer barrel reaches past where the lever gun's ended. Each Sharps is a child of its pose's
## mesh, so it shows exactly when that pose does. Returns his muzzle in his own (folk) frame for the glint, or Vector3.INF when the
## Sharps is not in the pack (he then keeps the Winchester he was baked with).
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
			length = (WIN_MUZZLE_Z - WIN_BUTT_Z) * WIN_SCALE
		else:
			g.position = Vector3(0.0, 0.0, -SHARPS_BUTT_Z)          # his butt on the butt plate
			length = SHARPS_MUZZLE_Z - SHARPS_BUTT_Z
		wrap.add_child(g)
		if key == "draw" and folk.is_inside_tree() and wrap.is_inside_tree():
			muzzle_at = folk.to_local(wrap.to_global(Vector3(0.0, 0.0, length)))
	return muzzle_at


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


## M3 (FIX THE SHIT 7, founder 2026-12-18: "holding the rifles upside down"): the frame a long gun sits in, z along the barrel `d`
## (toward the muzzle), y up. Built from UP: x = UP x d, y = d x x, so y has a positive world-up part for any barrel short of vertical.
## The old frame took x = d x UP, which makes y = d x (d x UP) = -UP for a level barrel: every ridge gun was rolled 180 deg about its
## bore, scope and sights underneath (measured: gun +Y . up = -1.00 aimed, -0.90 at low ready). Both gun GLBs are +Y up (Sharps scope
## at +0.11 over the bore, the 1886's bore at +0.072 over its trigger guard). A roll about the bore: the muzzle point does not move.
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
