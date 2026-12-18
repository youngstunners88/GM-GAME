extends Node
## Hammer's men at the Auction grounds (founder "New Gangsters Replacement", 2026-12-16; replaces the F13 separate-gun grip test).
## The founder's three models carry the golden Thompson FUSED into their hands (tools/ep2_blender/build_tommy_gangsters.py). What can go
## wrong now is the skin: a gun or a hand that bends, stretches or comes apart while he breathes, turns his head and talks. Measured on
## REAL frames (run with --fixed-fps 30) from the posed skeleton and the mesh's own skin weights: every vertex in front of his body between
## belly and collar (both hands and the whole gun) is skinned by hand each frame, and its shape must stay rigid (pairwise distances).
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const FRONT := 0.19            # m in front of the body's centre line (the builder rides everything past 0.17 m on the chest)
const RIGID_MAX := 0.002       # the hands-and-gun shape may change by at most 2 mm at any frame
const SAMPLES := 64            # vertices sampled per man
const FRAMES := 300            # 10 s at 30 fps: Idle, then the Talk each arch man makes when he hails Lil Blunt

var failures: int = 0
var _road: AuctionRoadChamber
var _frame: int = 0
var _talked: Dictionary = {}
var _rig: Dictionary = {}      # guard name -> {mi, sk, verts: Array[[pos, bones, weights]], rest: PackedFloat32Array}
var _worst: Dictionary = {}    # guard name -> worst shape change (m)
var _frames_measured: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_TOMMY_GRIP")
	_road = ROAD.instantiate() as AuctionRoadChamber
	_road.handoff = {"road_mounted": true}
	add_child(_road)
	_road.set_physics_process(false)
	_road.bind_armory(Ep2ArmoryState.post_hideout())
	_road.setup(0, [], 0)
	_road.step(1.0 / 30.0)                          # the road builds its people on its first tick
	var men_ok: bool = _road.guards.size() == 3
	for g in _road.guards:
		men_ok = men_ok and (g as Ep2TownFolk).has_clips() and (g as Node).has_meta("hammer_man") \
			and (g as Node).find_child("GoldenThompson", true, false) == null and (g as Node).get_node_or_null("Plays") == null
	check("Hammer's three men in disguise, each rigged with clips, gun in hand (no loose gun, no IK hold)", men_ok,
		str(_road.guards.map(func(g): return g.name)))
	if failures > 0:
		_finish()
		return
	for g in _road.guards:
		var r: Dictionary = _sample(g as Ep2TownFolk)
		check("%s: %d hand-and-gun vertices found in front of him" % [g.name, (r.get("verts", []) as Array).size()], (r.get("verts", []) as Array).size() >= 24)
		_rig[str(g.name)] = r
	_road._player_pos = _road.at(AuctionRoadChamber.GATE_HALT_S - 2.0)   # M8: they speak once he is held at the arch


## The front-of-body vertices of his mesh, with their bones and weights (mesh space = the builder's metres; glTF +Z is his front).
func _sample(g: Ep2TownFolk) -> Dictionary:
	var mis: Array = g.model.find_children("*", "MeshInstance3D", true, false)
	if mis.is_empty():
		return {}
	var mi: MeshInstance3D = mis[0]
	var sk: Skeleton3D = mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if sk == null or mi.skin == null:
		return {}
	var a: Array = mi.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var wts: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / maxi(1, pos.size())
	var lo := INF
	var hi := -INF
	for p in pos:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var h: float = hi - lo
	var thigh_z := 0.0
	var n := 0
	for p in pos:
		if p.y - lo > 0.30 * h and p.y - lo < 0.45 * h:
			thigh_z += p.z
			n += 1
	thigh_z /= maxf(1.0, float(n))
	var picked: Array = []
	for i in pos.size():
		var p: Vector3 = pos[i]
		var z: float = (p.y - lo) / h
		if z > 0.52 and z < 0.80 and p.z - thigh_z > FRONT:
			picked.append(i)
	var verts: Array = []
	var step: int = maxi(1, picked.size() / SAMPLES)
	for k in range(0, picked.size(), step):
		var i: int = picked[k]
		verts.append([pos[i], bones.slice(i * per, i * per + per), wts.slice(i * per, i * per + per)])
	var r := {"mi": mi, "sk": sk, "verts": verts}
	r["rest"] = _shape(r)
	return r


## Skin each sampled vertex with this frame's posed skeleton; return all pairwise distances (the shape).
func _shape(r: Dictionary) -> PackedFloat32Array:
	var mi: MeshInstance3D = r["mi"]
	var sk: Skeleton3D = r["sk"]
	var skin: Skin = mi.skin
	var pts: PackedVector3Array = []
	for v in r["verts"]:
		var out := Vector3.ZERO
		var bs: PackedInt32Array = v[1]
		var ws: PackedFloat32Array = v[2]
		for j in bs.size():
			if ws[j] <= 0.0:
				continue
			var bi: int = sk.find_bone(skin.get_bind_name(bs[j])) if skin.get_bind_name(bs[j]) != &"" else skin.get_bind_bone(bs[j])
			out += ws[j] * ((sk.get_bone_global_pose(bi) * skin.get_bind_pose(bs[j])) * (v[0] as Vector3))
		pts.append(out)
	var d: PackedFloat32Array = []
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			d.append(pts[i].distance_to(pts[j]))
	return d


func _process(_delta: float) -> void:
	if _road == null or failures > 0:
		return
	_frame += 1
	_road._player_pos = _road.at(AuctionRoadChamber.GATE_HALT_S - 2.0 + minf(_frame, 240) * 0.08)
	_road.step(1.0 / 30.0)
	for g in _road.guards:
		var ap: AnimationPlayer = (g as Ep2TownFolk).anim_player()
		if ap != null and "talk" in str(ap.current_animation).to_lower():
			_talked[g.name] = true
	if _frame > 3:
		for name in _rig:
			var r: Dictionary = _rig[name]
			var now: PackedFloat32Array = _shape(r)
			var rest: PackedFloat32Array = r["rest"]
			var worst: float = float(_worst.get(name, 0.0))
			for i in mini(now.size(), rest.size()):
				worst = maxf(worst, absf(now[i] - rest[i]))
			_worst[name] = worst
		_frames_measured += 1
	if _frame >= FRAMES:
		_finish()


func _finish() -> void:
	if _frames_measured > 0:
		var rows: PackedStringArray = []
		var worst: float = 0.0
		for k in _worst:
			rows.append("%s %.1f mm" % [k, float(_worst[k]) * 1000.0])
			worst = maxf(worst, float(_worst[k]))
		check("both arch men turn and hail him with the Talk gesture inside the window", _talked.has(&"GateGuardChris") and _talked.has(&"GateGuardWyatt"), str(_talked.keys()))
		check("hands and gun stay rigid through Idle and Talk (%d frames, worst shape change): %s" % [_frames_measured, ", ".join(rows)], worst <= RIGID_MAX)
	print("EP2_TOMMY_GRIP: %s (%d failures)" % ["ALL PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)
