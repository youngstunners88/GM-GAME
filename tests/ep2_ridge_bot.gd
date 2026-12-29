extends RefCounted
## A scripted player for the day-88 ridge (FIX THE SHIT 3: the H6 path gate and the H12 pressure gate). It walks where the run needs him
## (the marker, the launch overlook, each gate's overlook as the Shipment moves on, the dock, home), looks at the launch pool to send the
## Shipment, and fires the gun already in his hands at the nearest live threat, turning at a human's rate. It never selects a weapon and
## never writes the room's state: only set_move_input, the look, shoot() and reload(), as a player's hands would.
## `idle = true`: the same walk, never a shot (H12: an idle run must lose).

const TURN := 4.5                  # rad/s: a quick player's mouse, not a snap
const AHEAD := 6.0                 # m along the ridge path he steers for

var idle: bool = false
var shots: int = 0
var target_kind: String = ""


## One frame of input for `c` (call before the room's own step).
func step(c: RiverCoverChamber, delta: float) -> void:
	var p: Vector3 = c.get_player_position()
	var goal: Vector3 = _goal(c)
	var look_at_pool: bool = false
	if c._beat == RiverCoverChamber.Beat.OVERLOOK and _near(c, p, RiverCoverChamber.OVERLOOKS[0]):
		look_at_pool = true
	# where to look: the launch pool to send it, else the nearest live threat, else the way he walks
	var aim: Vector3 = Vector3.INF
	var kind: String = ""
	if look_at_pool:
		aim = c.river_point(c.river_s_of(RiverCoverChamber.LAUNCH_POINT))
		kind = "pool"
	elif not idle and c._beat in [RiverCoverChamber.Beat.RUN, RiverCoverChamber.Beat.DOCK]:
		var t: Array = _threat(c, p)
		if not t.is_empty():
			aim = t[0]
			kind = t[1]
	target_kind = kind
	c.set_aim(kind in ["bear", "man", "watcher", "block"])                   # down the sights for a shot, as a player does
	var eye: Vector3 = p + Vector3(0, c.eye_height, 0)
	if aim != Vector3.INF:
		var to: Vector3 = aim - eye
		var want_yaw: float = atan2(to.x, to.z)
		var want_pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
		c._look_yaw = c._look_yaw + clampf(wrapf(want_yaw - c._look_yaw, -PI, PI), -TURN * delta, TURN * delta)
		c._look_pitch = c._look_pitch + clampf(want_pitch - c._look_pitch, -TURN * delta, TURN * delta)
		var g: Ep2Winchester = c.armory.active_gun()
		if g != null and g.rounds <= 0:
			c.reload()
		elif kind != "pool" and g != null and g.ads >= 0.9 and _on_line(c, eye, kind):
			if c.shoot():                                            # fired only once he is down the sights
				shots += 1
	# walk (strafing in the look's own frame, so he can aim and walk at once); on his overlook he stands still to shoot (a steadier gun)
	var d: Vector3 = Vector3(goal.x - p.x, 0, goal.z - p.z)
	var holding: bool = kind in ["bear", "man", "watcher", "block"] and d.length() < RiverCoverChamber.OVERLOOK_R \
		and (not _needs_rope(c) or c.barrack_index() >= 0)
	if not idle and (c.rope_fast() or (_needs_rope(c) and c.can_throw_rope())):
		c.start_rig()                                                # the rope: throw it, then heave
	if look_at_pool or d.length() < 0.6 or holding:
		c.set_move_input(Vector2.ZERO)
		if aim == Vector3.INF:
			return
	else:
		d = d.normalized()
		var fwd := Vector3(sin(c._look_yaw), 0, cos(c._look_yaw))
		var right := Vector3(-fwd.z, 0, fwd.x)
		c.set_move_input(Vector2(d.dot(right), d.dot(fwd)))
		if aim == Vector3.INF:
			# nothing to aim at: face the way he walks, eyes level
			c._look_yaw = c._look_yaw + clampf(wrapf(atan2(d.x, d.z) - c._look_yaw, -PI, PI), -TURN * delta, TURN * delta)
			c._look_pitch = move_toward(c._look_pitch, -0.05, delta)


## The point a few metres along the ridge path towards where the run needs him.
func _goal(c: RiverCoverChamber) -> Vector3:
	var want: Vector3 = _wanted(c)
	var p: Vector3 = c.get_player_position()
	var s_now: float = c.ridge_s(p)
	var s_want: float = c.ridge_s(want)
	if absf(s_want - s_now) < AHEAD:
		return want
	return ridge_point(c, s_now + signf(s_want - s_now) * AHEAD)


func _needs_rope(c: RiverCoverChamber) -> bool:
	return c._beat == RiverCoverChamber.Beat.RUN and (c.rope_out() or c.haul_m() > 4.0)


func _wanted(c: RiverCoverChamber) -> Vector3:
	if not idle and _needs_rope(c):
		var best: Vector3 = RiverCoverChamber.OVERLOOKS[0]
		for o in RiverCoverChamber.OVERLOOKS:
			if (o as Vector3).distance_to(c._crate.position) < best.distance_to(c._crate.position):
				best = o
		return best
	match c._beat:
		RiverCoverChamber.Beat.APPROACH, RiverCoverChamber.Beat.OVERLOOK:
			return RiverCoverChamber.OVERLOOKS[0]
		RiverCoverChamber.Beat.RUN:
			# J10: the Shipment does not wait for him - each gate begins when the crate reaches it, and he goes to that gate's overlook
			var g: int = maxi(c._gate, 0)
			if c.armory.equipped != Ep2ArmoryState.BUFF:
				# a short gun has no reach from the overlook: he keeps level with the Shipment along the ridge, as a player would
				return ridge_point(c, c.ridge_s(c.river_point(c._crate_s)))
			return RiverCoverChamber.OVERLOOKS[g]
		RiverCoverChamber.Beat.DOCK:
			return RiverCoverChamber.OVERLOOKS[2]
		RiverCoverChamber.Beat.DONE:
			var a: Vector3 = RiverCoverChamber.RIDGE_POINTS[0]
			var b: Vector3 = RiverCoverChamber.RIDGE_POINTS[1]
			return a + (a - b).normalized() * 6.0                   # home: past the ridge's first point, onto Logan's path
	return c.get_player_position()


func _near(c: RiverCoverChamber, p: Vector3, o: Vector3) -> bool:
	return Vector2(p.x - o.x, p.z - o.z).length() <= RiverCoverChamber.OVERLOOK_R - 0.5 and absf(p.y - o.y) < 1.5


## The ridge path's centre at arc length `s` (the same polyline RiverCoverChamber.ridge_nearest walks).
static func ridge_point(c: RiverCoverChamber, s: float) -> Vector3:
	var pts: Array = RiverCoverChamber.RIDGE_POINTS
	var arc: PackedFloat32Array = c._ridge_arc
	s = clampf(s, 0.0, arc[arc.size() - 1])
	for i in pts.size() - 1:
		if s <= arc[i + 1]:
			var t: float = (s - arc[i]) / maxf(arc[i + 1] - arc[i], 0.0001)
			return (pts[i] as Vector3).lerp(pts[i + 1], t)
	return pts[pts.size() - 1]


## [aim point, kind] of the live threat that matters most: a bear on the crate, then a man drawing on him, then the nearest bear in the
## water or on the bank, then any man or watcher in reach.
func _threat(c: RiverCoverChamber, p: Vector3) -> Array:
	var best: Array = []
	var best_score: float = INF
	var gun: Ep2Winchester = c.armory.active_gun()
	# his reach is the AIMED spread (he aims before he fires); a scoped gun's is tighter still
	var sigma: float = deg_to_rad(Ep2Winchester.SCOPE_SPREAD_DEG if gun != null and gun.scope_fov > 0.0 else Ep2Winchester.ADS_SPREAD_DEG)
	var eye: Vector3 = p + Vector3(0, c.eye_height, 0)
	var crate: Vector3 = c.river_point(c._crate_s)
	for b in c._bears:
		if str(b["state"]) == "dead":
			continue
		var a: Ep2Actor = b["actor"]
		if not is_instance_valid(a) or not a.visible:
			continue
		var cap: Array = c._bear_capsule(a)
		var mid: Vector3 = ((cap[0] as Vector3) + (cap[1] as Vector3)) * 0.5
		var d: float = mid.distance_to(p)
		if d > 160.0 or atan(float(cap[2]) / maxf(mid.distance_to(eye), 0.1)) < sigma * 1.2:
			continue                                                 # out of this gun's reach: a player closes in instead
		var score: float = mid.distance_to(crate) * 0.6 + d * 0.4
		if str(b["state"]) in ["board", "aboard", "climb"]:
			score -= 200.0
		if bool(b.get("ridge", false)):
			score -= 120.0 if d < 30.0 else 0.0
		if score < best_score:
			best_score = score
			best = [mid, "bear"]
	for m in c._raiders:
		if str(m["state"]) == "dead" or not is_instance_valid(m["folk"]):
			continue
		var body: Array = RiverCoverChamber.stance_capsule(m["folk"], str(m.get("stance", "Stand")))
		var at: Vector3 = (body[0] as Vector3).lerp(body[1], 0.73)                    # chest high, over the raft's logs
		var d2: float = at.distance_to(p)
		if d2 > 150.0 or atan(0.5 / maxf(at.distance_to(eye), 0.1)) < sigma * 1.2:
			continue
		var score2: float = d2 * 0.5 - (150.0 if str(m["state"]) == "tell" else 0.0)
		var raft: Dictionary = m.get("raft", {})
		if not raft.is_empty() and bool(raft.get("hooked", false)):
			score2 -= 260.0                                          # his hook is draining the Shipment: he goes first
		if score2 < best_score:
			best_score = score2
			best = [at, "man"]
	# J10: the crate hung up on a boulder or the jam - break it (after whatever is on the crate or hooked to it)
	var pin: int = c.pinned_obstacle()
	if pin >= 0:
		var o: Dictionary = c.get_obstacles()[pin]
		var node: Node3D = o["root"]
		var mid3: Vector3 = (node.global_transform if node.is_inside_tree() else node.transform) * (o["center"] as Vector3)
		if mid3.distance_to(p) < 170.0 and -100.0 < best_score:
			best_score = -100.0
			best = [mid3, "block"]
	for w in c._watchers:
		if str(w["state"]) == "dead" or not is_instance_valid(w["folk"]):
			continue
		var at3: Vector3 = (w["folk"] as Node3D).global_position + Vector3(0, 0.25 if w.has("held") else float(w.get("height", 1.8)) * 0.55, 0)
		var d3: float = at3.distance_to(p)
		if d3 > RiverCoverChamber.watcher_spot(str(w.get("gun", Ep2ArmoryState.BUFF))) + 10.0 or atan(0.42 / maxf(at3.distance_to(eye), 0.1)) < sigma * 1.2:
			continue
		var score3: float = d3 * 0.7 - (160.0 if str(w["state"]) == "tell" else 0.0)
		if score3 < best_score:
			best_score = score3
			best = [at3, "watcher"]
	return best


## True when the centre of his view is on a live threat of that kind (the room's own hit tests) and no rock stands in front of it.
func _on_line(c: RiverCoverChamber, eye: Vector3, kind: String) -> bool:
	var cp: float = cos(c._look_pitch)
	var dir := Vector3(sin(c._look_yaw) * cp, sin(c._look_pitch), cos(c._look_yaw) * cp)
	var hit: bool = false
	match kind:
		"bear": hit = not c._bear_on_ray(eye, dir).is_empty()
		"man": hit = not c._raider_on_ray(eye, dir).is_empty()
		"watcher": hit = not c._watcher_on_ray(eye, dir).is_empty()
		"block": hit = not c._obstacle_on_ray(eye, dir).is_empty()
	if not hit:
		return false
	var target_t: float = c._ray_t
	return c.shot_line == null or c.shot_line.first_solid(eye, dir, 260.0) > target_t
