extends Node
## EP2 HORSE COMES TO MOUNT (FIX THE SHIT F6 + F7, founder 2026-12-06).
## F7: "When it comes to mounting the horse after the river battle the horse should gently walk to Lil Blunt and let him mount. Not
## fucking reverse!!!!" - E used to slide the horse BACKWARDS out of the shallows (HORSE_BACK_SPEED). Now it walks forward to stand
## beside him, side-on, stirrup toward him. Checked every frame: it never travels backwards, it walks (walk clip) while it moves, it ends
## beside him with its left flank toward him, and he is up within a few seconds.
## F6: "when the horse gets shot and Lil Blunt patches it. It doesnt go drink water." - the salve used to set "drink" where it stood (on
## the bank, so it only grazed). Now the patched horse walks to the water, forefeet in the shallows, muzzle down on the surface.
## Mutation check: put the old step-back in _mount() -> the reverse check fails; set "drink" in _tick_salve -> the F6 checks fail.
## Run: godot --headless res://tests/ep2_horse_comes_to_mount_test.tscn
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _lake(st: Ep2ArmoryState) -> LogansLakeChamber:
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	return c


func _ready() -> void:
	print("EP2_HORSE_COMES_TO_MOUNT")
	_f7_walks_to_him()
	_f6_patched_horse_drinks()
	print("EP2_HORSE_COMES_TO_MOUNT: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func _f7_walks_to_him() -> void:
	print("-- F7: E on the bank, the horse drinking in the shallows (the after-Day-88 return)")
	var st := Ep2ArmoryState.post_hideout()
	var c := _lake(st)
	for i in 300:
		c.step(DT)
		if c.get_horse_state() == "drink":
			break
	c._place_horse(LogansLakeChamber.HORSE_DRINK, LogansLakeChamber.HORSE_DRINK_YAW)
	c._horse_state = "drink"
	c._show_blocks_control = false
	c._player_pos = c._collide(Vector3(-4.1, 0, 5.0))
	check("the drinking horse can be mounted from the bank", c.can_mount_horse(), c.get_horse_state())
	c._mount()
	var me := Vector3(c._player_pos.x, 0, c._player_pos.z)
	var back := 0.0
	var side := 0.0
	var walked := 0.0
	var walk_clip_frames := 0
	var moving_frames := 0
	var up_at := -1.0
	var prev := Vector3(c._horse.position.x, 0, c._horse.position.z)
	for i in 30 * 16:
		c.step(DT)
		var now := Vector3(c._horse.position.x, 0, c._horse.position.z)
		var d: Vector3 = now - prev
		var yaw: float = c._horse.rotation.y
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		if d.length() > 0.0005:
			moving_frames += 1
			if preload("res://src/episode2/actors/ep2_horse_gait.gd").is_travelling(c.get_horse_clip()):
				walk_clip_frames += 1
			back += maxf(0.0, -d.dot(fwd))
			side += absf(d.dot(Vector3(fwd.z, 0, -fwd.x)))
			walked += d.length()
		prev = now
		if c._mount_t < 0.0 and up_at < 0.0:
			up_at = float(i + 1) * DT
			break
	check("the horse walked to him (%.1f m)" % walked, walked > 4.0)
	check("it never travelled backwards (F7: no reversing)", back < 0.01, "%.3f m backwards" % back)
	check("nor sideways (it turns, then walks where it faces)", side < 0.02 * maxf(walked, 1.0), "%.3f m sideways" % side)
	check("it walks while it moves (the real walk clip)", moving_frames > 0 and walk_clip_frames == moving_frames, "%d / %d" % [walk_clip_frames, moving_frames])
	check("he is up within 10 s", up_at > 0.0 and up_at < 10.0, "%.1f s" % up_at)
	var left: Vector3 = c._horse.global_transform.basis * Vector3(-1, 0, 0)
	var to_me := Vector3(me.x - prev.x, 0, me.z - prev.z)
	check("it stood beside him, side-on, stirrup toward him", Vector2(left.x, left.z).normalized().dot(Vector2(to_me.x, to_me.z).normalized()) > 0.95 \
		and to_me.length() < LogansLakeChamber.MOUNT_STAND_R + 0.3, "%.2f m" % to_me.length())
	check("he rides from the saddle", c.is_riding_horse() and c._player_pos.distance_to(Vector3(prev.x, c._player_pos.y, prev.z)) < 0.05 and c.eye_height > c.FPS_EYE_HEIGHT + 0.3)
	c.free()


func _f6_patched_horse_drinks() -> void:
	print("-- F6: the horse shot at the lake, patched with Logan's salve")
	var st := Ep2ArmoryState.post_hideout()
	var c := _lake(st)
	for i in 300:
		c.step(DT)
	# shot on the bank, away from the water: it stands hurt where it is
	c._place_horse(c._collide(Vector3(-6.0, 0, 9.0)), 0.3)
	st.horse_wounds = 1
	c._horse_state = "hurt"
	check("a hurt horse does not drink", c.get_horse_state() == "hurt")
	GameManager.token_purse["btc"] = 1
	c._player_pos = c._collide(Vector3(-6.5, 0, 7.0))
	check("beside Logan the horse can be patched", c._can_offer_salve() and c._buy_salve())
	for i in 30 * 40:
		c.step(DT)
		if c.get_horse_state() != "patch" and not c.get_horse_patch().is_working():
			break
	var drank_at := -1.0
	for i in 30 * 20:
		c.step(DT)
		var neck: Ep2HorseDrinkNeck = c.get_horse_neck()
		var wading: bool = c._hoof_ground(c.horse_forefeet()) < Ep2LoganSkiff.WATER_Y - 0.03
		if c.get_horse_state() == "drink" and wading and neck != null and neck.weight > 0.9:
			drank_at = float(i + 1) * DT
			break
	check("patched, it is sound again", st.horse_is_sound(), str(st.horse_wounds))
	check("it walked to the water and drinks there, forefeet in, muzzle down (within 20 s)", drank_at > 0.0, "%.1f s, state %s, at %s" % [drank_at,
		c.get_horse_state(), str(c._horse.position)])
	check("at the drinking spot", Vector2(c._horse.position.x - LogansLakeChamber.HORSE_DRINK.x, c._horse.position.z - LogansLakeChamber.HORSE_DRINK.z).length() < 0.2)
	c._player_pos = c._collide(Vector3(-4.1, 0, 5.0))
	c._advance_to(LogansLakeChamber.Beat.STAGE)   # after the talk (nobody mounts while Logan is explaining)
	check("and it stays mountable", c.can_mount_horse())
	c.free()
