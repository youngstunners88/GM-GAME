extends Node
## Founder 2026-11-05: the Borchardt "far too small" beside the Golden Remington; the Sharps "blocks the view" shouldered. Guards the fix: the pistol is real size in its file and held by the
## Remington's own hand, no smaller than the Remington, and the Sharps wears a period telescopic sight whose one aiming rule (Ep2ArmoryState.aimed_fov) every first-person room reads.
## Run: godot --headless --path . tests/ep2_weapon_consistency_test.tscn

const ROOMS := ["res://src/episode2/chamber/interlude_base.gd", "res://src/episode2/chamber/lake_trail.gd", "res://src/episode2/chamber/smelting_facility.gd"]
## From the web of his hand to the underside of the little finger, glove metres.
const FIST_TALL := 0.24
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  [PASS] ", label)
	else:
		failures += 1
		print("  [FAIL] ", label, " ", detail)


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	var inv: Transform3D = node.global_transform.affine_inverse()
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b: AABB = (inv * m.global_transform) * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _ready() -> void:
	_test_borchardt()
	_test_sharps_model()
	await _test_scope_rule()
	_test_shop()
	print("EP2_WEAPON_CONSISTENCY: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(0 if failures == 0 else 1)


func _test_borchardt() -> void:
	print("-- THE BORCHARDT")
	var gun: Node3D = (load(Ep2Extras.BORCHARDT_GUN) as PackedScene).instantiate() as Node3D
	add_child(gun)
	var bb: AABB = _bounds(gun)
	check("the file is the real pistol, gun only: 0.355 m long, muzzle +Z, the bore on y = 0 (the stranger draws this same file)", absf(bb.size.z - 0.355) < 0.005 and bb.end.z > 0.2 and bb.position.y < -0.1, str(bb))
	gun.free()
	check("the stranger's fist still closes on the grip", GoldTownChamber.OPP_GUN_GRIP.y < -0.05 and GoldTownChamber.OPP_GUN_GRIP.y > -0.15)
	var view: Node3D = Ep2ArmoryGunView.make(Ep2ArmoryState.BORCH)
	add_child(view)
	var rem: Node3D = Ep2RemingtonView.make_held()
	add_child(rem)
	var view_gun: Node3D = view.get_node("Gun")
	var seen: AABB = _bounds(view_gun)
	var rem_len: float = _bounds(rem).size.z
	var scaled: float = seen.size.z * view_gun.scale.z
	check("first person it is not smaller than the Remington (%.3f vs %.3f m), on the view only" % [scaled, rem_len], scaled >= rem_len * 0.95)
	var hand: Node3D = view.get_node_or_null("Hands/GunHand")
	var fist: Vector3 = hand.transform * Ep2ArmoryGunView.HAND_FIST if hand != null else Vector3.INF
	var rem_fist: Vector3 = Ep2RemingtonView.FOUNDER_OFFSET + Basis(Vector3.UP, Ep2RemingtonView.FOUNDER_TURN) * Ep2ArmoryGunView.HAND_FIST
	check("it is held by the Remington's own glove, full size, the fist in the Remington's own place", hand != null and hand.scale.is_equal_approx(Vector3.ONE)
		and fist.distance_to(rem_fist) < 0.015, "%.3f m apart" % fist.distance_to(rem_fist))
	check("it is three of his fists long, as in his picture (founder_borchardt_glove_forearm.jpg)", absf(scaled / FIST_TALL - 3.0) < 0.2, "%.2f" % (scaled / FIST_TALL))
	# H3 (FIX THE SHIT 3, founder 2026-12-12 "Why did you fucking change the bordchart"): the 2026-12-09 swap to the held C93 file was made
	# while his pick (Q-G3, board g3_which_borchardt.jpg) was still open. Put back; it stays this gun until he names another.
	check("H3: first person is the Borchardt he had before 2026-12-09 (the gun file in the Remington's glove), not the held-C93 swap",
		view_gun.scene_file_path != "res://src/episode2/extras/armory/showcase/borchardt_held.glb" and not view.get_meta("founder_held", false)
		and view.get_node_or_null("Hands/GunHand") != null, view_gun.scene_file_path)
	check("gun and arm are the Remington's full size, not a keychain", hand != null and _bounds(hand).size.x > 0.7 or hand != null and _bounds(hand).size.z > 0.7)
	var eye: Vector3 = view.get_meta("ads_cam")
	var low: float = rad_to_deg(atan2(eye.y - fist.y, fist.z - eye.z))
	check("aimed, his fist stays well under the centre", low > 25.0 and low < 40.0, "%.0f degrees below it" % low)
	check("the carry is the Remington's", is_equal_approx(Vector3(view.get_meta("hip_rotation")).y, PI + 0.28))
	view.free()
	rem.free()


func _test_sharps_model() -> void:
	print("-- THE SHARPS")
	var view: Node3D = Ep2ArmoryGunView.make(Ep2ArmoryState.BUFF)
	add_child(view)
	var gun: Node3D = view.get_node("Gun")
	var bb: AABB = _bounds(gun)
	check("the rifle is 1.21 m long, gun only, muzzle +Z", absf(bb.size.z - 1.21) < 0.01 and bb.end.z > 0.7, str(bb))
	# 2026-11-23: the founder's Sharps Improved is the one master; its own brass tube cut to 0.24 m, the eyepiece 10 cm ahead of the aimed eye
	check("it carries the founder's telescopic sight on its mount", gun.find_child("ScopeTube*", true, false) != null and gun.find_child("ScopeMount*", true, false) != null)
	var tube: MeshInstance3D = gun.find_child("ScopeTube*", true, false) as MeshInstance3D
	if tube != null:
		var tb: AABB = (gun.global_transform.affine_inverse() * tube.global_transform) * tube.get_aabb()
		var length: float = tb.size.z
		check("the tube is a short period sight, 0.20 - 0.25 m (founder: the long one was too long)", length > 0.20 and length <= 0.25, str(length))
		var eye: Vector3 = view.get_meta("ads_cam")
		var axis_y: float = tb.get_center().y
		var clear: float = tb.position.z - eye.z
		check("the aimed eye is on the tube's axis, 8 - 12 cm behind the eyepiece (3 cm 'would take a person's eye out')", absf(eye.y - axis_y) < 0.006 and clear >= 0.08 and clear <= 0.12, "%s axis %.4f clear %.3f" % [str(eye), axis_y, clear])
		check("the tube clears the rifle (its underside over the receiver)", tb.position.y > 0.035, str(tb))
	check("no pitched-up aim: the view looks level down the tube", not view.has_meta("ads_rotation") or is_equal_approx(Vector3(view.get_meta("ads_rotation")).x, 0.0))
	check("the view says it is scoped", view.get_meta("scoped", false))
	# his ONE pair of gloves on every pose (design/ep2/lil_blunt/HANDS_AND_ARMS_design.md), whole, with his bare forearm: no sleeve, and no
	# pieces of another rifle lying over this one
	var right: Node3D = view.get_node_or_null("Hands/GunHand")
	var left: Node3D = view.get_node_or_null("Hands/GunHandLeft")
	check("his two gloves hold the Sharps", right != null and left != null and view.get_node("Hands").get_child_count() == 2)
	var a: Dictionary = Ep2ArmoryGunView.ANCHORS[Ep2ArmoryState.BUFF]
	for pair in [[right, a["grip"], 0.06, "the trigger glove is on the wrist"], [left, a["fore"], 0.05, "the support glove closes on the fore-end"]]:
		var hand: Node3D = pair[0]
		if hand == null:
			continue
		var near := 9.0
		for mi in hand.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "ForearmSkin":
				continue
			var xf: Transform3D = view.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
			for f in (mi as MeshInstance3D).mesh.get_faces():
				near = minf(near, (xf * f).distance_to(pair[1]))
		check("%s (%.3f m)" % [pair[3], near], near < float(pair[2]))
		check("bare forearm, no sleeve, no negative scale", hand.get_node_or_null("ForearmSkin") != null and hand.find_child("ArmSleeve", true, false) == null
			and hand.transform.basis.determinant() > 0.0)
	view.free()
	# one file: the case and Rich's hand load the held rifle itself
	check("the lit case and Rich's hand load the same Sharps file as Lil Blunt's hands", preload("res://src/episode2/actors/ep2_armory_pose.gd").SHARPS == Ep2Extras.SHARPS_SCOPED and str(Ep2ArmoryShop.WEAPON_TABS[0]["model"]) == Ep2Extras.SHARPS_SCOPED)
	var rich: Node3D = (load(Ep2Extras.SHARPS) as PackedScene).instantiate() as Node3D
	add_child(rich)
	var rb: AABB = _bounds(rich)
	check("the low-LOD Sharps is the same gun: scoped, real length, laid muzzle +x like the case's other long guns", rb.end.y > 0.10 and absf(rb.size.x - 1.21) < 0.02, str(rb))
	rich.free()


func _test_scope_rule() -> void:
	print("-- ONE AIMING RULE")
	var st := Ep2ArmoryState.post_hideout()
	st.acquire(Ep2ArmoryState.BUFF)
	st.acquire(Ep2ArmoryState.REM)
	st.select(Ep2ArmoryState.REM)
	check("every other gun still aims at the room's 58", is_equal_approx(Ep2ArmoryState.aimed_fov(st, 1.0, 78.0, 58.0), 58.0))
	check("every other gun keeps its look speed", is_equal_approx(Ep2ArmoryState.aimed_look_scale(st, 1.0, 58.0), 1.0))
	st.select(Ep2ArmoryState.BUFF)
	var scoped: float = Ep2ArmoryState.aimed_fov(st, 1.0, 78.0, 58.0)
	var zoom: float = tan(deg_to_rad(29.0)) / tan(deg_to_rad(scoped * 0.5))
	check("the Sharps zooms at least 2x past the normal aimed view (%.2fx, fov %.0f)" % [zoom, scoped], zoom >= 2.0 and scoped >= 26.0 and scoped <= 30.0)
	check("at the hip it is the normal view", is_equal_approx(Ep2ArmoryState.aimed_fov(st, 0.0, 78.0, 58.0), 78.0))
	check("mouse look slows with the zoom", absf(Ep2ArmoryState.aimed_look_scale(st, 1.0, 58.0) - scoped / 58.0) < 0.001)
	check("no armory state (the hideout before the lesson) is the normal view", is_equal_approx(Ep2ArmoryState.aimed_fov(null, 1.0, 78.0, 58.0), 58.0))
	var sharps: Ep2Winchester = st.firearm(Ep2ArmoryState.BUFF)
	sharps.ads = 1.0
	var rem_gun: Ep2Winchester = st.firearm(Ep2ArmoryState.REM)
	rem_gun.ads = 1.0
	# F10 (founder 2026-12-06): iron sights tightened (0.62 -> 0.16 deg) so an aimed rifle hits what the reticle covers at range; the scope
	# stays the tightest by a wide margin
	check("through the scope the round goes where the reticle is (under 0.1 degree, a pixel or two), far tighter than iron sights",
		sharps.spread_deg(false, false) < 0.1 and rem_gun.spread_deg(false, false) > sharps.spread_deg(false, false) * 2.5, "scope %.3f, irons %.3f" % [sharps.spread_deg(false, false), rem_gun.spread_deg(false, false)])
	check("the kick is held down at full aim", sharps.kick_rad() < deg_to_rad(sharps.kick_deg) * 0.3)
	sharps.ads = 0.0
	rem_gun.ads = 0.0
	for path in ROOMS:
		var src: String = (load(path) as GDScript).source_code
		check("%s reads the one rule, not its own fov lerp" % path.get_file(), "aimed_fov(armory" in src and not "lerpf(FPS_FOV, FPS_ADS_FOV" in src and not "lerpf(FPS_FOV + _fov_extra, FPS_ADS_FOV" in src)
	print("-- THE VIEW AND THE LENS")
	var cam := Camera3D.new()
	add_child(cam)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	vm.bind_armory(st)
	vm.attach(cam)
	st.select(Ep2ArmoryState.BUFF)
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("at the hip the rifle is in his hands and no lens is drawn", vm.rifle.visible and vm.scope_k() == 0.0)
	vm.set_aim(true)
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("shouldered, the rifle is away and the lens is full: nothing covers the target", not vm.rifle.visible and vm.scope_k() == 1.0)
	vm.set_aim(false)
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("released, the rifle is back", vm.rifle.visible and vm.scope_k() == 0.0)
	vm.set_aim(true)
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
	vm.set_aim(false)
	st.select(Ep2ArmoryState.REM)
	for i in 3:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("switching away mid-scope leaves no lens, and the Remington shows", vm.scope_k() == 0.0 and vm.rifle.visible)
	st.select(Ep2ArmoryState.BUFF)
	vm.set_shown(false)
	check("a director shot still hides it", not vm.rifle.visible)
	vm.set_shown(true)
	vm.free()
	cam.free()
	var hud := Ep2FpsHud.new()
	add_child(hud)
	await get_tree().process_frame
	hud.objective = "OBJECTIVE ON THE LENS"
	hud.toast("TOAST ON THE LENS", 2.0)
	hud.bind_armory(st)
	hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	check("without the lens the objective is written (the guard below means something)", hud.drawn_texts.has("OBJECTIVE ON THE LENS"), str(hud.drawn_texts))
	hud.scope = 1.0
	hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	check("on the lens: no objective, toast, gun name or weapon card", not hud.drawn_texts.has("OBJECTIVE ON THE LENS") and not hud.drawn_texts.has("TOAST ON THE LENS") and not hud.drawn_texts.has(Ep2ArmoryState.NAMES[st.equipped]) and not hud._quick.visible, str(hud.drawn_texts))
	hud.free()


func _test_shop() -> void:
	print("-- RICH & UTAH")
	var sold: Dictionary = Ep2ArmoryState.shop_item("sniper")
	check("the row keeps its story id, name and price, and now says telescopic sight", str(sold.get("id", "")) == "sniper" and "SHARPS 1874" == str(sold.get("name", "")) and int(sold.get("price", 0)) == 3 and "TELESCOPIC" in str(sold.get("note", "")) and not "LADDER" in str(sold.get("note", "")), str(sold))
	check("eight weapon tabs: the seven guns and his pickaxe", Ep2ArmoryShop.WEAPON_TABS.size() == 8)
	var tab: Dictionary = Ep2ArmoryShop.WEAPON_TABS[0]
	check("the Sharps tab shows the scoped model", str(tab["label"]) == "SHARPS" and Ep2Extras.has(str(tab["model"])))
	var piece: Node3D = (load(str(tab["model"])) as PackedScene).instantiate() as Node3D
	add_child(piece)
	var bb: AABB = _bounds(piece)
	check("the case model is the held rifle, real length", absf(bb.size.z - 1.21) < 0.02, str(bb))
	piece.free()
	check("the Gatling is still never stock", Ep2ArmoryState.shop_item("gatling").is_empty())
