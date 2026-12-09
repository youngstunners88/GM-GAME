extends Node
## PROPS GO WITH THEIR OWNER (founder 2026-12-09, FIX THE SHIT 2 G1: "Inferno gun stays behind when he leaves lil blunt at the sheriff").
## Inferno's Winchester is a top_level prop placed in WORLD space from his hand. It was placed only on the skeleton's `skeleton_updated`
## signal: when he rides off seated in a held pose (the sit clip seeked and stopped), the skeleton stops re-posing, the signal stops, and
## the rifle hung in the air where he had been while he and the quad drove away.
## Drives both of his exits from Lil Blunt (the woods drop-off at the certificate office, the town ride-off after the bar) on the real
## rooms and checks every frame: while he is drawn, the rifle is within REACH of his body and drawn; when he is gone, so is the rifle.
## Run: godot --headless --path . res://tests/ep2_props_follow_test.tscn  -> "EP2_PROPS_FOLLOW: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const REACH := 2.2                       # m from his root: the farthest a held / booted rifle sits from a 2.9 m man on a quad

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 PROPS FOLLOW")
	await _woods_dropoff()
	await _town_ride_off()
	print("EP2_PROPS_FOLLOW: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Per drawn frame: [worst distance rifle -> Inferno while he is drawn, frames the rifle was drawn without him].
func _sample(bull: Ep2Actor, a: Dictionary) -> void:
	var hero: Ep2BullHero = bull.get_node_or_null("BullHero") as Ep2BullHero
	if hero == null or hero.rifle == null:
		return
	var rifle: Node3D = hero.rifle
	var shown: bool = bull.is_visible_in_tree()
	if shown:
		a.n = int(a.n) + 1
		var d: float = rifle.global_position.distance_to(bull.global_position + Vector3(0.0, 1.2, 0.0))
		a.worst = maxf(float(a.worst), d)
		a.moved = maxf(float(a.moved), bull.global_position.distance_to(a.start))
	elif rifle.is_visible_in_tree():
		a.orphan = int(a.orphan) + 1


func _woods_dropoff() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	for i in 60:
		w.step(DT)
		await get_tree().process_frame
	w._advance_to(w.Beat.DROPOFF)
	var a: Dictionary = {"n": 0, "worst": 0.0, "orphan": 0, "moved": 0.0, "start": w._bull.global_position}
	for i in 30 * 40:
		w.step(DT)
		await get_tree().process_frame
		_sample(w._bull, a)
		if not w._rideoff.is_empty() and not w._quad.visible:
			break
	check("woods drop-off: Inferno rode away (he left Lil Blunt at the certificate office)", float(a.moved) > 30.0, "moved %.1f m" % float(a.moved))
	check("woods drop-off: his rifle goes with him every frame he is drawn (within %.1f m)" % REACH, int(a.n) > 30 and float(a.worst) <= REACH,
		"%d frames, worst %.1f m" % [int(a.n), float(a.worst)])
	check("woods drop-off: no rifle left behind once he is gone", int(a.orphan) == 0, "%d frames" % int(a.orphan))
	w.queue_free()
	await get_tree().process_frame


func _town_ride_off() -> void:
	var t: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(t)
	t.setup(0, [], 0)
	t.set_physics_process(false)
	await get_tree().process_frame
	t._bull.visible = true
	t._ensure_quad_parked()
	t._quad.visible = true
	t._bull.position = t._quad.dismount_spot()
	t._player_pos = t._quad.position + Vector3(8.0, 0.0, 8.0)
	var a: Dictionary = {"n": 0, "worst": 0.0, "orphan": 0, "moved": 0.0, "start": t._bull.global_position}
	t._ride_off()
	for i in 30 * 40:
		t.step(DT)
		await get_tree().process_frame
		_sample(t._bull, a)
		if t._bull_task != "riding_off":
			break
	check("town ride-off: Inferno rode away up the road", float(a.moved) > 30.0, "moved %.1f m" % float(a.moved))
	check("town ride-off: his rifle goes with him every frame he is drawn (within %.1f m)" % REACH, int(a.n) > 30 and float(a.worst) <= REACH,
		"%d frames, worst %.1f m" % [int(a.n), float(a.worst)])
	check("town ride-off: no rifle left behind once he is gone", int(a.orphan) == 0, "%d frames" % int(a.orphan))
	t.queue_free()
	await get_tree().process_frame
