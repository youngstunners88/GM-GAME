extends Node
## Gate: when Inferno shoots a bear his gun goes off, and only then. The real woods run on their own clock (nothing here calls his firing
## code): bears come one after another, also while he is still alarmed from the last one, and a bear runs beside the quad. Every round
## must leave a rifle that is up and pointing at the bear, with a bang, a flash, smoke and a kick, and no bear is hurt before the round.
##   godot --headless --fixed-fps 60 --path . res://tests/ep2_inferno_gun_fires_test.tscn [-- only=foot|ride]
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const ON_BEAR_DEG := 12.0
const DT := 1.0 / 60.0

var checks := 0
var failures := 0
var w: WoodsQuadChamber
var hero: Ep2BullHero
var _t := 0.0
var _hp: Dictionary = {}
var _shots := 0
var _rounds: Array = []            # one Dictionary per round that left the gun
var _hurts: Array = []             # [bear name, seconds since the last round, died]
var _axis_before := Vector3.ZERO   # the barrel one drawn frame earlier
var _mouth_before := Vector3.ZERO
var _stock_before := Vector3.ZERO


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	if only != "ride":
		await _foot()
	if only != "foot":
		await _ride()
	print("EP2_INFERNO_GUN_FIRES: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _open() -> void:
	w = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.debug_invulnerable = true
	w._rng.seed = 1886
	hero = w._bull.get_node("BullHero") as Ep2BullHero
	_t = 0.0
	_shots = w.get_bull_shots()
	_rounds = []
	_hurts = []
	for b in w._bears:
		(b as Ep2BearBrain).actor.position = Vector3(900.0, 0.0, -900.0)
	await get_tree().process_frame


func _close() -> void:
	w.queue_free()
	await get_tree().process_frame


## One drawn frame of the running game, and what could be seen and heard in it.
func _frame() -> void:
	await get_tree().process_frame
	_t += get_process_delta_time()
	var rifle: Node3D = hero.rifle
	var axis: Vector3 = rifle.global_transform.basis.z.normalized()
	var mouth: Vector3 = rifle.global_transform * Ep2BullHero.RIFLE_MUZZLE_LOCAL
	if w.get_bull_shots() > _shots:
		_shots = w.get_bull_shots()
		var off := 180.0
		for b in w._bears:
			var br: Ep2BearBrain = b
			if br.actor.visible and (not br.is_dead() or str(br.get_meta("killed_by", "")) == "bull"):
				var chest: Vector3 = br.actor.global_position + Vector3.UP * br.actor.height_m * 0.6
				off = minf(off, rad_to_deg(_axis_before.angle_to(chest - _stock_before)))
		var bang: AudioStreamPlayer3D = _bang()
		_rounds.append({"t": _t, "off": off, "shown": rifle.is_visible_in_tree(), "axis": _axis_before,
			"bang": bang != null, "bang_off": bang.global_position.distance_to(_mouth_before) if bang != null else INF,
			"loud": _loudness(bang), "flash": 0.0, "smoke": 0.0, "kick": 0.0})
	if not _rounds.is_empty():
		var r: Dictionary = _rounds.back()
		if _t - float(r.t) < 0.6:
			r.kick = maxf(float(r.kick), rad_to_deg(axis.y - (r.axis as Vector3).y))
		if _seen("MuzzleFlash"):
			r.flash = _t - float(r.t) + DT
		if _seen("MuzzleSmoke"):
			r.smoke = _t - float(r.t) + DT
	for b in w._bears:
		var br: Ep2BearBrain = b
		if _hp.has(br) and br.hp < int(_hp[br]):
			_hurts.append([br.display_name(), _t - float(_rounds.back().t) if not _rounds.is_empty() else -1.0, br.is_dead()])
		_hp[br] = br.hp
	_axis_before = axis
	_mouth_before = mouth
	_stock_before = rifle.global_transform * Ep2BullHipFire.WRIST_GRIP


func _bang() -> AudioStreamPlayer3D:
	var last: AudioStreamPlayer3D = null
	for n in w._visuals.get_children():
		var p := n as AudioStreamPlayer3D
		if p != null and p.playing and p.stream != null and p.stream.resource_path.contains("winchester_shot"):
			last = p
	return last


## Decibels of the bang at Lil Blunt's ear, from the player's own settings (inverse distance, as the engine does it).
func _loudness(p: AudioStreamPlayer3D) -> float:
	if p == null:
		return -80.0
	var d: float = p.global_position.distance_to(w.get_viewport().get_camera_3d().global_position)
	return minf(p.volume_db + linear_to_db(p.unit_size / maxf(d, 0.01)), p.max_db) + linear_to_db(maxf(1.0 - d / p.max_distance, 0.0001))


func _seen(what: String) -> bool:
	return not w._visuals.find_children(what + "*", "", true, false).filter(func(n: Node) -> bool: return (n as Node3D).visible and not n.is_queued_for_deletion()).is_empty()


func _judge(where: String) -> void:
	var n: int = _rounds.size()
	var wide: Array = _rounds.filter(func(r: Dictionary) -> bool: return float(r.off) > ON_BEAR_DEG or not bool(r.shown))
	check(where + ": he fires", n >= 3, "%d rounds" % n)
	check(where + ": every round leaves a drawn rifle that already points at the bear", n > 0 and wide.is_empty(),
		"%d of %d from a rifle off the bear, worst %.0f deg" % [wide.size(), n, _worst("off", true)])
	check(where + ": every round is heard from his muzzle", n > 0 and _rounds.all(func(r: Dictionary) -> bool: return bool(r.bang) and float(r.bang_off) < 0.6),
		"furthest %.2f m from it" % _worst("bang_off", true))
	check(where + ": ...at full voice at Lil Blunt's ear", n > 0 and _worst("loud", false) > 0.0, "quietest %.1f dB" % _worst("loud", false))
	# 8 physics steps can pass in one drawn frame, so anything shorter than that may never be drawn on a slow machine
	check(where + ": the flash outlasts the slowest drawn frame", n > 0 and _worst("flash", false) > 8.0 * DT, "shortest %.2f s" % _worst("flash", false))
	check(where + ": smoke hangs at the muzzle", n > 0 and _worst("smoke", false) > 0.5, "shortest %.2f s" % _worst("smoke", false))
	check(where + ": the barrel kicks up", n > 0 and _worst("kick", false) > 4.0, "least %.1f deg" % _worst("kick", false))
	check(where + ": no bear is hurt before a round is seen", not _hurts.is_empty() and _hurts.all(func(h: Array) -> bool: return float(h[1]) >= DT * 0.9 and float(h[1]) < 0.5),
		str(_hurts))


func _worst(key: String, most: bool) -> float:
	var out: float = -INF if most else INF
	for r in _rounds:
		out = maxf(out, float(r[key])) if most else minf(out, float(r[key]))
	return out


## A stretch of the wood where Inferno sees `reach` metres every way in `turns`; the clear bearing, or NAN.
func _clearing(at: Vector2, reach: float) -> float:
	for k in 36:
		var yaw: float = TAU * k / 36.0
		var ok := true
		for side in [-0.2, 0.0, 0.2]:
			var to: Vector2 = at + Vector2(sin(yaw + side), cos(yaw + side)) * reach
			ok = ok and not w._los_blocked(at, to) and not w._boughs_between(at, to)
		if ok:
			return yaw
	return NAN


func _foot() -> void:
	await _open()
	var yaw := NAN
	var at := Vector2.ZERO
	for p in WoodsQuadChamber.SNEAK_TRAIL.slice(2):
		yaw = _clearing(p, 20.0)
		if not is_nan(yaw):
			at = p
			break
	check("foot: there is a clearing to stand in", not is_nan(yaw), str(at))
	w._bull.position = Vector3(at.x, 0.0, at.y)
	w._bull.facing = yaw
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	w._player_pos = w._bull.position - fwd * 3.0 + Vector3(fwd.z, 0.0, -fwd.x) * 2.0
	var killed := 0
	var fresh_alarm := 0
	var names: Array = []
	for i in mini(6, w._bears.size()):
		var br: Ep2BearBrain = w._bears[i]
		if br.routine() == "tree_jump":
			continue
		var side: float = [0.0, 0.18, -0.18][i % 3]
		br.actor.position = w._bull.position + Vector3(sin(yaw + side), 0.0, cos(yaw + side)) * 19.0
		if w._bull_alarm:
			fresh_alarm += 1
		br.alarm(w._player_pos)
		var until: float = _t + 25.0
		while _t < until and not br.is_dead():
			w._look_yaw = atan2(br.actor.position.x - w._player_pos.x, br.actor.position.z - w._player_pos.z)
			await _frame()
		if br.is_dead():
			killed += 1
			names.append(br.display_name())
			check("foot: the screen names %s as his" % br.display_name(), str(w._hud.toast_text) == "INFERNO SHOT %s" % br.display_name().to_upper(), str(w._hud.toast_text))
		var pause: float = _t + 1.6                 # longer than he keeps the rifle up, shorter than he stays alarmed
		while _t < pause:
			await _frame()
	check("foot: he drops the bears that come at them", killed >= 3, str(names))
	check("foot: ...also bears that turn up while he is still alarmed", fresh_alarm >= 2, "%d" % fresh_alarm)
	_judge("foot")
	await _close()


func _ride() -> void:
	await _open()
	w._advance_to(WoodsQuadChamber.Beat.RIDE)
	w._health = 1
	var until: float = _t + 4.0
	while _t < until:
		await _frame()
	_rounds = []
	_hurts = []
	var killed := 0
	for i in mini(4, w._bears.size()):
		var br: Ep2BearBrain = w._bears[i]
		until = _t + 14.0
		var last := -1.0
		while _t < until and not br.is_dead():
			# it runs along beside them, now ahead and now abreast
			var f := Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw))
			var right := Vector3(-f.z, 0.0, f.x)
			br.actor.position = Vector3(w._bull.position.x, 0.0, w._bull.position.z) + f * (9.0 + 3.0 * sin(_t)) + right * 6.0
			if _t - last > 0.4:
				last = _t
				br.alarm(w._player_pos)
			w._look_yaw = atan2(br.actor.position.x - w._player_pos.x, br.actor.position.z - w._player_pos.z)
			await _frame()
		killed += int(br.is_dead())
		until = _t + 1.0
		while _t < until:
			await _frame()
	check("ride: he drops bears from the saddle", killed >= 1, "%d" % killed)
	_judge("ride")
	await _close()
