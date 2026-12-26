extends Node
## Every story gesture at its peak (Ep2NpcGesture.CUES), from the front and the side, plus how far the drawn arm is off its marker.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 640x480 \
##       --path . res://tools/ep2_shots/npc_gesture_shot.tscn -- out=.farm/gestures [only=dude_ranch_03,vo_opp]
var c: GoldTownChamber
var out := ".farm/gestures"
var only := ""
var cam: Camera3D
const D := 1.0 / 30.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("only="): only = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.far = 60.0
	for layer in find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	RenderingServer.render_loop_enabled = false      # only the kept frames are drawn
	print("ready")
	add_child(cam)
	var s: Ep2TownFolk = c.get_sheriff()
	var m: Ep2TownFolk = c.get_minister()
	var dude: Ep2TownFolk = c._stable_yard.actors[0]
	var office_s: Vector3 = s.position
	var street := Vector3(0.0, 0.0, 1426.0)
	var lines: Array = Ep2NpcGesture.CUES.keys() + Ep2NpcGesture.REACTIONS.keys()
	for id in lines:
		if only != "" and not Array(only.split(",")).any(func(part: String) -> bool: return part in id): continue
		var reacts: bool = Ep2NpcGesture.REACTIONS.has(id)
		var actor: String = Ep2NpcGesture.REACTIONS[id][0] if reacts else str(Ep2NpcGesture.line(id).speaker)
		var who: Ep2TownFolk = s
		var at: Vector3 = office_s
		var g: Ep2NpcGesture = c._gestures.get("sheriff")
		var to: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
		if id == "town_job_02":
			at = street
			to = street + Vector3(0.0, 0.0, -1.8)
		elif id == "town_job_03":
			at = c._jail_spot("sheriff")
			to = c._jail_spot("visit")
		elif id == "vo_sheriff_witness":
			at = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.SHERIFF_SALOON)
			to = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
			c._player_aim.position = to + Vector3.UP
		elif id in ["vo_sheriff_win", "vo_sheriff_lose", "vo_sheriff_foul"]:
			at = GoldTownChamber.WITNESS_MARK
			to = GoldTownChamber.DUEL_MARK
			c._player_aim.position = to + Vector3.UP
		elif actor == "stranger":
			who = c._opp
			g = c._gestures.get("stranger")
			at = who.position
			to = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
			c._player_aim.position = to + Vector3.UP
		elif actor == "prisoner":
			who = c.get_accomplice()
			g = c._gestures.get("prisoner")
			at = c._prisoner_scene._mark
			to = c._jail_spot("visit")
		elif id.begins_with("dude"):
			who = dude
			g = c._stable_yard._dude_gesture
			at = dude.position
			to = at + Vector3(2.4, 0.0, 0.5)
		elif id.begins_with("town_"):
			who = m
			g = c._gestures.get("minister")
			at = m.position
			if id == "town_panic_00":
				at = Vector3(-4.0, 0.0, 1419.0)
				to = GoldTownChamber.DUEL_MARK
				g.aims["Fallen"] = c._opp
				c._opp.position = GoldTownChamber.OPP_MARK
		if g == null:
			print("NO GESTURE RIG ", id)
			continue
		var home: Vector3 = who.position
		if at != home: who.place(at)
		who.face_point(to)
		who.rotation.y = who.facing
		if actor == "prisoner":
			g.bars = c._prisoner_scene._bars()
			g.watch = c._jail_spot("sheriff")
			await _run(who, 1.5)
			for view in [["a", 0.0], ["b", -1.25], ["c", 0.8]]:
				await _shot("%s_grip_%s" % [id, view[0]], who, view[1] + atan2(to.x - at.x, to.z - at.z), 1.6)
			g.watch = to
		await _run(who, 0.3)
		if reacts: g.play_reaction(id)
		else: g.play_line(id)
		var t: float = 0.0
		var n: int = 0
		for cue in (Ep2NpcGesture.REACTIONS[id][1] if reacts else Ep2NpcGesture.CUES[id]):
			var peak: float = Ep2NpcGesture.said_at(id, cue[2]) + (0.3 if cue[0] in Ep2NpcGesture.QUICK else 0.45)
			await _run(who, maxf(0.05, peak - t))
			t = maxf(t, peak)
			var label: String = "%s_%d_%s" % [id, n, cue[1] if cue[1] != "" else cue[0]]
			print("%s kind=%s up=%.2f body=%.0f off=%.1f" % [label, g.drawn(), g.raised(), rad_to_deg(wrapf(who.rotation.y - who.facing, -PI, PI)), await _off(who, g)])
			var f: float = who.facing
			await _shot(label + "_a", who, f, 2.7)
			await _shot(label + "_b", who, f + (0.4 if actor == "prisoner" else 1.25 if g._left else -1.25), 1.7 if actor == "prisoner" else 2.7)
			n += 1
		await _run(who, 6.0)
		print("   after: up=%.2f body=%.0f" % [g.raised(), rad_to_deg(wrapf(who.rotation.y - who.facing, -PI, PI))])
		if at != home: who.place(home)
	if only == "" or only == "kneel":
		m.place(Vector3(-4.0, 0.0, 1419.0))
		m.face_yaw(0.0)
		m.rotation.y = 0.0
		m.hold_clip("Kneel")
		await _run(m, 2.5)
		m.anim_player().advance(0.5)
		await _shot("kneel_a", m, 0.0, 2.7)
		await _shot("kneel_b", m, -1.25, 2.7)
	print("NPC_GESTURE_SHOT done")
	get_tree().quit()

func _run(who: Ep2TownFolk, seconds: float) -> void:
	for i in int(seconds / D):
		who.step(D)
		if who.name == "Dude": who.anim_player().advance(D)
		for g in who.model.find_children("NpcGesture", "SkeletonModifier3D", true, false):
			g.set_process(false)
			g.tick(D)
	await get_tree().process_frame
	await get_tree().process_frame

## Degrees between the drawn shoulder-to-wrist line and the line to the marker (level only).
func _off(who: Ep2TownFolk, g: Ep2NpcGesture) -> float:
	var sk: Skeleton3D = g.get_skeleton()
	var arm: Dictionary = g._rig["left" if g._left else "right"]
	var got: Array = []
	var read := func() -> void: got.assign([sk.global_transform * sk.get_bone_global_pose(arm.a).origin, sk.global_transform * sk.get_bone_global_pose(arm.h).origin])
	g.modification_processed.connect(read)
	if who.name == "Dude": who.anim_player().advance(0.001)
	await get_tree().process_frame
	await get_tree().process_frame
	g.modification_processed.disconnect(read)
	if got.is_empty() or g._aim == null: return -1.0
	var d: Vector3 = got[1] - got[0]
	var w: Vector3 = g._aim_point(g._aim) - got[0]
	return rad_to_deg(Vector2(d.x, d.z).angle_to(Vector2(w.x, w.z)))

func _shot(label: String, who: Node3D, yaw: float, dist: float) -> void:
	var mid: Vector3 = who.global_position + Vector3.UP * 1.15
	cam.global_position = mid + Vector3(sin(yaw), 0.12, cos(yaw)) * dist
	cam.look_at(mid)
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, label])
	RenderingServer.render_loop_enabled = false
