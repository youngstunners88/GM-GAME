extends Node
## Every horse's legs keep the pace it travels at. The hooves are read off the posed skeleton, never off the clip's own numbers.
##   godot --headless --path . res://tests/ep2_horse_gait_test.tscn
const GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const DT := 1.0 / 60.0
const LEGS := ["FL", "FR", "HL", "HR"]
const PLANTED := 0.012          # m a sole may be off its lowest point and still count as planted
var _checks: int = 0
var _fails: int = 0


func check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["[PASS]" if ok else "[FAIL]", what, detail])


func _ready() -> void:
	_every_pace()
	_changes()
	_seat()
	await _team()
	print("EP2_HORSE_GAIT: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _horse() -> Dictionary:
	var h: Node3D = (load("res://src/episode2/assets/town/horse.glb") as PackedScene).instantiate()
	add_child(h)
	return _parts(h)


func _parts(h: Node3D) -> Dictionary:
	var anim: AnimationPlayer = h.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in anim.get_animation_list():
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return {"node": h, "anim": anim, "skel": h.find_children("*", "Skeleton3D", true, false)[0]}


## The four soles in the world: the point under each hoof bone that touches the ground when the horse stands at rest.
func _soles(p: Dictionary) -> Array:
	var sk: Skeleton3D = p["skel"]
	var out: Array = []
	for leg in LEGS:
		var b: int = sk.find_bone(leg + "_ho")
		var rest: Transform3D = sk.get_bone_global_rest(b)
		var under := Vector3(rest.origin.x, 0.0, rest.origin.z)
		out.append(sk.global_transform * sk.get_bone_global_pose(b) * (rest.affine_inverse() * under))
	return out


## Drives a horse along its own nose (+X) at `speed` and returns how fast its planted hooves really slide over the ground.
func _slide(speed: float) -> Dictionary:
	var p: Dictionary = _horse()
	var anim: AnimationPlayer = p["anim"]
	GAIT.drive(anim, speed, 0.0)
	var frames: Array = []
	for i in 240:
		(p["node"] as Node3D).position.x += speed * DT
		GAIT.drive(anim, speed, 0.0)
		anim.advance(DT)
		frames.append(_soles(p))
	var low: Array = [INF, INF, INF, INF]
	for f in frames:
		for k in 4:
			low[k] = minf(low[k], (f[k] as Vector3).y)
	var v: Array = []
	for i in range(1, frames.size()):
		for k in 4:
			if (frames[i][k] as Vector3).y < low[k] + PLANTED and (frames[i - 1][k] as Vector3).y < low[k] + PLANTED:
				v.append(absf((frames[i][k] as Vector3).x - (frames[i - 1][k] as Vector3).x) / DT)
	v.sort()
	var clip: String = anim.current_animation
	(p["node"] as Node3D).free()
	return {"slide": v[v.size() / 2], "p90": v[int(v.size() * 0.9)], "clip": clip, "n": v.size(), "low": low.min(), "high": low.max()}


func _every_pace() -> void:
	for row in [[0.35, "horse_walk"], [0.8, "horse_walk"], [1.6, "gait/horse_stride"], [2.2, "gait/horse_stride"], [3.2, "gait/horse_trot"],
			[4.4, "gait/horse_trot"], [5.6, "gait/horse_run"], [7.0, "gait/horse_run"], [8.4, "gait/horse_run"], [10.5, "gait/horse_run"], [12.25, "gait/horse_run"]]:
		var r: Dictionary = _slide(row[0])
		var most: float = maxf(0.12, float(row[0]) * 0.05)
		check("at %.2f m/s he goes in %s and a planted hoof stays put" % [row[0], str(row[1]).trim_prefix("gait/")], r.clip == row[1] and float(r.slide) <= most,
			"slides %.2f m/s (90%% under %.2f), %d frames, %s" % [r.slide, r.p90, r.n, r.clip])
		check("...with every hoof meeting the ground", float(r.low) > -0.02 and float(r.high) < 0.02, "lowest %.3f, highest low %.3f m" % [r.low, r.high])
	check("at rest he stands", GAIT.clip_for(0.0) == "horse_stand" and GAIT.clip_for(0.03) == "horse_stand")


func _changes() -> void:
	var now: String = "horse_stand"
	var swaps: int = 0
	for i in 240:
		var next: String = GAIT.clip_for(GAIT.TROT_FROM + 0.12 * sin(i * 0.4), now)
		swaps += 1 if next != now else 0
		now = next
	check("a pace that wavers at a change of gait does not flicker between clips", swaps <= 2, "%d changes" % swaps)


func _seat() -> void:
	var p: Dictionary = _horse()
	var anim: AnimationPlayer = p["anim"]
	for v in [1.8, 3.4, 8.4]:
		GAIT.drive(anim, v, 0.0)
		var lo: float = INF
		var hi: float = -INF
		for i in 60:
			anim.advance(DT)
			var s: Vector2 = GAIT.seat(anim)
			lo = minf(lo, s.x)
			hi = maxf(hi, s.x)
		check("the saddle at %.1f m/s moves with his back" % v, hi - lo > 0.005 and hi < 0.2 and lo > -0.25, "%.3f .. %.3f m" % [lo, hi])
	(p["node"] as Node3D).free()


## The heist's own carriage and team, driven by its own code.
func _team() -> void:
	var rig := Node3D.new()
	add_child(rig)
	var mark := Node3D.new()
	mark.name = "Hitch_0_lead"
	rig.add_child(mark)
	var team: Array = Ep2CarriageLook.hitch_team(rig, load("res://src/episode2/assets/town/horse.glb"), ["black"], false)
	var c := Ep2HeistGetaway.Carriage.new()
	for h in team:
		c.players.append_array((h as Node).find_children("*", "AnimationPlayer", true, false))
	check("a carriage horse knows every gait", c.players.size() == 1 and (c.players[0] as AnimationPlayer).has_animation("gait/horse_run"))
	var g := Ep2HeistGetaway.new()
	c.speed = 9.0
	g._set_team(c)
	check("a getaway team at 9 m/s gallops", str((c.players[0] as AnimationPlayer).current_animation) == "gait/horse_run")
	c.speed = 3.2
	g._set_team(c)
	check("...and trots through the yard", str((c.players[0] as AnimationPlayer).current_animation) == "gait/horse_trot")
	g.free()
	rig.queue_free()
	await get_tree().process_frame
