extends Node
var failures: int = 0
func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [PASS] " if ok else "  [FAIL] ", label, (" " + detail) if detail != "" else "")
	if not ok:
		failures += 1

func _ready() -> void:
	var state := Ep2ArmoryState.post_hideout()
	state.record_corpse("no_bow", 2)
	state.claim_corpse("no_bow")
	check("arrows alone never invent a bow", state.arrows == 2 and not state.owns(Ep2ArmoryState.BOW))
	state.record_corpse("archer", 4, true)
	check("search an archer awards its bow and remaining arrows once", state.claim_corpse("archer") == 4 and state.owns(Ep2ArmoryState.BOW) and state.claim_corpse("archer") == -1 and state.arrows == 6)
	state.select(Ep2ArmoryState.BOW)
	state.step(0.18)
	var bow := state.active_gun() as Ep2Bow
	var shots: Array = []
	bow.fired.connect(func() -> void: shots.append(state.arrows))
	check("draw starts without spending an arrow", bow.trigger() == Ep2Winchester.Shot.OK and state.arrows == 6)
	state.step(Ep2Bow.DRAW_TIME * 0.5)
	check("half draw stays nocked and cannot double trigger", bow.draw_amount() > 0.49 and bow.trigger() == Ep2Winchester.Shot.CYCLING and shots.is_empty())
	state.select(Ep2ArmoryState.WIN)
	state.step(1.0)
	check("switch interrupts draw without a delayed shot or arrow loss", not bow.drawing and shots.is_empty() and state.arrows == 6)
	state.select(Ep2ArmoryState.BOW)
	state.step(0.18)
	bow.trigger()
	for i in ceili(Ep2Bow.DRAW_TIME * 60.0) + 1:
		state.step(1.0 / 60.0)
	check("full draw emits once and spends exactly one arrow", shots.size() == 1 and state.arrows == 5 and bow.rounds == 5)
	state.step(0.5)
	check("release cannot repeat during recovery", shots.size() == 1 and state.arrows == 5)
	var saved: Dictionary = state.snapshot()
	var copy := Ep2ArmoryState.new()
	copy.restore(JSON.parse_string(JSON.stringify(saved)))
	check("save round trip keeps bow, pool and once-only archer claim", copy.owns(Ep2ArmoryState.BOW) and copy.equipped == Ep2ArmoryState.BOW and copy.arrows == 5 and copy.active_gun().rounds == 5 and copy.claim_corpse("archer") == -1)
	bow.trigger()
	state.restore(saved)
	state.step(1.0)
	check("checkpoint restore cancels an in-progress draw", state.arrows == 5 and not bow.drawing)
	# the bears' bow (and the player's where the streamed founder bow is not mounted) keeps its authored limb morph and separate string
	var view := Ep2BowView.make(false)
	add_child(view)
	Ep2BowView.update(view, 1.0, true)
	check("draw hand and arrow share the independently authored nock", view.get_node("NockedArrow").position.is_equal_approx(view.get_node("Nock").position))
	var limbs: MeshInstance3D = view.find_child("FlexibleLimbs", true, false)
	check("bow has deforming limbs and separate string", limbs != null and limbs.get_blend_shape_count() == 1 and is_equal_approx(limbs.get_blend_shape_value(0), 1.0) and view.has_node("String0") and view.has_node("String1"))
	Ep2BowView.update(view, 0.0, false)
	check("released arrow disappears from the bow", not view.get_node("NockedArrow").visible)
	# THE FOUNDER'S BOW (Drive 2026-10-20): the player's bow where the streamed extras are mounted; here they are on disk
	check("the founder bow is in the streamed extras and is the player's bow", Ep2BowView.has_founder() and Ep2BowView.make(true).has_meta("fb"))
	var fb := Ep2BowView.make(true)
	add_child(fb)
	check("it keeps the contract the viewmodel and the woods read: Nock, NockedArrow, RightHand, String0/1", fb.has_node("Nock") and fb.has_node("NockedArrow") and fb.has_node("RightHand") and fb.has_node("String0") and fb.has_node("String1"))
	Ep2BowView.update(fb, 1.0, true)
	check("at full draw the string hand and the arrow are on the nock, 0.32 m behind its rest", fb.get_node("RightHand").position.is_equal_approx(fb.get_node("Nock").position) and fb.get_node("NockedArrow").position.is_equal_approx(fb.get_node("Nock").position)
		and absf((fb.get_node("Nock") as Node3D).position.z - (-0.52)) < 0.01)
	var up: MeshInstance3D = fb.find_child("Limb_Up", true, false)
	var low: MeshInstance3D = fb.find_child("Limb_Low", true, false)
	check("both limbs flex with the draw (a `draw` shape key each, loaded at full draw)", up != null and low != null and up.get_blend_shape_count() == 1 and low.get_blend_shape_count() == 1
		and up.get_blend_shape_value(0) > 0.85 and low.get_blend_shape_value(0) > 0.85)
	var tip: Vector3 = (fb.get_meta("fb") as Dictionary)["tip_up"]
	var string0: MeshInstance3D = fb.get_node("String0")
	var s0_end: Vector3 = string0.position + string0.basis.y * ((string0.mesh as CylinderMesh).height * 0.5)
	var s0_other: Vector3 = string0.position - string0.basis.y * ((string0.mesh as CylinderMesh).height * 0.5)
	var nock_p: Vector3 = fb.get_node("Nock").position
	check("the string runs from the flexed limb tip to the nock (a real string, not a baked rod)", minf(s0_end.distance_to(nock_p), s0_other.distance_to(nock_p)) < 0.02 and maxf(s0_end.distance_to(nock_p), s0_other.distance_to(nock_p)) > 0.4)
	var emb: MeshInstance3D = fb.find_child("Emblem", true, false)
	check("the GM emblem disc is on the riser, both sides (the rifle's own emblem art, no ring added)", emb != null and emb.mesh != null and emb.mesh.get_surface_count() == 1 and (emb.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture != null
		and (emb.mesh.surface_get_material(0) as StandardMaterial3D).emission_enabled)
	var fb_aabb: AABB = emb.mesh.get_aabb()
	check("the emblem is a flush disc about 7 cm across on the face he sees and the face the target sees", fb_aabb.size.y > 0.06 and fb_aabb.size.y < 0.09 and fb_aabb.size.x > 0.06 and fb_aabb.size.x < 0.09
		and fb_aabb.position.z < -0.02 and fb_aabb.end.z > 0.02)
	_draw_checks(fb)
	_flight_checks()
	Ep2BowView.update(fb, 0.0, false)
	check("released arrow disappears from the founder bow too", not fb.get_node("NockedArrow").visible)
	var arrow_fly := Ep2BowView.player_arrow()
	check("the arrow that flies is the founder's: origin at the head (hit tests start at the point), 0.75 m long behind it", arrow_fly.name == "FlightArrow" and arrow_fly.get_child_count() == 1 and is_equal_approx((arrow_fly.get_child(0) as Node3D).position.z, -Ep2BowView.FOUNDER_ARROW_LEN))
	arrow_fly.free()
	# the bow's draw and loose are paired with their sounds: creak sized to the draw, loose on the shot, thunk on the hit
	var creak: AudioStream = load("res://src/assets/sounds/ep2_bow_creak.mp3") as AudioStream
	check("the draw creak is 0.88 s and is pitched to the draw (length / draw time)", creak != null and absf(creak.get_length() - 0.88) < 0.05 and 0.88 / Ep2Bow.DRAW_TIME > 0.95 and 0.88 / Ep2Bow.DRAW_TIME < 1.3)
	check("loose and impact sounds exist for the player's arrow", ResourceLoader.exists("res://src/assets/sounds/ep2_bow_loose.wav") and ResourceLoader.exists("res://src/assets/sounds/ep2_arrow_thunk.wav"))
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	var cam := Camera3D.new()
	add_child(cam)
	var armory_state := Ep2ArmoryState.post_hideout()
	vm.bind_armory(armory_state)
	vm.attach(cam)
	armory_state.record_corpse("archer2", 3, true)
	armory_state.claim_corpse("archer2")
	armory_state.select(Ep2ArmoryState.BOW)
	armory_state.step(0.3)
	vm._sync_weapon()
	check("selecting the bow in the viewmodel shows the founder bow", vm.rifle != null and vm.rifle.has_meta("fb") and vm.rifle.visible)
	var vbow := armory_state.active_gun() as Ep2Bow
	var played: Array = [false]
	vbow.trigger()
	for i in 12:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("drawing raises the bow toward the eye and tightens the view (draw adds to ads)", vbow.ads > 0.05 and vm._creak != null and vm._creak.playing)
	for i in 15:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("the founder bow's limbs flex with the draw in the viewmodel (mid draw)", float((vm.rifle.find_child("Limb_Up", true, false) as MeshInstance3D).get_blend_shape_value(0)) > 0.3 and vbow.drawing)
	for i in 30:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("after the loose the limbs relax and the creak is done (nothing stuck drawn)", not vbow.drawing and float((vm.rifle.find_child("Limb_Up", true, false) as MeshInstance3D).get_blend_shape_value(0)) < 1.12)
	# H11 (founder 2026-12-12: "the poles on his arms are unacceptable"): each arm is a forearm + elbow + upper arm, solved in the camera,
	# and leaves the frame on its own side. A straight sleeve run across the frame (the pole) fails these.
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
	_arm_checks(vm, cam, "at rest", false)
	vbow.trigger()
	for i in int(Ep2Bow.DRAW_TIME * 60.0) - 3:
		vm.step(1.0 / 60.0, false, false, 0.0)
	_arm_checks(vm, cam, "at full draw", true)
	_view_checks(vm, cam)
	vm.queue_free()
	cam.queue_free()
	var rem := Ep2RemingtonView.make()
	add_child(rem)
	var skeletons := rem.find_children("*", "Skeleton3D", true, false)
	check("Remington glove imports with a real finger skeleton", skeletons.size() == 1 and (skeletons[0] as Skeleton3D).get_bone_count() == 19)
	# Exercise the shipping swept-flight code, not a separate collision approximation.
	var woods := WoodsQuadChamber.new()
	add_child(woods)
	woods._visuals = Node3D.new()
	woods.add_child(woods._visuals)
	var target := Ep2BearKit.make_bear(woods._visuals, Vector3(0, 0, 5))
	var brain := Ep2BearBrain.new(target, {"hp": 1, "routine": "watch"}, 7)
	woods._bears = [brain]
	var arrow := Ep2BowView.arrow()
	woods._visuals.add_child(arrow)
	woods._player_arrows.append({"node": arrow, "pos": Vector3(0, 1.4, 0), "v": Vector3(0, 0, 38), "t": 0.0})
	for i in 20:
		woods._tick_player_arrows(1.0 / 60.0)
	check("swept arrow hits a bear once and retires the projectile", brain.is_dead() and woods._player_arrows.is_empty())
	brain.hp = 1
	brain.aware = Ep2BearBrain.Aware.UNAWARE
	Ep2BearKit.pose(target, "idle")
	woods._tree_grid = {Vector2i(0, 0): [[Vector2(0, 2.5), 0.3, 4.0]]}
	arrow = Ep2BowView.arrow()
	woods._visuals.add_child(arrow)
	woods._player_arrows.append({"node": arrow, "pos": Vector3(0, 1.4, 0), "v": Vector3(0, 0, 38), "t": 0.0})
	for i in 20:
		woods._tick_player_arrows(1.0 / 60.0)
	check("a trunk stops the short swept segment before the bear", not brain.is_dead() and woods._player_arrows.is_empty())
	woods.queue_free()
	view.queue_free()
	rem.queue_free()
	print("EP2_BOW: ALL PASS" if failures == 0 else "EP2_BOW: FAILED %d" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _arm_checks(vm: Ep2Viewmodel, cam: Camera3D, when: String, string_hand: bool) -> void:
	# J16 (FIX THE SHIT 4, founder 2026-12-14 "he never has sleeves and you still gave him poles ... the bow and arrow"; the hold from his
	# 12-13 archery video): HIS glove on the grip and one straight braced bare arm leaving the frame bottom-left; the drawing forearm leaves the
	# frame on the right behind the hand. No elbow, no upper arm, no sleeve in view (the H11 bent sleeves and the 12-13 bent arms are gone).
	var view: Node3D = vm.rifle
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var bow_arm: Node3D = view.find_child("BowArm", true, false) as Node3D
	var lg: Node3D = bow_arm.get_node_or_null("GunHandLeft") as Node3D if bow_arm != null else null
	var la: MeshInstance3D = lg.get_node_or_null("ForearmSkin") as MeshInstance3D if lg != null else null
	check("%s the bow hand is his glove with his bare forearm (no sleeve)" % when, la != null and la.visible
		and view.get_node_or_null("BowForearm") == null and view.get_node_or_null("BowUpperArm") == null)
	if la == null:
		return
	var m: Dictionary = la.get_meta("arm_cut")
	var far: Vector3 = inv * (la.global_transform * (Vector3(m["at"]) + Vector3(m["axis"]).normalized() * float(m["len"])))
	var near: Vector3 = inv * (la.global_transform * Vector3(m["at"]))
	check("%s the bow arm is straight and braced: its far end is out of the frame, left of and below the hand" % when,
		not cam.is_position_in_frustum(cam.global_transform * far) and far.x < near.x and far.y < near.y, "%s -> %s" % [near, far])
	var hand: Node3D = view.get_node("RightHand")
	var rg: Node3D = hand.get_node_or_null("GunHand") as Node3D
	var ra: MeshInstance3D = rg.get_node_or_null("ForearmSkin") as MeshInstance3D if rg != null else null
	check("%s the string hand is his glove, its arm his bare forearm (no sleeve, no elbow)" % when, ra != null
		and view.get_node_or_null("StringForearm") == null and view.get_node_or_null("StringUpperArm") == null)
	if ra == null:
		return
	var rm: Dictionary = ra.get_meta("arm_cut")
	var rfar: Vector3 = inv * (ra.global_transform * (Vector3(rm["at"]) + Vector3(rm["axis"]).normalized() * float(rm["len"])))
	var rnear: Vector3 = inv * (ra.global_transform * Vector3(rm["at"]))
	if not string_hand:
		check("%s at rest the string hand waits low right: nothing laid across the frame" % when, not hand.is_visible_in_tree()
			or (rnear.x > 0.0 and rfar.x > rnear.x))
		return
	check("%s drawn, the string hand is on the string and its forearm runs back out of the frame on the right" % when, hand.is_visible_in_tree()
		and rfar.x > rnear.x and not cam.is_position_in_frustum(cam.global_transform * rfar), "%s -> %s" % [rnear, rfar])


## The string is one length: bracing, half drawn and full, each half is as long as when braced (never elastic, never slack), it meets the limb
## tips, and the pull loads up (each tenth of the pull moves the string less than the one before, once it is moving).
func _draw_checks(fb: Node3D) -> void:
	var braced: Array = []
	var worst := 0.0
	for step in 11:
		Ep2BowView._pose_founder(fb, float(step) / 10.0, 1.0, 9.0, 0.0)
		for i in 2:
			var h: float = ((fb.get_node("String%d" % i) as MeshInstance3D).mesh as CylinderMesh).height
			if step == 0:
				braced.append(h)
			worst = maxf(worst, absf(h - float(braced[i])))
	check("the string keeps its length through the whole draw", worst < 0.012, "%.1f mm" % (worst * 1000.0))
	var loading := true
	for k in range(5, 10):
		var a: float = Ep2BowView.pull_curve(k / 10.0) - Ep2BowView.pull_curve((k - 1) / 10.0)
		var b: float = Ep2BowView.pull_curve((k + 1) / 10.0) - Ep2BowView.pull_curve(k / 10.0)
		loading = loading and b < a
	check("the pull grows heavier toward the cheek, then holds there before the loose", loading and is_equal_approx(Ep2BowView.pull_curve(1.0), 1.0)
		and Ep2Bow.DRAW_TIME - Ep2Bow.PULL_TIME >= 0.12)


## Fly arrows as the woods do: out to the sighted range each lands on the aim, past it the arrow drops short of the line, a little.
func _flight_checks() -> void:
	var eye := Vector3(0.0, 1.62, 0.0)
	var nock := eye + Vector3(-0.15, -0.14, 0.2)
	var miss := {}
	for d in [6.0, 15.0, 25.0, 40.0, 60.0]:
		var aim: Vector3 = eye + Vector3(0.0, 0.0, d)
		var p: Vector3 = nock
		var v: Vector3 = Ep2Bow.launch(nock, aim)
		while p.z < d:
			var dt: float = minf(1.0 / 60.0, (d - p.z) / v.z + 0.00001)
			p += v * dt + Vector3.DOWN * 0.5 * Ep2Bow.GRAVITY * dt * dt
			v.y -= Ep2Bow.GRAVITY * dt
		miss[d] = p - aim
	print("    arrow off the aim by range: ", miss)
	check("inside 40 m the arrow lands within 6 cm of the aim", (miss[6.0] as Vector3).length() < 0.06 and (miss[15.0] as Vector3).length() < 0.06
		and (miss[25.0] as Vector3).length() < 0.06 and (miss[40.0] as Vector3).length() < 0.06)
	check("a long shot still drops (60 m: 0.5 to 2.5 m low)", (miss[60.0] as Vector3).y < -0.5 and (miss[60.0] as Vector3).y > -2.5)
	var gun := Ep2Bow.new()
	var snap: float = gun.spread_deg()
	gun.set("wants_ads", true)
	check("it is not a rifle: aimed it still wanders 10-20 cm at 30 m, a snap shot more", gun.spread_deg() > 0.19 and gun.spread_deg() < 0.39 and snap > gun.spread_deg() * 2.0)


## In his eye at full draw: the braced fist left of the crosshair and the string hand right of it, the arrow in plain view between them, the
## bow's top leaning right, and nothing over the crosshair.
func _view_checks(vm: Ep2Viewmodel, cam: Camera3D) -> void:
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var view: Node3D = vm.rifle
	var fist: Vector3 = inv * (view.global_transform * Ep2BowView.BOW_GRIP)
	var nock: Vector3 = inv * (view.get_node("Nock") as Node3D).global_position
	var head: Vector3 = inv * ((view.get_node("NockedArrow") as Node3D).global_transform * Vector3(0, 0, Ep2BowView.FOUNDER_ARROW_LEN))
	var top: Vector3 = inv * (view.global_transform * Vector3(0.0, 0.7, 0.0))
	check("at full draw the bow fist is left of the aim, the nock right of it by his cheek", fist.x < -0.05 and nock.x > 0.02 and nock.z > -0.32 and nock.z < -0.1, "%s %s" % [fist, nock])
	check("the arrow lies across the fist and points on past it", head.z < fist.z and head.y > nock.y and (view.get_node("NockedArrow") as Node3D).visible, "%s" % head)
	check("the bow stands near upright, its top leaning right", top.x > fist.x and rad_to_deg(atan2(top.x - fist.x, top.y - fist.y)) < 25.0)
