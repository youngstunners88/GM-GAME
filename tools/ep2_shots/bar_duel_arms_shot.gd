extends Node
## B7 (founder 2026-11-29: "I want the bartender to be able to move his arms and I want the man Lil Blunt stands off to also be able
## to move his arms better"): the barman's and the stranger's arms, frame by frame, from where Lil Blunt sees them.
##   tag=after  - this build: the barman wipes / leans / pours / slides the glass; the rigged stranger hovers, grips, aims, recoils, falls
##   tag=before - the same scene as master had it: the barman at his old spot holding his one Idle, the glass popped onto the bar; the
##                stranger as the two-mesh cowboy.glb (Idle mesh, then the Draw mesh with the gun glided to the fist)
##   xvfb-run -a godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/bar_duel_arms_shot.tscn -- out=<dir> tag=<before|after>
var _out := ".farm/bar_duel_arms"
var _tag := "after"


func _save(name: String) -> void:
	for j in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _tag, name])


## A second, closer look at what the far frame shows (the arms against the body), then the camera goes back.
func _close(cam: Camera3D, at: Vector3, from: Vector3, name: String) -> void:
	var keep: Transform3D = cam.global_transform
	cam.global_position = from
	cam.look_at(at)
	await _save(name)
	cam.global_transform = keep


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("tag="): _tag = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(960, 540)
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 48.0
	add_child(cam)
	cam.make_current()
	var before: bool = _tag == "before"
	# ---- the bar, from Lil Blunt's place at it
	var bt: Ep2TownFolk = town.get_bartender()
	var bm = town.get_barman()
	var ap: AnimationPlayer = bt.anim_player()
	if before:
		town.set("_barman", null)
		bm.rag.visible = false
		bm.bottle.visible = false
		bt.position = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.8, 0.0, -10.0))
		bt.hold_clip("Idle")
	var eye: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.2, 1.35, -7.25))
	cam.global_position = eye
	cam.look_at(bt.global_position + Vector3(0.0, 1.2, 0.0) + (eye - bt.global_position).normalized() * 0.4 * Vector3(1, 0, 1))
	var glass: Node3D = town._glass
	var target: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.6, 1.2, -8.7))
	if before:
		glass.visible = true
		glass.position = target
		for i in 10:
			ap.advance(1.0 / 30.0)
		await _save("bar_1")
		for i in 30:
			ap.advance(1.0 / 30.0)
		await _save("bar_2")
		await _save("bar_3")
		await _save("bar_4")
	else:
		bt.hold_clip("Wipe")
		bm.rag.visible = true
		ap.seek(1.0, true)
		await _save("bar_1")
		bt.hold_clip("Lean")
		bm.rag.visible = false
		ap.seek(1.0, true)
		await _save("bar_2")
		await _close(cam, bt.global_position + Vector3(0, 1.2, 0), bt.global_transform * Vector3(-0.35, 1.75, 1.6), "bar_2c")
		glass.visible = false
		bm.serve(glass, target)
		var t: float = 0.0
		var shot3: bool = false
		while bm.is_serving() and t < 8.0:
			bm.step(1.0 / 30.0)
			t += 1.0 / 30.0
			if not shot3 and bm._phase == "pour" and bm._t >= 1.75:
				shot3 = true
				await _save("bar_3")
				await _close(cam, bt.global_position + Vector3(0, 1.25, 0), bt.global_transform * Vector3(0.35, 1.75, 1.6), "bar_3c")
			await get_tree().process_frame
			if bm._phase == "slide" and bm._t >= 0.3 and bm._t < 0.34:
				await _save("bar_4")
	# ---- (after) the barman from where a customer can stand along the bar, eye height 1.55: the arm/flank/thigh bridges dropped by
	# Ep2BarmanArms._cut_webs must not show as holes at his sides or under his arms, at rest or with an arm up
	if not before:
		var spots: Array = [Vector3(-3.0, 1.55, -7.9), Vector3(1.2, 1.55, -7.9), Vector3(-0.8, 1.55, -8.1)]
		for clip in ["Lean", "Pour"]:
			bt.hold_clip(clip)
			ap.play(clip, 0.0)                       # no cross-fade: the frame is the clip's own pose
			ap.seek(1.0 if clip == "Lean" else 1.8, true)
			bm.bottle.visible = clip == "Pour"
			for k in spots.size():
				await _close(cam, bt.global_position + Vector3(0, 1.15, 0), Ep2GoldTown.local_to_world("Bldg_Saloon", spots[k]), "bar_side_%s_%d" % [clip.to_lower(), k])
		bm.bottle.visible = false
	# ---- the duel, from the side of the street (the stranger 15 m off is a speck from Lil Blunt's mark)
	var opp: Ep2TownFolk = town.get_opponent()
	opp.position = GoldTownChamber.OPP_MARK
	town._face_folk(opp, GoldTownChamber.DUEL_MARK)
	town._holster_revolver()
	var side: Vector3 = GoldTownChamber.OPP_MARK + Vector3(-2.2, 1.35, -2.4)
	cam.fov = 40.0
	cam.global_position = side
	cam.look_at(GoldTownChamber.OPP_MARK + Vector3(0.0, 1.05, 0.0))
	var oap: AnimationPlayer = opp.anim_player()
	if before:
		# master's stranger: cowboy.glb, its Idle mesh, then its Draw mesh with the gun glided hip -> fist
		opp.visible = false
		var old := Ep2TownFolk.new()
		town._visuals.add_child(old)
		old.setup(GoldTownChamber.COWBOY_MODEL, GoldTownChamber.COWBOY_HEIGHT, Color(0.2, 0.17, 0.15), false)
		old.position = opp.position
		old.rotation = opp.rotation
		var gun: Node3D = town.get_revolver()
		gun.reparent(old, false)
		gun.position = GoldTownChamber.OPP_HOLSTER
		gun.rotation = GoldTownChamber.OPP_HOLSTER_ROT
		old.set_pose("idle")
		await _save("duel_1")
		await _save("duel_2")
		old.set_pose("draw")
		gun.position = GoldTownChamber.OPP_HOLSTER.lerp(GoldTownChamber.opp_gun_in_hand(), 0.5)
		gun.rotation = GoldTownChamber.OPP_HOLSTER_ROT.lerp(Vector3.ZERO, 0.5)
		await _save("duel_3")
		gun.position = GoldTownChamber.opp_gun_in_hand()
		gun.rotation = Vector3.ZERO
		await _save("duel_4")
		await _save("duel_5")
	else:
		oap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		opp.hold_clip("Hover")
		oap.advance(0.4)                       # past the cross-fade from Idle
		await _save("duel_1")
		await _close(cam, opp.global_position + Vector3(0, 1.0, 0), opp.global_transform * Vector3(-0.2, 1.3, 1.6), "duel_1c")
		town._opp_draws()
		var t2: float = 0.0
		while t2 < 0.1:
			oap.advance(1.0 / 60.0)
			town._tick_opp_draw(1.0 / 60.0)
			t2 += 1.0 / 60.0
		await _save("duel_2")
		for i in 6:
			oap.advance(1.0 / 60.0)
			town._tick_opp_draw(1.0 / 60.0)
		await _save("duel_3")
		for i in 12:
			oap.advance(1.0 / 60.0)
		await _save("duel_4")
		await _close(cam, opp.global_position + Vector3(0, 1.2, 0), opp.global_transform * Vector3(-1.2, 1.5, 1.2), "duel_4c")
		town._opp_fires()
		oap.advance(0.067)
		await _save("duel_5")
	get_tree().quit()
