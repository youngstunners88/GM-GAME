extends Node
## FIX THE SHIT 4 J12 gate (founder 2026-12-14: "Lil Blunt should whistle when pressing E to mount so that its clear why the horse stops
## drinking"). At every mount point:
##   LAKE  - [E] (the real start_rig path) with the horse drinking, muzzle on the water: he whistles once; the horse lifts its head out
##           of the water BEFORE it takes a step (no walking off with its muzzle down), the head is up within a second, then it comes to
##           him and he is up.
##   TOWN  - [E] at the stables beside the horse drinking at the trough: he whistles once; the horse stops drinking and stands with its
##           head up under him (no "horse_graze" left playing on the horse he rides away on).
## Fails on the pre-J12 build (no whistle anywhere; the town horse keeps grazing).
##   godot --headless --path . res://tests/ep2_mount_whistle_test.tscn
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const WHISTLE := "mount_whistles"           ## the meta Ep2MountWhistle counts on (read by name so the gate runs on a build without it)
const DT := 1.0 / 30.0
var failures := 0
var checks := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_MOUNT_WHISTLE")
	_lake()
	_town()
	print("EP2_MOUNT_WHISTLE: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _lake() -> void:
	print("-- Logan's Lake: [E] with the horse drinking")
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	for i in 300:
		c.step(DT)
		if c.get_horse_state() == "drink":
			break
	c._place_horse(LogansLakeChamber.HORSE_DRINK, LogansLakeChamber.HORSE_DRINK_YAW)
	c._horse_state = "drink"
	c._show_blocks_control = false
	c._player_pos = c._collide(Vector3(-4.1, 0, 5.0))
	for i in 90:                                     # let the muzzle settle on the water (he stands where he is on the bank)
		c.step(DT)
		c._player_pos = c._collide(Vector3(-4.1, 0, 5.0))
	var neck: Ep2HorseDrinkNeck = c.get_horse_neck()
	check("the horse is drinking, muzzle down on the water", neck != null and neck.weight > 0.9, "%.2f" % (neck.weight if neck else -1.0))
	c._beat = LogansLakeChamber.Beat.ROAD            # the return from the river: Logan has had his say, the road back is open
	var before := int(c.get_meta(WHISTLE, 0))
	var ok: bool = c.start_rig("")
	check("[E] mounts him", ok and c._riding)
	check("[E] whistles once", int(c.get_meta(WHISTLE, 0)) == before + 1, "%d whistles" % (int(c.get_meta(WHISTLE, 0)) - before))
	var start := Vector3(c._horse.position.x, 0, c._horse.position.z)
	var head_up_at := -1.0
	var moved_head_down := 0.0
	var up_at := -1.0
	for i in 30 * 16:
		c.step(DT)
		var now := Vector3(c._horse.position.x, 0, c._horse.position.z)
		if neck != null and neck.weight < 0.1 and head_up_at < 0.0:
			head_up_at = float(i + 1) * DT
		if neck != null and neck.weight > 0.3:
			moved_head_down = maxf(moved_head_down, now.distance_to(start))
		if c._mount_t < 0.0:
			up_at = float(i + 1) * DT
			break
	check("it lifts its head out of the water within a second of the whistle", head_up_at >= 0.0 and head_up_at <= 1.0, "%.2f s" % head_up_at)
	check("it takes no step with its muzzle still down", moved_head_down < 0.05, "%.2f m" % moved_head_down)
	check("...then comes to him and he is up", up_at > 0.0, "%.1f s" % up_at)
	c.queue_free()


func _town() -> void:
	print("-- The stable yard: [E] beside the horse drinking at the trough")
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	var yard: Ep2StableYard = c._stable_yard
	var drinker := 5
	yard._drink_horse = drinker
	yard._drink_left = Ep2StableYard.DRINK_SECONDS
	for i in 60: yard.step(1.0 / 30.0, yard.horses[drinker].global_position)
	check("it has its head down in the trough", yard._necks[drinker].weight >= 1.0)
	c._horse_bought = true
	c._advance_to(c.Beat.GEARED)
	for i in 3600:                                     # Dude finishes what he is saying first
		if not yard.conversation_active(): break
		yard._tick_conversation(1.0 / 30.0, false)
	c._show_active = false
	c._player_pos = yard.horses[drinker].to_global(Vector3(0.0, 0.0, -1.0))
	var before := int(c.get_meta(WHISTLE, 0))
	check("he can mount the horse at the trough", c.can_mount_departure() and yard.mount_candidate(c._player_pos) == drinker, str(yard.mount_candidate(c._player_pos)))
	check("[E] mounts him", c.start_rig("") and c._depart_mounted)
	check("[E] whistles once", int(c.get_meta(WHISTLE, 0)) == before + 1, "%d whistles" % (int(c.get_meta(WHISTLE, 0)) - before))
	check("the horse he mounts is the one at the trough", yard.rail_index() == drinker, str(yard.rail_index()))
	var ap: AnimationPlayer = yard._horse_anims[drinker]
	check("it stops drinking", yard._drink_left <= 0.0, "drink left %.1f" % yard._drink_left)
	for i in 60:
		c.step(DT)
	check("...lifts its head, and does not go back to drinking under him", yard._necks[drinker].weight == 0.0 and ap.current_animation == "horse_stand", "%s, neck %.2f" % [ap.current_animation, yard._necks[drinker].weight])
	c.queue_free()
