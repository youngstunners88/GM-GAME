extends Node
## The whiskey at the saloon bar, played in the real room and measured on the drawn poses:
##   Lil Blunt's glass tips TOWARD him (the rim comes to his lips, the base lifts away), held in his own glove;
##   Inferno lays his rifle on the bar with one sound on contact, takes his glass, drinks with the rim at his mouth, puts it back,
##   and has the rifle in both hands again before he walks away.
## Prints EP2_BAR_DRINK: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const MOUTH_FROM_HEAD := Vector3(-0.02, -0.075, 0.315)       # native 2.4 m model: right of the cigar, down, out of the face
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _saloon(p: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Saloon", p)


func _ready() -> void:
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c.skip_armory_intro()
	c._minister_task = ""
	c.get_opponent().position = Ep2GoldTown.DROP_POINT
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	c._player_pos = _saloon(GoldTownChamber.BAR_SPOT)
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = _saloon(Vector3(0.9, 0.0, -6.6))
	c._bull_route([c._bull_path.back() if not c._bull_path.is_empty() else _saloon(GoldTownChamber.BAR_SPOT + Vector3(1.4, 0.0, -0.1))], 1.4)
	var hero: Ep2BullHero = bull.get_node("BullHero")
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(bull.model)
	var sk: Skeleton3D = bull.skeleton
	var rh: int = sk.find_bone("RightHand")
	var lh: int = sk.find_bone("LeftHand")
	var head: int = sk.find_bone("Head")
	var h: float = bull.height_m / 2.4
	var face_rest: Basis = sk.get_bone_global_rest(head).basis.orthonormalized().inverse()
	var tip := -1.0
	var tip_away := 1.0
	var glove := false
	var lined := false
	var rim_best := INF
	var bull_tip := -1.0
	var sip_clear := INF
	var bar_gap := INF
	var rifle_still := 0.0
	var rested := Transform3D()
	var on_bar := false
	var sounds: Array = []
	var sound_t := -1.0
	var contact_t := -1.0
	var glass_step := 0.0
	var glass_prev := Vector3.INF
	var grip_sip := INF
	var t := 0.0
	var leaves := false
	var leave_grip := INF
	var hidden := 0
	while t < 70.0 and c.get_beat_name() == "DRINKS":
		c.step(1.0 / 60.0)
		await get_tree().process_frame
		t += 1.0 / 60.0
		if tap.captures == 0:
			continue
		var bar_top: float = _saloon(Vector3(0.0, GoldTownChamber.BAR_TOP_Y, 0.0)).y
		var hand_r: Vector3 = tap.world(rh).origin
		var hand_l: Vector3 = tap.world(lh).origin
		if not hero.rifle.visible:
			hidden += 1
		# --- the rifle on the bar: level, its lowest point on the wood, not moving
		var axis_flat: float = absf(hero.rifle.global_basis.z.normalized().y)
		if axis_flat < 0.02 and hero.rifle.global_position.y < bar_top + 0.4 and (_saloon(Vector3.ZERO) - hero.rifle.global_position).length() < 12.0:
			var low: float = _lowest(hero.rifle)
			if low - bar_top < 0.01:
				if not on_bar:
					on_bar = true
					contact_t = t
					rested = hero.rifle.global_transform
				bar_gap = minf(bar_gap, absf(low - bar_top))
				rifle_still = maxf(rifle_still, hero.rifle.global_position.distance_to(rested.origin) if hand_r.distance_to(hero.rifle.global_position) > 1.0 else 0.0)
		for n in c.find_children("*", "AudioStreamPlayer3D", true, false):
			var stream: AudioStream = (n as AudioStreamPlayer3D).stream
			if stream != null and stream.resource_path.contains("rifle_on_bar") and not sounds.has(n.get_instance_id()):
				sounds.append(n.get_instance_id())
				sound_t = t
				if hero.rifle.global_position.distance_to((n as Node3D).global_position) > 0.5:
					sounds.append(-1)
		# --- Lil Blunt's glass in the camera's own frame
		var fp: Node3D = c._fp_glass
		if fp != null and fp.visible:
			var up: Vector3 = fp.basis.y.normalized()
			tip = maxf(tip, up.z)
			tip_away = minf(tip_away, up.z)
			glove = glove or fp.find_child("GunHand", true, false) != null
			lined = lined or (fp.find_child("FistLining", true, false) != null and fp.find_child("FingerLeather", true, false) != null)
		# --- Inferno's glass
		var g: Node3D = c._glass2
		if g != null and g.visible and not c._barman.is_serving():
			var hw: Transform3D = tap.world(head)
			var skel: Basis = tap.skeleton_at_capture.basis.orthonormalized()
			var face: Basis = hw.basis.orthonormalized() * face_rest
			var mouth: Vector3 = hw.origin + face * (MOUTH_FROM_HEAD * h)
			var rim: Vector3 = g.global_transform * Vector3(0.0, GoldTownChamber._aabb_of(g).size.y, 0.0)
			var d: float = rim.distance_to(mouth)
			if d < 0.06:
				bull_tip = maxf(bull_tip, -g.global_basis.y.normalized().dot(Basis(Vector3.UP, bull.rotation.y) * Vector3.BACK))
				sip_clear = minf(sip_clear, hand_r.distance_to(hero.rifle.global_position))
				grip_sip = minf(grip_sip, hand_l.distance_to(g.global_position))
			rim_best = minf(rim_best, d)
			if glass_prev.is_finite():
				glass_step = maxf(glass_step, g.global_position.distance_to(glass_prev))
			glass_prev = g.global_position
	leaves = c.get_beat_name() == "MINISTER2"
	c.step(1.0 / 60.0)
	await get_tree().process_frame
	leave_grip = _seg(hero.rifle, tap.world(rh).origin) + _seg(hero.rifle, tap.world(lh).origin)
	check("Lil Blunt's glass tips toward him: its open top turns to the eye", tip > 0.5, "camera-space up.z %.2f" % tip)
	check("...and never pours away from him", tip_away > -0.02, "%.2f" % tip_away)
	check("...in his own gloved hand", glove)
	check("...the glove is whole inside where it closes round the glass", lined)
	check("Inferno lays his rifle flat on the bar, on the wood", on_bar and bar_gap < 0.01, "gap %.3f m" % bar_gap)
	check("...with one sound, from the rifle, on the frame it lands", sounds.size() == 1 and absf(sound_t - contact_t) <= 0.05, "%d sounds, sound %.2f s, contact %.2f s" % [sounds.size(), sound_t, contact_t])
	check("...and it lies still while he drinks", on_bar and rifle_still < 0.005, "%.3f m" % rifle_still)
	check("the rifle is never invisible in the whole scene", hidden == 0, "%d frames" % hidden)
	check("he drinks: the rim comes to his mouth", rim_best < 0.06, "%.3f m" % rim_best)
	check("...the glass tips toward him", bull_tip > 0.5, "%.2f" % bull_tip)
	check("...his hand is at the glass", grip_sip < 0.40, "%.2f m wrist to glass" % grip_sip)
	check("...and his other hand is off the rifle", sip_clear < INF and sip_clear > 0.30, "%.2f m" % sip_clear)
	check("his glass never jumps", glass_step < 0.08, "%.3f m a frame" % glass_step)
	check("both glasses stand on the bar at the end", c._glass.visible and c._glass2 != null and absf(c._glass2.global_position.y - _saloon(Vector3(0.0, 1.2, 0.0)).y) < 0.01 and c._glass2.global_basis.y.y > 0.99)
	check("he leaves with the rifle in both hands", leaves and hero.rifle.visible and leave_grip < 0.60, "%s, wrists %.2f m from the rifle" % [c.get_beat_name(), leave_grip])
	# --- left early: from any point of the scene the rifle is in his hands again
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = _saloon(Vector3(0.9, 0.0, -7.2))
	c._bull_route([_saloon((c.get_script() as Script).get_script_constant_map().get("BULL_AT_BAR", Vector3(0.8, 0.0, -7.8)))], 1.4)
	for i in 60 * 6:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	var was_down: bool = hero.has_method("rifle_at_bar") and hero.call("rifle_at_bar")
	c._advance_to(GoldTownChamber.Beat.MINISTER2)
	for i in 3:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	leave_grip = _seg(hero.rifle, tap.world(rh).origin) + _seg(hero.rifle, tap.world(lh).origin)
	check("the scene cut short: his rifle is back in his hands", was_down and not hero.call("rifle_at_bar") and hero.rifle.visible and leave_grip < 0.60, "%.2f m" % leave_grip)
	print("EP2_BAR_DRINK: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _lowest(root: Node3D) -> float:
	var low := INF
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = (mi as MeshInstance3D).global_transform
		for v in (mi as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			low = minf(low, (xf * v).y)
	return low


## Metres from `p` to the rifle's long axis.
func _seg(rifle: Node3D, p: Vector3) -> float:
	var l: Vector3 = rifle.global_transform.affine_inverse() * p
	return (rifle.global_transform.basis * (l - Vector3(0.0, 0.05, clampf(l.z, -0.6, 0.6)))).length()
