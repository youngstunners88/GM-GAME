extends Node
## The stranger's comedy at the draw: he struts to his mark with his boots planted, stretches his neck before the first bell (the bell
## waits), and when he wins he laughs and jigs with the Bitcoin held up before the round is set again. Shot, he does none of it.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 1.0 / 60.0
const SKIN_CM := 14.0                      # the hardest elbow folds; torn skin reads 16 and up
var _fail: int = 0
var _c: GoldTownChamber
var _opp: Ep2TownFolk
var _sk: Skeleton3D
var _ap: AnimationPlayer


func _check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_fail += 1


## One frame of the town with his clip advanced by the same clock.
func _step() -> void:
	_c.step(DT)
	_ap.advance(DT)


func _until(seconds: float, cond: Callable) -> bool:
	for i in int(seconds / DT):
		if cond.call():
			return true
		_step()
	return bool(cond.call())


func _bone(n: String) -> Transform3D:
	return _opp.global_transform * Ep2SpatialFit.to_actor(_sk, _opp) * _sk.get_bone_global_pose(_sk.find_bone(n))


func _head_tilt() -> float:
	return rad_to_deg(_bone("Head").basis.y.normalized().angle_to(Vector3.UP))


func _ready() -> void:
	_c = TOWN.instantiate()
	add_child(_c)
	_c.set_physics_process(false)
	_c.setup(0, [], 0)
	_opp = _c.get_opponent()
	_sk = Ep2SpatialFit.skeleton_of(_opp)
	_ap = _opp.anim_player()
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	await _strut()
	_stretch()
	_gloat()
	_later_loss_and_win()
	_skin()
	print("EP2_STRANGER_COMEDY: %s" % ("ALL PASS" if _fail == 0 else "%d FAILED" % _fail))
	get_tree().quit(1 if _fail else 0)


func _strut() -> void:
	_c._player_pos = GoldTownChamber.DUEL_MARK + Vector3(0.0, 0.0, -6.0)
	_c._advance_to(GoldTownChamber.Beat.SQUARE_UP)
	_until(20.0, func(): return _opp.position.z > 1415.0 and absf(_opp.position.x) < 6.0)
	var strutting: bool = _opp.is_walking() and _opp.current_clip() == "strut"
	var knee_high: float = 0.0
	var slip: float = 0.0
	var sway_min: float = INF
	var sway_max: float = -INF
	var gun_off: float = 0.0
	var was: Dictionary = {}
	for i in 108:
		_step()
		await get_tree().process_frame               # the holstered gun follows the drawn skeleton
		if not _opp.is_walking():
			break
		var thigh: Transform3D = Ep2SpatialFit.to_actor(_sk, _opp) * _sk.get_bone_global_pose(_c._opp_thigh)
		gun_off = maxf(gun_off, (thigh.affine_inverse() * _c.get_revolver().transform).origin.distance_to(_c._opp_thigh_hold.origin))
		var lean: float = rad_to_deg((_opp.global_basis.inverse() * _bone("Spine").basis.y).normalized().signed_angle_to(Vector3.UP, Vector3.BACK))
		sway_min = minf(sway_min, lean)
		sway_max = maxf(sway_max, lean)
		for side in ["Left", "Right"]:
			var foot: Vector3 = _bone(side + "Foot").origin
			var up: float = foot.y - _opp.floor_y()
			knee_high = maxf(knee_high, up)
			if up < 0.145 and was.has(side) and float(was[side].y) - _opp.floor_y() < 0.145:
				slip = maxf(slip, Vector2(foot.x - was[side].x, foot.z - was[side].z).length() / DT)
			was[side] = foot
	_check("he struts to his mark", strutting, _opp.current_clip())
	_check("...throwing his boots up", knee_high > 0.30, "%.2f m at the ankle" % knee_high)
	_check("...rolling from side to side", sway_max - sway_min > 8.0, "%.0f degrees" % (sway_max - sway_min))
	_check("...with a planted boot staying put", slip < 0.45, "worst %.2f m/s against a %.1f m/s walk" % [slip, GoldTownChamber.OPP_STRUT_SPEED])
	_check("...and the Borchardt riding in its holster", gun_off < 0.01, "%.1f cm" % (gun_off * 100.0))


func _stretch() -> void:
	_until(40.0, func(): return not _opp.is_walking() and not _c._sheriff.is_walking())
	_check("he gets to his mark", _opp.position.distance_to(GoldTownChamber.OPP_MARK) < 0.2)
	_c._player_pos = GoldTownChamber.DUEL_MARK
	_check("the draw begins", _until(30.0, func(): return _c.get_beat_name() == "DRAW"))
	_check("he stretches his neck first", _c.is_opp_stretching() and _opp.current_clip() == "neckstretch", _opp.current_clip())
	var left: float = 0.0
	var right: float = 0.0
	var jaw: float = INF
	var close: float = INF
	while _c.is_opp_stretching():
		_step()
		var tip: Vector3 = _opp.global_basis.inverse() * _bone("Head").basis.y.normalized()
		left = maxf(left, rad_to_deg(asin(clampf(tip.x, -1.0, 1.0))))
		right = maxf(right, rad_to_deg(asin(clampf(-tip.x, -1.0, 1.0))))
		jaw = minf(jaw, _bone("LeftHand").origin.distance_to(_bone("Head").origin))
		close = minf(close, _c._camera.fov)
	_check("...far over to one ear and then the other", left > 25.0 and right > 25.0, "%.0f / %.0f degrees" % [left, right])
	_check("...with a hand up at his jaw", jaw < 0.32, "%.2f m" % jaw)
	_check("...seen close", close < 20.0, "fov %.0f" % close)
	_check("the bell waited for him", _c._town_audio.bell_count == 0 and _c.get_draw_state() == "wait")
	_check("then his hand hovers and the bell rings", _until(6.0, func(): return _c.get_draw_state() == "go") and _c._town_audio.bell_count == 1)
	_check("the view and the crosshair are back for the draw", _c._scope_k == 0.0 and _c.get_hud().show_crosshair)


func _gloat() -> void:
	_until(4.0, func(): return _c.get_draw_state() == "lost")
	_check("he wins the first one", _c.get_losses() == 1)
	_check("he starts laughing", _until(1.0, func(): return _c.is_opp_gloating()) and _opp.current_clip() == "gloat")
	var fold: float = 0.0
	var coin_high: float = 0.0
	var coin_early: bool = false
	var black_early: bool = false
	var voices: Dictionary = {}
	var kicks: Dictionary = {}
	while _c.get_draw_state() == "lost":
		_step()
		if _opp.current_clip() != "gloat":
			break
		fold = maxf(fold, rad_to_deg(_bone("Spine").basis.y.normalized().angle_to(Vector3.UP)))
		black_early = black_early or (_c._draw_t < GoldTownChamber.GLOAT_S and _c.get_hud().fade > 0.0)
		if _c._opp_voice != null and _c._opp_voice.stream != null:
			voices[_c._opp_voice.stream.resource_path.get_file()] = true
		if _c.won_coin().visible:
			coin_early = coin_early or _c._gloat_t < GoldTownChamber.OPP_COIN_S
			coin_high = maxf(coin_high, (_bone("LeftHand") * GoldTownChamber.OPP_COIN_AT).y - _bone("Head").origin.y)
			for side in ["Left", "Right"]:
				if _bone(side + "Foot").origin.y - _opp.floor_y() > 0.26:
					kicks[side] = true
	_check("...doubled up", fold > 35.0, "%.0f degrees" % fold)
	_check("...with laughs and a yeehaw out loud", voices.has("man_laugh_a.ogg") and voices.has("man_laugh_b.ogg") and voices.has("cel_yeehaw_m_1.ogg"), str(voices.keys()))
	_check("...then holds the Bitcoin over his head", coin_high > 0.2 and not coin_early, "%.2f m above" % coin_high)
	_check("...and jigs on both legs", kicks.size() == 2, str(kicks.keys()))
	_check("...before the screen goes dark", not black_early)
	_check("the round is set again: Bitcoin away, gun holstered, Lil Blunt on his feet", not _c.won_coin().visible and not _c.is_opp_gloating()
		and _c.get_revolver().get_parent() == _opp and is_equal_approx(_c.eye_height, Ep2Interlude.FPS_EYE_HEIGHT))


func _later_loss_and_win() -> void:
	_check("the next round starts", _until(15.0, func(): return _c.get_draw_state() == "wait"))
	_check("...without a second stretch", not _c.is_opp_stretching())
	_until(10.0, func(): return _c.get_draw_state() == "lost")
	var t: float = 0.0
	var coin: bool = false
	while _c.get_draw_state() == "lost" and t < 12.0:
		_step()
		coin = coin or _c.won_coin().visible
		t += DT
	_check("a second loss is a shorter gloat, still with the Bitcoin", coin and t < GoldTownChamber.GLOAT_S, "%.1f s" % t)
	_until(15.0, func(): return _c.get_draw_state() == "wait")
	_until(10.0, func(): return _c.get_draw_state() == "go")
	_c._player_drawn = true
	var eye: Vector3 = _c._camera.global_position
	var to: Vector3 = _opp.position + Vector3(0.0, 1.3, 0.0) - eye
	_c._look_yaw = atan2(to.x, to.z)
	_c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	_c._fps_camera(DT)
	_c._on_player_shot()
	_check("shot first, he falls", _c.get_draw_state() == "won" and _opp.dead, _c.get_draw_state())
	for i in 120:
		_step()
	_check("...and has nothing to laugh about", not _c.is_opp_gloating() and not _c.won_coin().visible and _opp.current_clip() == "fall")


func _skin() -> void:
	var worst: float = 0.0
	var at: String = ""
	for clip in ["Strut", "NeckStretch", "Gloat"]:
		_ap.play(clip, 0.0)
		for i in 13:
			_ap.seek(_ap.get_animation(clip).length * i / 12.0, true)
			var st: float = Ep2SpatialFit.skin_stretch_cm(_opp)
			if st > worst:
				worst = st
				at = "%s %d/12" % [clip, i]
	_check("no skin torn in the new clips", worst <= SKIN_CM, "worst %.1f cm (%s)" % [worst, at])
