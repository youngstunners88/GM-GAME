extends Node
## FIX THE SHIT 3 captures (founder 2026-12-12): Lil Blunt's own eye on the real session path (Ep2SessionRoot + the rooms' own step +
## Ep2WorldRoutes), on the web build's renderer (gl_compatibility), the HUD as he sees it, at the itch embed's size (1194 x 596).
## The session renders in a SubViewport of that size, so the window manager's window size never changes the frame.
##   godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/fts3_capture.tscn -- mode=h3 out=<dir> tag=<name>
## Modes: h3 (the first-person Borchardt at the hip and aimed, at the lake).
const SIZE := Vector2i(1194, 596)
const DT := 1.0 / 30.0

var _out: String = "docs/captures/fix-the-shit-3"
var _tag: String = "after"
var _mode: String = "h3"
var _dist: float = 22.0
var _vp: SubViewport


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("tag="): _tag = a.substr(4)
		elif a.begins_with("mode="): _mode = a.substr(5)
		elif a.begins_with("dist="): _dist = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(_out)
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var shown := TextureRect.new()                       # the same frame in the window, for whoever is watching
	shown.texture = _vp.get_texture()
	shown.set_anchors_preset(Control.PRESET_FULL_RECT)
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shown)
	match _mode:
		"h3": await _h3()
		"h8": await _h8()
		"h6": await _h6()
		"h13": await _h13()
		"h2": await _h2()
		_: push_error("unknown mode " + _mode)
	print("FTS3_CAPTURE_DONE ", _mode, " ", _out)
	get_tree().quit()


func _session(preset: String) -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	_vp.add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(preset)
	return s


## One frame of the real game: the active room's own step, then the world routes, then an engine frame.
func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	a = s.get_active()
	if a != null:
		a.set_physics_process(false)
	await get_tree().process_frame


func _save(name: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var path: String = "%s/%s.png" % [_out, name]
	_vp.get_texture().get_image().save_png(path)
	print("saved ", path)


# --- H3: the Borchardt in his hand ------------------------------------------------------------------------------------------------

## At the lake after day-88, out on the open bank looking along the shore: the Borchardt taken up the way the player does (its slot key
## -> select_weapon), at the hip once the switch has settled, then aimed.
func _h3() -> void:
	var s: Ep2SessionRoot = _session(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 45:
		await _frame(s)
	lake._player_pos = lake._collide(Vector3(-6.0, 0.0, -8.0))
	lake._look_yaw = 2.6
	lake._look_pitch = -0.02
	lake.select_weapon(Ep2ArmoryState.BORCH)
	for i in 60:
		await _frame(s)
	await _save("h3_borchardt_hip_" + _tag)
	lake.set_aim(true)
	for i in 30:
		await _frame(s)
	await _save("h3_borchardt_aimed_" + _tag)
	lake.set_aim(false)
	s.queue_free()


func _steer(room: Ep2Interlude, goal: Vector3) -> void:
	var p: Vector3 = room.get_player_position()
	var want: float = atan2(goal.x - p.x, goal.z - p.z)
	room._look_yaw = room._look_yaw + clampf(wrapf(want - room._look_yaw, -PI, PI), -0.09, 0.09)
	room._look_pitch = move_toward(room._look_pitch, -0.04, 0.02)
	room.set_move_input(Vector2(0, 1) if Vector2(goal.x - p.x, goal.z - p.z).length() > 0.5 else Vector2.ZERO)


# --- H8: riding out of the lake ----------------------------------------------------------------------------------------------------

## After day-88 at the water: E, the horse comes, he swings up and rides for the trail mouth. A frame every second for six seconds, then
## the first frames on the trail if he gets there.
func _h8() -> void:
	var s: Ep2SessionRoot = _session(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	var h: Node3D = lake.get_horse_node()
	lake._player_pos = lake._collide(Vector3(h.position.x - 1.4, 0, h.position.z))
	await _frame(s)
	lake.start_rig()
	var t: float = 0.0
	while t < 20.0 and (lake._mount_t >= 0.0 or not lake.is_riding_horse()):
		await _frame(s)
		t += DT
	lake._look_yaw = PI                                    # round to face the way out, down the shore path
	for i in 20:
		await _frame(s)
	var n: int = 0
	t = 0.0
	while t < 6.0 and s.get_active() == lake:
		_steer(lake, Vector3(-8.0, 0, -24.0))
		await _frame(s)
		t += DT
		if absf(t - roundf(t)) < DT * 0.5:
			n += 1
			await _save("h8_ride_%d_%s" % [n, _tag])
	if s.get_active() != lake:
		var trail: Node = s.get_active()
		for i in 15:
			trail.set_move_input(Vector2(0, 1))
			await _frame(s)
		await _save("h8_on_the_trail_%s" % _tag)
	s.queue_free()


# --- H6: up onto the ridge with his own gun ---------------------------------------------------------------------------------------

## The first visit with the Shipment bought and the Remington in his hands (his pick): Logan, the push, up the shore path; frames just
## before the ridge takes over, on the hand-over, and a second and two after (where the Sharps used to come up).
func _h6() -> void:
	var s := Ep2SessionRoot.new()
	_vp.add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	Ep2Playtest.grant(s.armory, Ep2Playtest.PRESET)
	s.armory.select(Ep2ArmoryState.REM)
	s.armory.step(1.0)
	s._segment = 0
	s._chain_id = "logans_lake"
	s._resume_handoff = {}
	s._enter_chamber()
	s._resume_handoff = {}
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	var t: float = 0.0
	while t < 90.0 and lake._beat < LogansLakeChamber.Beat.STAGE:
		_steer(lake, LogansLakeChamber.LOGAN_MARK + Vector3(-1.4, 0, -1.6))
		await _frame(s)
		t += DT
	t = 0.0
	while t < 30.0 and lake._player_pos.distance_to(LogansLakeChamber.STAGING_MARK) > 1.2:
		_steer(lake, LogansLakeChamber.STAGING_MARK)
		await _frame(s)
		t += DT
	lake.start_rig()
	t = 0.0
	while t < 20.0 and lake._beat < LogansLakeChamber.Beat.HANDOFF:
		await _frame(s)
		t += DT
	var saved_before: bool = false
	t = 0.0
	while t < 60.0 and s.get_active() == lake:
		_steer(lake, Vector3(-8.0, 0, 70.0))
		if not saved_before and lake._player_pos.z > LogansLakeChamber.WALK_ON_Z - 3.0:
			saved_before = true
			await _save("h6_1_lake_before_ridge_%s" % _tag)
		await _frame(s)
		t += DT
	var ridge: Node = s.get_active()
	await _save("h6_2_ridge_first_frame_%s" % _tag)
	for second in [1, 2]:
		for i in 30:
			ridge.set_move_input(Vector2(0, 1))
			await _frame(s)
		await _save("h6_3_ridge_plus_%ds_%s" % [second, _tag])
	s.queue_free()


# --- H13: Hammer's men on top of the ridge -----------------------------------------------------------------------------------------

## The day-88 ridge as the playtest preset opens it. For each watcher on the ridge top: what his zone table gives him, what his model
## actually shows in his hands (the baked lever rifle, a held Sharps, nothing), then two frames from Lil Blunt's eye on the ridge path
## 22 m short of him: bare-eyed, and through the Sharps scope (taken up by its own key, as the player does).
func _h13() -> void:
	var s: Ep2SessionRoot = _session(Ep2Playtest.RIDGE)
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	for i in 60:
		await _frame(s)
	print("H13 rifle_available=", Ep2HammerLoadout.rifle_available(), " watchers=", c._watchers.size())
	c.select_weapon(Ep2ArmoryState.BUFF)
	for i in 40:
		await _frame(s)
	var n: int = 0
	for w in c._watchers:
		var folk: Ep2TownFolk = w["folk"]
		var shown: Array = []
		for node in folk.model.find_children("*", "Node3D", true, false):
			var nd: Node3D = node
			if nd.is_visible_in_tree() and (nd is MeshInstance3D or String(nd.name) in [Ep2HammerLoadout.HELD_SHARPS, Ep2HammerLoadout.HELD_WIN]):
				shown.append(String(nd.name))
		print("H13 watcher %s table=%s at=%s shows=%s" % [w["id"], w["gun"], folk.global_position, shown])
		# stand on the ridge path 22 m short of him, along the path, and look at his chest
		var at: Vector3 = folk.global_position
		var near: Array = c.ridge_nearest(at)
		var along: Vector3 = (near[2] as Vector3).cross(Vector3.UP).normalized()
		var stand: Vector3 = (near[0] as Vector3) - along * _dist
		var stand_near: Array = c.ridge_nearest(stand)
		c._player_pos = stand_near[0]
		var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
		var to: Vector3 = at + Vector3(0, float(w["height"]) * 0.6, 0) - eye
		c._look_yaw = atan2(to.x, to.z)
		c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
		n += 1
		c.set_aim(false)
		for i in 20:
			await _frame(s)
		await _save("h13_%d_%s_eye_%s" % [n, w["gun"], _tag])
		c.set_aim(true)
		for i in 30:
			await _frame(s)
		await _save("h13_%d_%s_scope_%s" % [n, w["gun"], _tag])
		c.set_aim(false)
	s.queue_free()


# --- H2: one world at Dude's after mounting ----------------------------------------------------------------------------------------

## Dude's stables with the horse bought: eight views (every 45 deg) on foot beside the rail horse, then E (the real mount), the session's
## own hand-over to the lake trail, and the same eight views from the saddle. The trail shares the town's axes less DEPART_HORSE.
func _h2() -> void:
	var s: Ep2SessionRoot = _session(Ep2Playtest.PRESET)
	var town: GoldTownChamber = s.get_active() as GoldTownChamber
	for i in 30:
		await _frame(s)
	town._horse_bought = true
	town._advance_to(GoldTownChamber.Beat.GEARED)
	for i in 90:
		await _frame(s)
	var yard: Ep2StableYard = town._stable_yard
	var horse: Node3D = yard.horses[Ep2StableYard.RAIL]
	var at: Vector3 = Ep2ShotLine.relative(horse, town).origin
	at.y = 0.0
	town._player_pos = town._collide(at + Vector3(1.4, 0, 0)) if town.has_method("_collide") else at + Vector3(1.4, 0, 0)
	print("H2 on foot at ", town._player_pos, " horse at ", at)
	for k in 8:
		town._look_yaw = k * PI / 4.0
		town._look_pitch = -0.02
		for i in 12:
			await _frame(s)
		await _save("h2_foot_%03d_%s" % [k * 45, _tag])
	town._look_yaw = atan2(at.x - town._player_pos.x, at.z - town._player_pos.z)
	await _frame(s)
	print("H2 mount offered: ", town.can_mount_departure())
	town.start_rig()
	var t: float = 0.0
	while t < 20.0 and s.get_active() == town:
		await _frame(s)
		t += DT
	var trail: Node = s.get_active()
	for i in 60:
		await _frame(s)
	var p: Vector3 = trail.get_player_position()
	print("H2 after mount: room=", trail.get_script().resource_path.get_file(), " mounted=", trail.is_mounted() if trail.has_method("is_mounted") else "?", " at(trail)=", p, " at(town)=", p + GoldTownChamber.DEPART_HORSE)
	for k in 8:
		trail._look_yaw = k * PI / 4.0
		trail._look_pitch = -0.02
		for i in 12:
			await _frame(s)
		await _save("h2_saddle_%03d_%s" % [k * 45, _tag])
	s.queue_free()
