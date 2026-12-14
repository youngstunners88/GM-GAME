extends Node
## FIX THE SHIT 4 J14 (founder 2026-12-14, "I told you not to put the fucking mountain in the road and if you do make it a tunnel"):
## the world a continuous run carries to the auction fork - the town (Dude's horse) hands on to the lake trail, which carries the town's
## own visuals (adopt_departure), and the auction road borrows the trail's world at the fork (adopt_trail). The AUCTION playtest preset
## builds the trail without the town, so the F9 tools never saw the town's desert mesas that stand out here.
## Real session (town -> trail), real renderer: a rider's-eye camera at the fork and along the auction branch (s = metres from the fork,
## along Ep2LakeRoad.FORK_YAW, the line the road room lays its road on), and a sweep of every desert mesa in that world against the
## branch's strip (centre +-4 m).
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --resolution 1200x600 --path . res://tools/ep2_shots/j14_mesa_road_shot.tscn -- out=.farm/j14/after
const DT := 1.0 / 30.0
const RIDER_EYE := 2.55                 # mounted eye over the road
var _out := ".farm/j14/shots"
var s: Ep2SessionRoot


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	get_viewport().disable_3d = true                     # software GL: no 3D draw until the captures
	GameManager.personal_armory = {}
	s = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.set_process(false)
	s.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
	s._enter_chamber()
	var town: Node = s.get_active()
	town._horse_bought = true
	town._advance_to(town.Beat.DONE)
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	if trail == null or trail._adopted_town == null:
		print("J14_SHOT no trail carrying the town")
		get_tree().quit(1)
		return
	for i in 30:
		await _step()
	var tv: Node3D = trail._adopted_town._visuals
	var mesas: Array = trail.find_children("Mesas", "MultiMeshInstance3D", true, false)
	print("J14_SHOT trail carries the town: true; mesas in the trail's world: ", mesas.size())
	# the auction branch in the TOWN's frame (Ep2GoldTown.town_frame_roads' third line), carried into the world by the town's visuals
	var f: Vector3 = Ep2LakeRoad.fork_point() + Ep2LakeRoad.ORIGIN
	var dir := Vector3(sin(Ep2LakeRoad.FORK_YAW), 0.0, cos(Ep2LakeRoad.FORK_YAW))
	var side := Vector3(dir.z, 0.0, -dir.x)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 4000.0
	trail.add_child(cam)
	cam.make_current()
	get_viewport().disable_3d = false
	for sv in [0.0, 40.0, 70.0, 95.0, 115.0, 135.0]:
		var at: Vector3 = tv.global_transform * (f + dir * sv)
		at.y = (tv.global_transform * f).y + RIDER_EYE
		var ahead: Vector3 = tv.global_transform.basis * dir
		cam.global_transform = Transform3D(Basis.looking_at(ahead.normalized(), Vector3.UP), at)
		for i in 6:
			await _step()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/road_s%03d.png" % [_out, int(sv)])
	# the branch's strip, every 2 m from the fork to past the porch, against every Mesas instance in that world (real instance
	# transforms: this runs with a renderer, not --headless)
	var hits := 0
	for mmi in mesas:
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		var box: AABB = mm.mesh.get_aabb()
		for i in mm.instance_count:
			var xf: Transform3D = (mmi as Node3D).global_transform * mm.get_instance_transform(i)
			var inv: Transform3D = xf.affine_inverse()
			var first := -1.0
			var last := -1.0
			var sv := 0.0
			while sv <= AuctionRoadChamber.PORCH_S:
				for d in [-4.0, 0.0, 4.0]:
					var p: Vector3 = tv.global_transform * (f + dir * sv + side * d + Vector3(0, 1.0, 0))
					if box.has_point(inv * p):
						if first < 0.0: first = sv
						last = sv
				sv += 2.0
			if first >= 0.0:
				hits += 1
				print("J14_MESA_ON_ROAD %s #%d at %s: the road runs into it from s %.0f to %.0f m" % [trail.get_path_to(mmi), i, xf.origin.round(), first, last])
	print("J14_SHOT mesas on the road: ", hits)
	get_tree().quit()


func _step() -> void:
	var a: Node = s.get_active()
	if a != null: a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame
