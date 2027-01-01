extends Node
## G6 + G7 on the REAL session path (FIX THE SHIT 2, founder 2026-12-09): "when he mounts the horse changes to a brown horse" and "the scene
## changes when Lil Blunt mounts for the first time and totally changes the topography". Ep2SessionRoot at Dude's (Ep2Playtest preset), the
## horse bought, GEARED, the trail PREBUILT behind the town as in play, Lil Blunt beside yard horse i, E: the session hands the town to the
## trail on its own (no hand-built activate - that is how ep2_one_horse_one_world missed it). For several horses:
##   * he rides from where that horse stood: his place in the town's own world (the adopted streets node, the same node in both rooms) is
##     within 0.8 m of the horse he mounted (before the fix: the default rail spot, wherever he mounted);
##   * he faces the same way (gaze yaw kept within 0.35 rad);
##   * the horse under him has the coat of the horse he walked up to, and the yard copy hides exactly that horse.
## Prints EP2_MOUNT_SESSION: N checks, M FAIL.
const HORSES := [2, 3, 5]
var checks := 0
var failed := 0
var _s: Ep2SessionRoot
var _t := 0.0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + label + ("  " + detail if detail != "" else ""))


func _ready() -> void:
	print("-- EP2 MOUNT SESSION (G6 + G7 through Ep2SessionRoot)")
	for i in HORSES:
		await _one(int(i))
	print("EP2_MOUNT_SESSION: %d checks, %d FAIL" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _one(i: int) -> void:
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.configure(Episode2Tracks.LEGS, true)
	_s.start_playtest(Ep2Playtest.PRESET)
	await _frames(20)
	var town := _s.get_active() as GoldTownChamber
	if town == null:
		check("horse %d: the session starts at Dude's" % i, false); return
	town._on_stable_horse_bought(0, 0)
	var waited := 0
	while waited < 30 * 120 and not (town._beat == GoldTownChamber.Beat.GEARED and str(_s.get("_pb_id")) != "" and _s.is_prebuilt(str(_s.get("_pb_id")))):
		await get_tree().process_frame
		waited += 1
	check("horse %d: GEARED with the trail prebuilt behind the town" % i, waited < 30 * 120, "%d frames" % waited)
	var yard: Ep2StableYard = town._stable_yard
	if yard == null or i >= yard.horses.size():
		check("horse %d: the yard has it" % i, false); return
	var coat: String = Ep2HorseCoat.coat_of(yard.horses[i])
	town._player_pos = Ep2ShotLine.relative(yard.horses[i], town) * Vector3(0, 0, -1.4)     # at its left side
	await _frames(3)
	var vis: Node3D = town._visuals
	var cam: Camera3D = get_viewport().get_camera_3d()
	var before: Vector3 = vis.global_transform.affine_inverse() * yard.horses[i].global_position     # the saddle he swings into
	var yaw0: float = town._look_yaw
	for k in 3600:                                     # Dude finishes what he is saying first
		if not town._stable_yard.conversation_active(): break
		town._stable_yard._tick_conversation(1.0 / 30.0, false)
	waited = 0
	while waited < 30 * 60 and yard.sale.coming():     # the talk was hurried: the saddle still has to be carried to him
		await get_tree().process_frame
		waited += 1
	check("horse %d (%s): [E] mounts it" % [i, coat], town.start_rig())
	waited = 0
	while waited < 30 * 20 and not (_s.get_active() is LakeTrailChamber):
		yaw0 = town._look_yaw                              # where he looked in the last frame before the room changes
		await get_tree().process_frame
		waited += 1
	var trail := _s.get_active() as LakeTrailChamber
	if trail == null:
		check("horse %d: the trail takes over" % i, false); return
	await _frames(2)
	cam = get_viewport().get_camera_3d()
	var after: Vector3 = vis.global_transform.affine_inverse() * cam.global_position
	var moved: float = Vector2(after.x - before.x, after.z - before.z).length()
	check("horse %d: he rides from where that horse stood (in the town's own streets, within 0.8 m)" % i, moved < 0.8 and vis.is_inside_tree(), "%.2f m" % moved)
	check("horse %d: ...facing the same way" % i, absf(angle_difference(yaw0, trail._look_yaw)) < 0.35, "%.2f -> %.2f rad" % [yaw0, trail._look_yaw])
	var ridden: String = Ep2HorseCoat.coat_of(trail._horse) if trail._horse != null else "?"
	check("horse %d: the horse under him is the one he walked to (%s)" % [i, coat], ridden == coat and Ep2HorseCoat.ridden == coat, "ridden %s / %s" % [ridden, Ep2HorseCoat.ridden])
	check("horse %d: ...and the yard copy hides exactly that horse" % i, not yard.horses[i].visible, "")
	_s.queue_free()
	await _frames(3)
