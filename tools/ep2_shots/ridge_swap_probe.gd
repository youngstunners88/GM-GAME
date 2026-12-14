extends Node
## RIDGE SWAP PROBE (founder 2026-12-10 "glitching into reality"): the ridge_swap_film walk headless, frame by frame around the lake ->
## ridge swap: the eye against a landmark that is the same node on both sides, the held gun in the camera's frame and its clocks, and
## every drawn thing near the eye - what changes on the swap frame and nothing else.
##   godot --headless --path . res://tools/ep2_shots/ridge_swap_probe.tscn
const DT := 1.0 / 60.0
const STEER_RATE := 0.03
const LAKE_GOAL := Vector3(-4.0, 0, 70)       # where the bot walks to up the shore path (lake axes)
var _past_lake_goal := false
const POP_RATIO := 2.5        # the swap frame's change may not exceed 2.5x the median walk-frame change around it
const POP_ABS := 0.03         # ... and never more than 0.03 mean |delta| (a camera cut is ~0.15+)
var out := ".farm/ridge-swap"
var engine_mode := false     # engine=1: the last 0.6 m and the swap run on the engine's own physics ticks, as in the game
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frame(root: Ep2SessionRoot, c: Ep2Interlude) -> void:
	c.step(DT)
	var a: Node = root.get_active()
	var waiting: bool = a.has_method("is_waiting_for_handoff") and bool(a.call("is_waiting_for_handoff"))
	if root._pb_settle > 0.0 and not waiting:
		root._pb_settle -= DT
	else:
		root._drive_prebuild(Ep2SessionRoot.PREBUILD_MS_WAITING if waiting else Ep2SessionRoot.PREBUILD_MS)
	root.drive_previews()




func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a == "engine=1":
			engine_mode = true
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	var root: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(root)
	root.set_process(false)
	var st := Ep2ArmoryState.post_hideout()
	st.river_gear = true
	st.sniper_owned = true
	st.sniper_rounds = 40
	root.armory = st
	var lake: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	root.add_child(lake)
	root._active = lake
	root._mode = Ep2SessionRoot.Mode.CHAMBER
	root._chain_id = "logans_lake"
	root._chamber_segment = 0
	root._wire_chamber(lake)
	lake.setup(0, [], 0)
	lake.set_physics_process(false)
	lake.chamber_cleared.connect(root._on_chamber_cleared, CONNECT_ONE_SHOT)
	for i in 30:
		_frame(root, lake)
	lake._player_pos = LogansLakeChamber.LOGAN_MARK + Vector3(-1.5, 0, 0)
	lake.start_rig()
	for i in 60 * 40:
		_frame(root, lake)
		if lake.get_beat() == LogansLakeChamber.Beat.STAGE:
			break
	check("the ridge is built behind the lake before the walk", root.is_prebuilt("river_cover"))
	lake._player_pos = LogansLakeChamber.STAGING_MARK + Vector3(-1.5, 0, 0)
	_frame(root, lake)
	lake._look_yaw = PI * 0.5
	lake.start_rig()
	lake.set_move_input(Vector2(0, 1))                  # he leans in and shoves it down the slipway himself (H11)
	for i in int(12.0 / DT):
		_frame(root, lake)
		if lake.push_state() != LogansLakeChamber.Push.STEP_IN and not lake.pushing():
			lake.set_move_input(Vector2.ZERO)
		if lake.staging_complete():
			break
	# the walk, headless: what changes in the camera's own frame on the swap frame
	var ridge: RiverCoverChamber = null
	var swap_f := -1
	var rows: Array = []
	for f in 60 * 60:
		var ch: Ep2Interlude = root.get_active() as Ep2Interlude
		if engine_mode and ch is LogansLakeChamber and ch.get_player_position().z > LogansLakeChamber.WALK_ON_Z - 0.6:
			await _engine_walk(root, ch)
			return
		if ch is RiverCoverChamber and ridge == null:
			ridge = ch
			ridge.set_physics_process(false)
		var p: Vector3 = ch.get_player_position()
		var goal: Vector3 = LAKE_GOAL if ridge == null else LAKE_GOAL + RiverCoverChamber.LAKE_OFFSET
		var want: float = atan2(goal.x - p.x, goal.z - p.z)
		ch._look_yaw = ch._look_yaw + clampf(wrapf(want - ch._look_yaw, -PI, PI), -STEER_RATE, STEER_RATE)
		ch.set_move_input(Vector2(0, 1))
		_frame(root, ch)
		await get_tree().process_frame
		var now: Ep2Interlude = root.get_active() as Ep2Interlude
		if now != ch:
			swap_f = f
			# the new room is stepped by this loop from now on: its own physics ticks during the slow render of this frame moved him on
			# three steps (17 cm) before the first ridge frame was drawn - a jump the game never has (measured 2026-12-10)
			now.set_physics_process(false)
		rows.append(_probe(now, f))
		if swap_f >= 0 and f - swap_f >= 3:
			break
	if swap_f < 0:
		print("RIDGE_SWAP_PROBE: no swap")
		get_tree().quit(1)
		return
	for r in rows.slice(maxi(0, rows.size() - 7)):
		print(r.line)
	# near things: in the camera's frame, the last lake frame vs the first ridge frame
	var before: Dictionary = rows[rows.size() - 5].near
	var after: Dictionary = rows[rows.size() - 4].near
	var gone := 0
	for k in before:
		if not after.has(k):
			gone += 1
			if gone <= 25: print("  GONE  ", k, " ", before[k])
	var came := 0
	for k in after:
		if not before.has(k):
			came += 1
			if came <= 25: print("  CAME  ", k, " ", after[k])
	print("RIDGE_SWAP_PROBE: swap frame %d, near things gone %d, came %d (of %d / %d)" % [swap_f, gone, came, before.size(), after.size()])
	get_tree().quit(0)


## One frame: the room, the eye, a landmark in the camera's frame (the lake's own visuals, the same node on both sides of the swap), the
## held gun in the camera's frame, the viewmodel's clocks, and every drawn thing within NEAR_M of the eye keyed by where it stands in the
## camera's frame (5 cm cells) - a thing in one frame's list and not the next one's popped.
const NEAR_M := 5.0
func _probe(c: Ep2Interlude, f: int) -> Dictionary:
	var cam: Camera3D = c.get_camera()
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var lv: Node3D = null
	if c is LogansLakeChamber:
		lv = c.get("_visuals")
	else:
		lv = c.get("_lake_visuals")
	var lm: Vector3 = inv * lv.global_position if lv != null else Vector3.INF
	var vm = c.get("_vm")
	var vmt: String = "-"
	if vm != null:
		var rifle: Node3D = vm.get("rifle") if vm.get("rifle") != null else null
		var g: Node3D = rifle if rifle != null else vm
		var rel: Transform3D = inv * g.global_transform
		vmt = "gun (%.3f %.3f %.3f) rot %s anim_t %.2f low %.2f lag %s" % [rel.origin.x, rel.origin.y, rel.origin.z, str(rel.basis.get_euler()), float(vm.get("_anim_t")), float(vm.get("_vm_low")), str(vm.get("_vm_lag"))]
	var near: Dictionary = {}
	for n in c.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n
		if not gi.is_visible_in_tree():
			continue
		if gi is MultiMeshInstance3D:
			var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh
			if mm == null: continue
			for i in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				var xf: Transform3D = gi.global_transform * mm.get_instance_transform(i)
				if xf.basis.get_scale().length() < 1e-4: continue
				var q: Vector3 = inv * xf.origin
				if q.length() < NEAR_M and q.z < 0.5:
					near["%s#%d" % [gi.name, i]] = "%.2f %.2f %.2f" % [q.x, q.y, q.z]
		elif gi is MeshInstance3D or gi is CSGShape3D:
			var ab: AABB = gi.get_aabb()
			var centre: Vector3 = gi.global_transform * ab.get_center()
			var q2: Vector3 = inv * centre
			if q2.length() < NEAR_M and q2.z < 0.5 and ab.size.length() < 8.0:
				near[str(gi.name)] = "%.2f %.2f %.2f size %.1f" % [q2.x, q2.y, q2.z, ab.size.length()]
	var vp: Viewport = cam.get_viewport()
	var cams: String = ""
	for cc in c.find_children("*", "Camera3D", true, false):
		cams += " %s fov %.2f cur %s" % [cc.name, (cc as Camera3D).fov, str((cc as Camera3D).current)]
	var pp: Vector3 = c.get_player_position()
	var body: String = "body %s eye-body (%.3f %.3f %.3f) eye_h %.3f" % [str(pp), cam.global_position.x - pp.x, cam.global_position.y - pp.y, cam.global_position.z - pp.z, float(c.get("eye_height"))]
	var sun: DirectionalLight3D = c.get("_sun")
	var suns: String = "sun e %.3f maxd %.1f" % [sun.light_energy, sun.directional_shadow_max_distance] if sun != null else "no sun"
	var envn: WorldEnvironment = c.get("_env_node")
	var envs: String = "env %d" % envn.environment.get_instance_id() if envn != null and envn.environment != null else "no env"
	var line := "f %d %s eye %s landmark-in-camera (%.3f %.3f %.3f) | %s | near %d | fov %.2f%s | %s | %s %s | pitch %.4f yaw %.4f" % [f, c.name, str(cam.global_position), lm.x, lm.y, lm.z, vmt, near.size(), cam.fov, cams, body, suns, envs, float(c.get("_look_pitch")), float(c.get("_look_yaw"))]
	return {"line": line, "near": near}


## engine=1: hand the walk to the engine for the hand-over - the session root and the rooms tick on their own physics/process frames,
## only the stick is held here. Each physics tick records where he is (in lake axes) so a doubled or missing step on the swap shows.
func _engine_walk(root: Ep2SessionRoot, lake: Ep2Interlude) -> void:
	root.set_process(true)
	lake.set_physics_process(true)
	var last := Vector3.INF
	var swap_t := -1
	var steps: Array = []
	for t in 240:
		var ch: Ep2Interlude = root.get_active() as Ep2Interlude
		ch.set_move_input(Vector2(0, 1))
		await get_tree().physics_frame
		var now: Ep2Interlude = root.get_active() as Ep2Interlude
		var p: Vector3 = now.get_player_position()
		if now is RiverCoverChamber:
			p -= RiverCoverChamber.LAKE_OFFSET
			if swap_t < 0:
				swap_t = t
		if last != Vector3.INF:
			var d: Vector3 = p - last
			steps.append(Vector2(d.x, d.z).length())
			print("tick %d %s pos (%.3f %.3f %.3f) step %.4f dy %.4f eye_h %.3f" % [t, now.name, p.x, p.y, p.z, Vector2(d.x, d.z).length(), d.y, float(now.eye_height)])
		last = p
		if swap_t >= 0 and t - swap_t >= 12:
			break
	print("ENGINE_WALK: swap tick %d" % swap_t)
	get_tree().quit(0)
