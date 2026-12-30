extends Node
## Gate: no bear of the woods just drops dead. Inferno's round kills only a bear Lil Blunt can see; its streak, the bear's cry and the
## words on the screen say whose shot it was; a bear that was already dead lies still from the first frame.
##   godot --headless --path . res://tests/ep2_inferno_kill_seen_test.tscn
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _woods() -> WoodsQuadChamber:
	var w: WoodsQuadChamber = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.set_process(false)
	return w


## Lil Blunt 15 to 30 m from her with nothing between, looking at her (or with his back to her).
func _stand(w: WoodsQuadChamber, br: Ep2BearBrain, looking: bool) -> bool:
	var her: Vector3 = br.actor.position
	for far in [30.0, 25.0, 20.0, 15.0]:
		for k in 72:
			w._player_pos = her + Vector3(sin(TAU * k / 72.0), 0.0, cos(TAU * k / 72.0)) * far
			w._look_yaw = atan2(her.x - w._player_pos.x, her.z - w._player_pos.z)
			if w._bear_in_his_sight(br):
				w._look_yaw += 0.0 if looking else PI
				return true
	return false


## Inferno turns to her, brings the rifle up and fires once; then the round lands.
func _round(w: WoodsQuadChamber, br: Ep2BearBrain) -> bool:
	var hero: Ep2BullHero = w._bull.get_node("BullHero") as Ep2BullHero
	var fired := false
	for i in 300:
		w._bull.face_point(w._bear_chest(br))
		hero.aim_at(w._bear_chest(br))
		w._bull.step(1.0 / 60.0)
		await get_tree().process_frame
		fired = w._bull_fire_at(br, 1.0)
		if fired:
			break
	for i in 12:
		w._tick_bull_rounds(1.0 / 60.0)
	return fired


func _tracers(w: WoodsQuadChamber) -> int:
	return w._visuals.get_children().filter(func(n: Node) -> bool: return str(n.name).contains("Tracer")).size()


func _ready() -> void:
	var w := _woods()
	await get_tree().process_frame
	var hattie: Ep2BearBrain = w.get_bear("Hattie")
	var her: Vector3 = hattie.actor.position
	w._bull.position = her + Vector3(-12.0, 0.0, 0.0)
	check("there is a clear place to watch her from", _stand(w, hattie, false))
	var hp: int = hattie.hp
	check("with the rifle in the carry nothing goes off and nobody is hurt", not w._bull_fire_at(hattie, 1.0) and w.get_bull_shots() == 0)
	for i in 12:
		w._tick_bull_rounds(1.0 / 60.0)
	check("...not a moment later either", hattie.hp == hp and _tracers(w) == 0)
	for i in 12:
		await _round(w, hattie)
	check("Inferno never kills Hattie behind Lil Blunt's back", not hattie.is_dead() and w.get_bull_shots() == 12, "%d rounds" % w.get_bull_shots())
	check("...his misses are seen to go wide", _tracers(w) > 0)
	w._player_pos = her + Vector3(0.0, 0.0, -90.0)
	w._look_yaw = 0.0
	await _round(w, hattie)
	check("...nor when she is too far off to make out", not hattie.is_dead())

	_stand(w, hattie, true)
	var before: int = _tracers(w)
	await _round(w, hattie)
	check("he can kill her while Lil Blunt looks on", hattie.is_dead())
	check("...the round is seen in the air", _tracers(w) == before + 1)
	check("...and the screen says who shot her", w._hud != null and str(w._hud.toast_text) == "INFERNO SHOT HATTIE", str(w._hud.toast_text) if w._hud != null else "no hud")
	w._noise(her, 200.0, "bull_shot")
	check("...and no scolding for a noise Inferno made", w._hud != null and str(w._hud.toast_text).begins_with("INFERNO") and w.get_noise_hits() == 0, str(w._hud.toast_text))
	check("...it is not put down to Lil Blunt", str(hattie.get_meta("killed_by", "")) == "bull")

	var barn: Ep2BearBrain = w.get_bear("Professor Barnaby")
	w._player_pos = barn.actor.position + Vector3(0.0, 0.0, 6.0)
	w._look_yaw = 0.0
	for i in 3:
		await _round(w, barn)
	check("a bear almost on Lil Blunt's back can be saved from", barn.is_dead())

	check("her body is remembered", w.armory.corpses.has("woods:%d" % w._bears.find(hattie)))
	w.free()
	_corpse_lies()
	print("INFERNO KILL SEEN: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


func _corpse_lies() -> void:
	var a: Ep2Actor = Ep2BearKit.make_bear(_pen(), Vector3.ZERO, 2.05)
	if a.anim == null:
		check("the bear's clips are in the pack", false)
		return
	Ep2BearKit.lie_dead(a)
	a.anim.advance(0.0)
	var head: int = a.skeleton.find_bone("Head")
	var first: Vector3 = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(head).origin
	a.anim.advance(1.5)
	var later: Vector3 = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(head).origin
	check("a bear found dead is on the ground at once", first.y < 0.9, "head %.2f m up" % first.y)
	check("...and does not fall again", first.distance_to(later) < 0.08, "%.2f m" % first.distance_to(later))


func _pen() -> Node3D:
	var pen := Node3D.new()
	add_child(pen)
	return pen
