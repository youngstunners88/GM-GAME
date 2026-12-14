extends Node
## RIDGE SWAP FILM (founder 2026-12-10: "is the path going up to the ridge not just appearing randomly anymore, already in the scene
## without the scene glitching into reality?"). The REAL session plays Logan's Lake exactly as tests/ep2_cargo_hill_test does (Logan,
## his lines, [E] at the cargo, the launch shot), then only HOLDS FORWARD up the shore path, over the lake -> ridge swap and 30 m up
## the ridge, rendering EVERY frame through the player's own camera.
##
## Per frame it measures the 96x54 image change against the frame before (mean |delta| 0..1). A thing that pops into being, a ground
## that reshapes or a light that flips shows as one frame whose change stands far above its neighbours. The swap frame is compared to
## the median of the 30 walk frames around it.
## Writes to out=<dir>:
##   f_<frame>.jpg        every 2nd frame of the walk (for the film), and every frame within 12 of the swap
##   swap_last_lake.jpg / swap_first_ridge.jpg   the two frames either side of the hand-over
##   swap_diff_x8.jpg     |last lake - first ridge| x 8 (black = identical)
##   frames.csv           frame, room, walked m, change, eye
## and prints RIDGE_SWAP_FILM: ... with PASS/FAIL against the limits below.
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --path . \
##       res://tools/ep2_shots/ridge_swap_film.tscn -- out=<dir>
##   ffmpeg -framerate 30 -pattern_type glob -i '<dir>/f_*.jpg' -pix_fmt yuv420p <dir>/ridge_swap.mp4
const DT := 1.0 / 60.0
const STEER_RATE := 0.03
const LAKE_GOAL := Vector3(-4.0, 0, 70)       # where the bot walks to up the shore path (lake axes)
var _past_lake_goal := false
const POP_RATIO := 2.5        # the swap frame's change may not exceed 2.5x the median walk-frame change around it
const POP_ABS := 0.03         # ... and never more than 0.03 mean |delta| (a camera cut is ~0.15+)
var out := ".farm/ridge-swap"
var vp: SubViewport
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


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _small(img: Image) -> PackedFloat32Array:
	var s := img.duplicate() as Image
	s.resize(96, 54, Image.INTERPOLATE_BILINEAR)
	var a := PackedFloat32Array()
	a.resize(96 * 54 * 3)
	var i := 0
	for y in 54:
		for x in 96:
			var c := s.get_pixel(x, y)
			a[i] = c.r; a[i + 1] = c.g; a[i + 2] = c.b
			i += 3
	return a


func _delta(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	if a.is_empty() or b.is_empty():
		return 0.0
	var s := 0.0
	for i in a.size():
		s += absf(a[i] - b[i])
	return s / float(a.size())


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	await get_tree().process_frame
	var root: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	vp.add_child(root)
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
	# the walk, rendered
	var csv := FileAccess.open(out.path_join("frames.csv"), FileAccess.WRITE)
	csv.store_line("frame,room,walked_m,change,eye_x,eye_y,eye_z")
	var ridge: RiverCoverChamber = null
	var prev := PackedFloat32Array()
	var prev_img: Image = null
	var changes: Array[float] = []
	var rooms: Array[String] = []
	var swap_f := -1
	var walked := 0.0
	var last_lake_img: Image = null
	for f in 60 * 60:
		var ch: Ep2Interlude = root.get_active() as Ep2Interlude
		if ch is RiverCoverChamber and ridge == null:
			ridge = ch
			ridge.set_physics_process(false)
		var p: Vector3 = ch.get_player_position()
		var at: Vector3 = p if ridge != null else p + RiverCoverChamber.LAKE_OFFSET
		# one goal across the swap (the lake's, in the ridge's axes after it) until he reaches it: switching goals ON the swap frame made
		# the bot turn from that frame on and the film read the turn as a seam (14 px a frame from 823, measured 2026-12-10)
		var goal: Vector3 = LAKE_GOAL if ridge == null else LAKE_GOAL + RiverCoverChamber.LAKE_OFFSET
		if ridge != null and (_past_lake_goal or Vector2(goal.x - p.x, goal.z - p.z).length() < 2.0):
			_past_lake_goal = true
			goal = (ridge.ridge_nearest(p)[0] as Vector3) + Vector3(0, 0, 6)
		var want: float = atan2(goal.x - p.x, goal.z - p.z)
		ch._look_yaw = ch._look_yaw + clampf(wrapf(want - ch._look_yaw, -PI, PI), -STEER_RATE, STEER_RATE)
		ch.set_move_input(Vector2(0, 1))
		_frame(root, ch)
		var now: Ep2Interlude = root.get_active() as Ep2Interlude
		if now != ch:
			swap_f = f
			# the new room is stepped by this loop from now on: its own physics ticks during the slow render of this frame moved him on
			# three steps (17 cm) before the first ridge frame was drawn - a jump the game never has (measured 2026-12-10)
			now.set_physics_process(false)
		var p2: Vector3 = now.get_player_position()
		var at2: Vector3 = p2 if now is RiverCoverChamber else p2 + RiverCoverChamber.LAKE_OFFSET
		walked += Vector2(at2.x - at.x, at2.z - at.z).length()
		var img: Image = await _grab()
		var sm := _small(img)
		var d := _delta(prev, sm)
		prev = sm
		changes.append(d)
		rooms.append(now.name)
		var eye: Vector3 = now.get_camera().global_position
		csv.store_line("%d,%s,%.2f,%.5f,%.2f,%.2f,%.2f" % [f, now.name, walked, d, eye.x, eye.y, eye.z])
		if swap_f == f:
			if prev_img != null:
				prev_img.save_jpg(out.path_join("swap_last_lake.jpg"), 0.92)
			img.save_jpg(out.path_join("swap_first_ridge.jpg"), 0.92)
			if prev_img != null:
				var dimg := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8)
				for y in range(0, img.get_height()):
					for x in range(0, img.get_width()):
						var a: Color = img.get_pixel(x, y)
						var b: Color = prev_img.get_pixel(x, y)
						dimg.set_pixel(x, y, Color(minf(absf(a.r - b.r) * 8.0, 1.0), minf(absf(a.g - b.g) * 8.0, 1.0), minf(absf(a.b - b.b) * 8.0, 1.0)))
				dimg.save_jpg(out.path_join("swap_diff_x8.jpg"), 0.9)
		var near_swap: bool = swap_f >= 0 and f - swap_f <= 12
		if f % 2 == 0 or near_swap or (swap_f < 0 and true and f % 2 == 0):
			img.save_jpg(out.path_join("f_%05d.jpg" % f), 0.85)
		prev_img = img
		if ridge != null and ridge.ridge_s(p2) > ridge.ridge_s(RiverCoverChamber.SPAWN) + 30.0:
			break
	csv.close()
	check("the lake hands over to the ridge while he walks", swap_f >= 0, "frame %d" % swap_f)
	if swap_f >= 0:
		var around: Array[float] = []
		for k in range(maxi(1, swap_f - 15), mini(changes.size(), swap_f + 16)):
			if k != swap_f:
				around.append(changes[k])
		around.sort()
		var med: float = around[around.size() / 2] if not around.is_empty() else 0.0
		var sc: float = changes[swap_f]
		var worst := 0.0
		var worst_f := -1
		for k in range(1, changes.size()):
			if changes[k] > worst:
				worst = changes[k]
				worst_f = k
		print("  swap frame %d: change %.4f, median of the 30 walk frames around it %.4f (ratio %.2f). Worst change of the whole walk %.4f at frame %d (%s), walked %.1f m, %d frames" % [
			swap_f, sc, med, sc / maxf(med, 1e-6), worst, worst_f, rooms[worst_f] if worst_f >= 0 else "", walked, changes.size()])
		check("nothing pops at the swap (change %.4f <= %.1fx the walk's %.4f)" % [sc, POP_RATIO, med], sc <= maxf(med * POP_RATIO, 0.004))
		check("the swap frame is no cut (change %.4f <= %.2f)" % [sc, POP_ABS], sc <= POP_ABS)
		check("no frame of the whole walk jumps (worst %.4f <= %.2f, frame %d)" % [worst, POP_ABS, worst_f], worst <= POP_ABS)
	print("RIDGE_SWAP_FILM: %s (%d failures)" % ["ALL PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)
