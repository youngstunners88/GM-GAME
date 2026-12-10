extends Node
## RICH HOLDS THE SHARPS IN FRONT OF HIM (founder 2026-12-10: "does Rich hold the rifle correctly in front of him"). The REAL Armory intro
## (run with --fixed-fps 30) from three cameras drawn on the same frame - FRONT (face on, where he presents it), Lil Blunt's EYE at the
## counter, and his SIDE - every 0.25 s of the case stages (reach, talk, put-back). On every drawn skeleton pass (skeleton_updated, the
## pose the player sees) it measures:
##   - each wrist to its measured contact on the rifle (Ep2ArmoryPose.wrist_on_rifle), in cm, while that hand is meant to be on it;
##   - where the rifle is in Rich's own frame (cm in front of his chest, height) and where the muzzle points (degrees off Lil Blunt).
## Writes <out>/<stage>_<ms>_{front,eye,side}.jpg and <out>/hold.csv, prints RICH_SHARPS_HOLD: lines.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/rich_sharps_hold_views.tscn -- out=<dir>
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const EVERY_S := 0.25
var _out := ".farm/rich-sharps-hold"
var _vps: Dictionary = {}
var _cams: Dictionary = {}
var _rows: Array = []
var _sk: Skeleton3D = null
var _c: GoldTownChamber = null
var _rich: Ep2TownFolk = null
var _intro: Ep2ArmoryIntro = null
var _player: Vector3 = Vector3.ZERO
var _last: Dictionary = {}
var _at: Array = []                    # at=STAGE:t,STAGE:t... : shots only at these moments (e.g. at=4:2.0,3:3.4), for a quick look
var _talk_s := INF                     # talk_s=N: shots of only the first N s of the 22 s talk (it holds still; the frames are slow)
var _shots := true                     # shots=0: numbers only (run --headless; the frames cost seconds each in software)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a == "shots=0": _shots = false
		if a.begins_with("talk_s="): _talk_s = float(a.substr(7))
		if a.begins_with("at="):
			for pair in a.substr(3).split(","): _at.append([int(pair.get_slice(":", 0)), float(pair.get_slice(":", 1))])
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(320, 180)
	_c = TOWN.instantiate()
	add_child(_c)
	_c.setup(0, [], 0)
	await get_tree().process_frame
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	_c._player_pos = counter
	_player = counter
	for v in ["front", "eye", "side"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(720, 720) if v != "eye" else Vector2i(960, 540)
		vp.world_3d = get_viewport().world_3d
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 40.0 if v != "eye" else 50.0
		vp.add_child(cam)
		cam.current = true
		_vps[v] = vp
		_cams[v] = cam
	_c._advance_to(GoldTownChamber.Beat.ARMORY)
	_intro = _c.get_intro()
	_rich = _c.get_rich()
	_sk = _rich.model.find_children("*", "Skeleton3D", true, false)[0]
	_sk.skeleton_updated.connect(_measure)
	var S := Ep2ArmoryIntro.Stage
	var next_shot := 0.0
	var last_stage := -1
	var saved := 0
	for f in 30 * 120:
		await get_tree().process_frame
		if _intro == null or _intro.is_done() or _intro.stage == S.GATLING_WALK:
			break
		var st: int = _intro.stage
		if st not in [S.SHARPS_SETDOWN, S.SHARPS_REACH, S.SHARPS_TALK, S.SHARPS_BACK]:
			continue
		if st != last_stage:
			last_stage = st
			next_shot = 0.0
		_aim()
		if not _shots:
			continue
		if not _at.is_empty():
			var hit := false
			for w in _at:
				if int(w[0]) == st and absf(_intro.stage_time() - float(w[1])) < 0.017: hit = true
			if not hit:
				continue
		elif _intro.stage_time() + 1e-4 < next_shot:
			continue
		if st == S.SHARPS_TALK and _intro.stage_time() > _talk_s:
			continue
		next_shot += EVERY_S
		await RenderingServer.frame_post_draw
		var tag := "%d_%s_%04d" % [st, String(S.keys()[st]).to_lower(), int(round(_intro.stage_time() * 1000.0))]
		for v in _vps:
			(_vps[v] as SubViewport).get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, tag, v], 0.85)
		saved += 1
	_report(saved)


## Cameras placed off Rich where he stands now: FRONT on the line from him to Lil Blunt (the way he presents it), SIDE square to that.
func _aim() -> void:
	var r: Vector3 = _rich.global_position
	var to_p: Vector3 = Vector3(_player.x - r.x, 0, _player.z - r.z).normalized()
	var chest: Vector3 = r + Vector3.UP * 1.15
	var side: Vector3 = to_p.cross(Vector3.UP).normalized()
	(_cams["front"] as Camera3D).global_position = chest + to_p * 1.9 + Vector3.UP * 0.15
	(_cams["side"] as Camera3D).global_position = chest + side * 1.6 + Vector3.UP * 0.1
	(_cams["eye"] as Camera3D).global_position = _player + Vector3.UP * 1.0
	for v in _cams:
		(_cams[v] as Camera3D).look_at(chest)


func _rifle() -> Node3D:
	var held: Node3D = _rich.held_prop("Sharps")
	if held != null:
		return held
	var cs = _c.get("_case")
	return cs.rifle if cs != null else null


## The drawn pose (skeleton_updated: every modifier, the IK included, has run).
func _measure() -> void:
	if _intro == null:
		return
	var S := Ep2ArmoryIntro.Stage
	var st: int = _intro.stage
	if st not in [S.SHARPS_REACH, S.SHARPS_TALK, S.SHARPS_BACK]:
		return
	var gun: Node3D = _rifle()
	if gun == null:
		return
	var t: float = _intro.stage_time()
	# the held rifle from its bone's drawn pose (as tests/ep2_rich_grip_test), not gun.global_transform: its BoneAttachment3D may update
	# after this handler on the same pass, which read one stale frame at the hand-over
	var gx: Transform3D = gun.global_transform
	if gun.get_parent() is BoneAttachment3D:
		var att: BoneAttachment3D = gun.get_parent()
		gx = _sk.global_transform * _sk.get_bone_global_pose(_sk.find_bone(att.bone_name)) * gun.transform
	var row := {"stage": String(S.keys()[st]), "t": t, "held": _rich.held_prop("Sharps") != null}
	for side in ["Left", "Right"]:
		var wrist: Vector3 = _sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, side + "Hand")).origin
		row[side] = wrist.distance_to(gx * POSE.wrist_on_rifle(side)) * 100.0
	var r: Vector3 = _rich.global_position
	var to_p: Vector3 = Vector3(_player.x - r.x, 0, _player.z - r.z).normalized()
	var mid: Vector3 = gx * ((POSE.wrist_on_rifle("Left") + POSE.wrist_on_rifle("Right")) * 0.5)
	row["front_cm"] = (mid - r).dot(to_p) * 100.0
	row["height_cm"] = (mid.y - r.y) * 100.0
	var muzzle: Vector3 = gx.basis.z.normalized()
	var at_player: Vector3 = (_player + Vector3.UP * 1.0 - mid).normalized()
	row["muzzle_off_player_deg"] = rad_to_deg(muzzle.angle_to(at_player))
	var ap: AnimationPlayer = _rich.anim_player()
	row["anim"] = "%s@%.2f" % [ap.current_animation, ap.current_animation_position] if ap != null else "-"
	row["elev_deg"] = rad_to_deg(asin(clampf(muzzle.y, -1.0, 1.0)))     # 0 = level, 90 = standing straight up
	var head: Vector3 = _sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, "Head")).origin
	row["scope_to_head_cm"] = (gx * Vector3(0, 0.07, 0.0)).distance_to(head) * 100.0
	# the whole barrel, grip to muzzle, to his FACE (a little up and out from the head bone): a barrel swept up past his face read as
	# the scope "near the grip" being far from it (founder 2026-12-10)
	var face: Vector3 = head + Vector3.UP * 0.09 * _sk.global_basis.get_scale().y + _rich.global_basis.z.normalized() * 0.08
	var g0: Vector3 = gx.origin
	var g1: Vector3 = gx * (gun.get_node("Muzzle") as Node3D).position if gun.has_node("Muzzle") else gx * Vector3(0, 0, 1.2)
	var seg: Vector3 = g1 - g0
	var u: float = clampf((face - g0).dot(seg) / maxf(seg.length_squared(), 1e-6), 0.0, 1.0)
	row["barrel_to_face_cm"] = (g0 + seg * u).distance_to(face) * 100.0
	# THE RIFLE NEVER PASSES THROUGH THE GLASS (founder 2026-11-07 "not tacky": the old glass box let the rifle through a closed case):
	# deepest any point of the rifle's mesh lies inside the case's four glass walls or its lid, in cm (0 = clear)
	row["glass_cm"] = _glass_depth(gun, gx)
	row["head_lid_cm"] = _head_lid()
	row["head_at"] = _head_at()
	row["headmesh_lid_cm"] = _headmesh_lid()
	row["hand_edge_cm"] = _hand_edge()
	row["pane"] = _glass_pane
	row["lowest_cm"] = _lowest(gun, gx)
	row["grip_b"] = _rows_grip
	# the rifle's muzzle axis and up axis, Rich's facing and the player, in the building frame (the case's own frame)
	row["dbg"] = "-"
	if _c.get("_case") != null:
		var tb: Basis = (_c.get("_case")._xf as Transform3D).basis.inverse()
		var mz: Vector3 = (tb * gx.basis.z).normalized()
		var my: Vector3 = (tb * gx.basis.y).normalized()
		var rf: Vector3 = (tb * _rich.global_basis.z).normalized()
		var pb: Vector3 = (_c.get("_case")._xf as Transform3D).affine_inverse() * _player
		var rb: Vector3 = (_c.get("_case")._xf as Transform3D).affine_inverse() * _rich.global_position
		row["dbg"] = "mz %.2f %.2f %.2f|my %.2f %.2f %.2f|rf %.2f %.2f|rich %.2f %.2f|pl %.2f %.2f" % [mz.x, mz.y, mz.z, my.x, my.y, my.z, rf.x, rf.z, rb.x, rb.z, pb.x, pb.z]
	# while his hand works the lid, its wrist to the pull (the lid's pull must stay in his hand: a pull that rose past his reach locked his
	# arm straight in one frame, 2026-12-10)
	row["pull_cm"] = -1.0
	var cs = _c.get("_case")
	if cs != null and _pull_stage(st, t):
		row["pull_cm"] = (_sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, "RightHand")).origin).distance_to(cs._pull_wrist(cs.lid_angle)) * 100.0
	_rows.append(row)


## The stage moments his right hand is on the lid's pull (Ep2SharpsCase.OUT / BACK).
func _pull_stage(st: int, t: float) -> bool:
	var S := Ep2ArmoryIntro.Stage
	if st == S.SHARPS_REACH:
		return t >= Ep2SharpsCase.OUT["to_pull"] - 0.02 and t <= Ep2SharpsCase.OUT["lid"]
	if st == S.SHARPS_BACK:
		return t >= Ep2SharpsCase.BACK["to_pull"] and t <= Ep2SharpsCase.BACK["lid"] + 0.02
	return false


var _dbg_done: Dictionary = {}
var _glass_pane: String = "-"
var _gun_pts: Dictionary = {}           # gun instance id -> its mesh points in the gun's own frame (a sample, at most ~800)


## How far the rifle is THROUGH the case glass, in cm (0 = clear): for each pane, the rifle's points within the pane's extent on both sides
## of it (a rifle across a pane below its top edge is through it) - the smaller of the two reaches past the pane is how far it is through -
## or a point inside the pane itself. Walls in the building frame (tools/ep2_blender/build_armory2.py), the lid as posed.
## How near his head comes to the glass lid, cm (0 = in it): the head bone and his hat's crown (15 cm up the head) against the lid's
## slab, wherever the lid stands. Bent into the case for the grip, his hat passes under the open lid's near edge.
func _head_lid() -> float:
	var cs = _c.get("_case")
	if cs == null or _sk == null:
		return -1.0
	var top: float = float(cs._hinge.y)
	var cz: float = Ep2SharpsCase.CASE_CENTRE.z
	var to_b: Transform3D = (cs._xf as Transform3D).affine_inverse()
	var lid_inv: Transform3D = (Transform3D(Basis(Vector3(0, 0, 1), -float(cs.lid_angle)), cs._hinge) * Transform3D(Basis.IDENTITY, -cs._hinge)).affine_inverse()
	var lo := Vector3(2.35, top - 0.014, cz - 0.85)
	var hi := Vector3(2.85, top, cz + 0.85)
	var hx: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, "Head"))
	var crown: Vector3 = hx.origin + hx.basis.y.normalized() * 0.15
	var best: float = INF
	for w in [hx.origin, crown]:
		var l: Vector3 = lid_inv * (to_b * (w as Vector3))
		best = minf(best, (l - l.clamp(lo, hi)).length())
	return best * 100.0


## His head's and hat's real skin (the vertices the Head bone carries, Ep2SpatialFit.bone_local_points) against the lid slab, cm.
var _head_pts: PackedVector3Array = []
func _headmesh_lid() -> float:
	var cs = _c.get("_case")
	if cs == null or _sk == null:
		return -1.0
	var hb: int = SOLVE._find(_sk, "Head")
	if _head_pts.is_empty():
		var rich = _c.get_rich()
		_head_pts = Ep2SpatialFit.bone_local_points(rich.model, _sk.get_bone_name(hb), 0.5)
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var u: float = _sk.global_transform.basis.get_scale().y
		for q in _head_pts:
			lo = lo.min(q * u)
			hi = hi.max(q * u)
		print("HEAD_PTS %d points, head-bone frame metres: min %s max %s" % [_head_pts.size(), str(lo), str(hi)])
		# the hull's extreme points (head-bone frame, metres) toward 8 level directions at three heights' tilt, and straight up
		var dirs: Array = [Vector3.UP]
		for k in 8:
			var a: float = TAU * float(k) / 8.0
			for tilt in [-0.3, 0.0, 0.5]:
				dirs.append(Vector3(cos(a), tilt, sin(a)).normalized())
		var hull: String = ""
		for d in dirs:
			var best_p := Vector3.ZERO
			var best_d := -INF
			for q in _head_pts:
				var dd: float = (q * u).dot(d)
				if dd > best_d:
					best_d = dd
					best_p = q * u
			hull += "Vector3(%.3f, %.3f, %.3f), " % [best_p.x, best_p.y, best_p.z]
		print("HEAD_HULL ", hull)
	var top: float = float(cs._hinge.y)
	var cz: float = Ep2SharpsCase.CASE_CENTRE.z
	var to_b: Transform3D = (cs._xf as Transform3D).affine_inverse()
	var lid_inv: Transform3D = (Transform3D(Basis(Vector3(0, 0, 1), -float(cs.lid_angle)), cs._hinge) * Transform3D(Basis.IDENTITY, -cs._hinge)).affine_inverse()
	var lo2 := Vector3(2.35, top - 0.014, cz - 0.85)
	var hi2 := Vector3(2.85, top, cz + 0.85)
	var hx: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(hb)
	var best: float = INF
	var step: int = maxi(1, _head_pts.size() / 600)
	for i in range(0, _head_pts.size(), step):
		var l: Vector3 = lid_inv * (to_b * (hx * _head_pts[i]))
		best = minf(best, (l - l.clamp(lo2, hi2)).length())
	return best * 100.0


## His right hand's real skin (the hand bone's and every finger bone's vertices) against the lid's near edge (the pull's edge), cm: how
## far his fingers are from the edge he is lifting or drawing shut.
var _hand_pts: Dictionary = {}          # bone -> its skin points (bone frame)
func _hand_edge() -> float:
	var cs = _c.get("_case")
	if cs == null or _sk == null:
		return -1.0
	if _hand_pts.is_empty():
		var rich = _c.get_rich()
		for b in _sk.get_bone_count():
			var n: String = _sk.get_bone_name(b)
			if n.contains("RightHand"):
				var pts: PackedVector3Array = Ep2SpatialFit.bone_local_points(rich.model, n, 0.5)
				if not pts.is_empty():
					_hand_pts[b] = pts
	var hinge: Vector3 = cs._hinge
	var rot := Basis(Vector3(0, 0, 1), -float(cs.lid_angle))
	var e0: Vector3 = (cs._xf as Transform3D) * (hinge + rot * (Vector3(Ep2SharpsCase.LID_NEAR_X, hinge.y, Ep2SharpsCase.CASE_CENTRE.z - 0.85) - hinge))
	var e1: Vector3 = (cs._xf as Transform3D) * (hinge + rot * (Vector3(Ep2SharpsCase.LID_NEAR_X, hinge.y, Ep2SharpsCase.CASE_CENTRE.z + 0.85) - hinge))
	var best: float = INF
	for b in _hand_pts:
		var bx: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(b)
		var pts: PackedVector3Array = _hand_pts[b]
		var step: int = maxi(1, pts.size() / 200)
		for i in range(0, pts.size(), step):
			var w: Vector3 = bx * pts[i]
			var k: float = clampf((w - e0).dot(e1 - e0) / (e1 - e0).length_squared(), 0.0, 1.0)
			best = minf(best, w.distance_to(e0.lerp(e1, k)))
	return best * 100.0


## Where his head is in the case's frame (x toward the hinge, y up), how far his spine leans in, and the lid's angle: "x y lean lid".
func _head_at() -> String:
	var cs = _c.get("_case")
	if cs == null or _sk == null:
		return "-"
	var to_b: Transform3D = (cs._xf as Transform3D).affine_inverse()
	var hx: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, "Head"))
	var h: Vector3 = to_b * hx.origin
	var ik = (cs._ik as Dictionary).get("Right")
	var lean: float = float(ik.get("_lean_drawn")) if ik != null else -1.0
	return "%.3f %.3f %.3f %.3f" % [h.x, h.y, lean, float(cs.lid_angle)]


func _glass_depth(gun: Node3D, gx: Transform3D) -> float:
	var cs = _c.get("_case")
	if cs == null:
		return -1.0
	var id: int = gun.get_instance_id()
	if not _gun_pts.has(id):
		var pts: PackedVector3Array = []
		var inv: Transform3D = gun.global_transform.affine_inverse()
		for mi in gun.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (mi as MeshInstance3D).mesh
			if m == null: continue
			var rel: Transform3D = inv * (mi as MeshInstance3D).global_transform
			for si in m.get_surface_count():
				var vs: PackedVector3Array = m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				var step: int = maxi(1, vs.size() / 300)
				for i in range(0, vs.size(), step):
					pts.append(rel * vs[i])
		_gun_pts[id] = pts
	var top: float = float(cs._hinge.y)
	var cz: float = Ep2SharpsCase.CASE_CENTRE.z
	var to_b: Transform3D = (cs._xf as Transform3D).affine_inverse()
	var lid_inv: Transform3D = (Transform3D(Basis(Vector3(0, 0, 1), -float(cs.lid_angle)), cs._hinge) * Transform3D(Basis.IDENTITY, -cs._hinge)).affine_inverse()
	# panes: [axis, plane coordinate, half thickness, the two other axes' ranges]  (building frame; the lid in its own closed frame)
	var y0: float = 0.905
	var panes: Array = [
		[0, 2.6 - 0.244, 0.006, Vector2(y0, top), Vector2(cz - 0.85, cz + 0.85), false],
		[0, 2.6 + 0.244, 0.006, Vector2(y0, top), Vector2(cz - 0.85, cz + 0.85), false],
		[2, cz - 0.844, 0.006, Vector2(2.35, 2.85), Vector2(y0, top), false],
		[2, cz + 0.844, 0.006, Vector2(2.35, 2.85), Vector2(y0, top), false],
		[1, top - 0.007, 0.007, Vector2(2.35, 2.85), Vector2(cz - 0.85, cz + 0.85), true]]
	var deepest: float = 0.0
	_glass_pane = "-"
	var pts_b: PackedVector3Array = []
	var pts_l: PackedVector3Array = []
	for q in _gun_pts[id]:
		var b: Vector3 = to_b * (gx * q)
		pts_b.append(b)
		pts_l.append(lid_inv * b)
	if OS.get_environment("GLASS_DBG") != "" and not _dbg_done.has("bb"):
		_dbg_done["bb"] = true
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for b in pts_b:
			lo = lo.min(b)
			hi = hi.max(b)
		print("GLASS_DBG rifle in the building frame: %s .. %s, grip %s (lid %.3f rad)" % [str(lo), str(hi), str(to_b * gx.origin), float(cs.lid_angle)])
	for pi in panes.size():
		var pn: Array = panes[pi]
		var ax: int = pn[0]
		var lid: bool = pn[5]
		var pts: PackedVector3Array = pts_l if lid else pts_b
		var o1: int = [1, 0, 0][ax]
		var o2: int = [2, 2, 1][ax]
		var below: float = 0.0
		var above: float = 0.0
		for p in pts:
			var r1: Vector2 = pn[3]
			var r2: Vector2 = pn[4]
			if p[o1] < r1.x or p[o1] > r1.y or p[o2] < r2.x or p[o2] > r2.y:
				continue
			var d: float = p[ax] - float(pn[1])
			if absf(d) <= float(pn[2]):
				deepest = maxf(deepest, float(pn[2]) - absf(d) + 0.0001)
			if d < 0.0: below = maxf(below, -d - float(pn[2]))
			else: above = maxf(above, d - float(pn[2]))
		var through: float = minf(below, above)
		if through > 0.0:
			if through + 2.0 * float(pn[2]) > deepest:
				_glass_pane = ["near", "far", "end-", "end+", "lid"][pi]
			deepest = maxf(deepest, through + 2.0 * float(pn[2]))
			if OS.get_environment("GLASS_DBG") != "" and not _dbg_done.has(pi):
				_dbg_done[pi] = true
				print("GLASS_DBG pane %d (%s) through by %.1f cm, lid %.3f" % [pi, ["near wall", "far wall", "end -z", "end +z", "lid"][pi], through * 100.0, float(cs.lid_angle)])
	return deepest * 100.0


## The rifle's lowest point (building frame, cm) - and its grip there, "x;y;z" - for the lift over the glass.
func _lowest(gun: Node3D, gx: Transform3D) -> float:
	var cs = _c.get("_case")
	if cs == null or not _gun_pts.has(gun.get_instance_id()):
		return -1.0
	var to_b: Transform3D = (cs._xf as Transform3D).affine_inverse()
	var lo: float = INF
	for q in _gun_pts[gun.get_instance_id()]:
		lo = minf(lo, (to_b * (gx * q)).y)
	var g: Vector3 = to_b * gx.origin
	_rows_grip = "%.3f;%.3f;%.3f" % [g.x, g.y, g.z]
	return lo * 100.0


var _rows_grip: String = ""


static func _inside(p: Vector3, c: Vector3, h: Vector3) -> float:
	var d: Vector3 = (p - c).abs()
	if d.x > h.x or d.y > h.y or d.z > h.z:
		return 0.0
	return minf(h.x - d.x, minf(h.y - d.y, h.z - d.z)) + 0.0001


func _report(saved: int) -> void:
	var f := FileAccess.open(_out.path_join("hold.csv"), FileAccess.WRITE)
	f.store_line("stage,t,held,left_cm,right_cm,front_cm,height_cm,muzzle_off_player_deg,elev_deg,scope_to_head_cm,barrel_to_face_cm,anim,glass_cm,pull_cm,pane,lowest_cm,grip_b,dbg,head_lid_cm,head_at,headmesh_lid_cm,hand_edge_cm")
	var worst := {}
	for r in _rows:
		f.store_line("%s,%.3f,%s,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%s,%.1f,%.1f,%s,%.1f,%s,%s,%.1f,%s,%.1f,%.1f" % [r.stage, r.t, r.held, r.Left, r.Right, r.front_cm, r.height_cm, r.muzzle_off_player_deg, r.elev_deg, r.scope_to_head_cm, r.barrel_to_face_cm, r.anim, r.glass_cm, r.pull_cm, r.pane, r.lowest_cm, r.grip_b, r.dbg, r.get("head_lid_cm", -1.0), r.get("head_at", "-"), r.get("headmesh_lid_cm", -1.0), r.get("hand_edge_cm", -1.0)])
		var k: String = r.stage
		if not worst.has(k):
			worst[k] = {"n": 0, "Lmax_held": 0.0, "Rmax_held": 0.0, "front_min": 1e9, "front_max": -1e9, "muzzle_min": 999.0, "h_min": 1e9, "h_max": -1e9}
		var w: Dictionary = worst[k]
		w.n += 1
		if r.held:
			w.Lmax_held = maxf(w.Lmax_held, r.Left)
			w.Rmax_held = maxf(w.Rmax_held, r.Right)
			w.front_min = minf(w.front_min, r.front_cm)
			w.front_max = maxf(w.front_max, r.front_cm)
			w.h_min = minf(w.h_min, r.height_cm)
			w.h_max = maxf(w.h_max, r.height_cm)
		w.muzzle_min = minf(w.muzzle_min, r.muzzle_off_player_deg)
	f.close()
	for k in worst:
		var w: Dictionary = worst[k]
		print("RICH_SHARPS_HOLD %s: %d drawn frames; while in his hands: left wrist worst %.1f cm, right wrist worst %.1f cm off the contact, rifle %.0f..%.0f cm in front of him at %.0f..%.0f cm high; muzzle never nearer than %.0f deg to Lil Blunt" % [
			k, w.n, w.Lmax_held, w.Rmax_held, w.front_min, w.front_max, w.h_min, w.h_max, w.muzzle_min])
	print("RICH_SHARPS_HOLD: %d shots x3 -> %s" % [saved, _out])
	get_tree().quit(0 if saved > 5 else 1)
