extends Node3D
## Dude on his feet at the yard: waiting, talking and pointing he stands on nearly straight legs with his arms hanging, he is never
## frozen, and his boots stay where they are.
## ep2_stable_yard_test runs this too. Knees and elbows are the angle between the two bones of the limb, 0 = straight.
const DT := 1.0 / 60.0
const FAR := Vector3(6, 0, 1222)
const JOINTS: Array = ["Hips", "Spine2", "Head", "LeftHand", "RightHand"]
var checks := 0
var failures := 0
var yard: Ep2StableYard
var rig: Ep2ContactRig


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	if get_parent() != get_tree().root: return         # another test runs it
	var failed: int = run()
	print("EP2_DUDE_STANCE: ALL PASS" if failed == 0 else "EP2_DUDE_STANCE: %d FAIL" % failed)
	get_tree().quit(mini(failed, 1))


func run() -> int:
	print("EP2_DUDE_STANCE")
	yard = Ep2StableYard.build(self, [], [])
	rig = Ep2ContactRig.of(yard.actors[0]) if yard.actors.size() == 2 else null
	check("Dude is at the yard", rig != null)
	if rig != null:
		yard._ride_next = 9999.0
		_settle(FAR)
		_judge("waiting", _watch(8.0, FAR), true)
		var near: Vector3 = yard.dude_position() + Vector3(2.4, 0.0, 0.5)
		_settle(near)
		yard._begin_conversation([yard._line("dude_ranch_01"), yard._line("dude_ranch_02")])
		_judge("talking", _watch(8.0, near), true)
		yard._begin_conversation([yard._line("dude_ranch_13")])
		var seen: Dictionary = _watch(8.0, near)
		check("he points with his loose two fingers", seen.drawn.has("point_quirky"), str(seen.drawn.keys()))
		_judge("pointing", seen, false)
	return failures


## Until he has stood still, and turned to whoever is there, for two seconds.
func _settle(player: Vector3) -> void:
	var dude: Ep2TownFolk = yard.actors[0]
	var still := 0.0
	for i in 3000:
		_tick(player)
		var turning: bool = absf(wrapf(dude.rotation.y - dude.facing, -PI, PI)) > 0.002
		still = 0.0 if dude.is_walking() or turning else still + DT
		if still > 2.0: return
	check("he comes to a stand", false)


func _tick(player: Vector3) -> void:
	yard._brains[0]["wait"] = 5.0
	yard.step(DT, player)
	yard._dude_gesture.tick(DT)
	rig.begin()


func _bend(a: String, b: String, c: String) -> float:
	return rad_to_deg((rig.at(b) - rig.at(a)).angle_to(rig.at(c) - rig.at(b)))


## His body over `seconds`, in his own frame so turning toward somebody is not counted as moving.
func _watch(seconds: float, player: Vector3) -> Dictionary:
	var dude: Ep2TownFolk = yard.actors[0]
	var out: Dictionary = {"knee": 0.0, "firm": 0.0, "arm": 0.0, "elbow": 0.0, "lean": 0.0, "slip": 0.0, "lift": 0.0, "jump": 0.0, "stillest": INF, "drawn": {}}
	var low: Dictionary = {}
	var high: Dictionary = {}
	var was: Dictionary = {}
	var boots: Dictionary = {}
	for i in int(seconds / DT):
		_tick(player)
		var knees: Array = [_bend("LeftUpLeg", "LeftLeg", "LeftFoot"), _bend("RightUpLeg", "RightLeg", "RightFoot")]
		out.knee = maxf(out.knee, knees.max())
		out.firm = maxf(out.firm, knees.min())
		for side in ["Left", "Right"]:
			out.arm = maxf(out.arm, rad_to_deg((rig.at(side + "ForeArm") - rig.at(side + "Arm")).angle_to(Vector3.DOWN)))
			out.elbow = maxf(out.elbow, _bend(side + "Arm", side + "ForeArm", side + "Hand"))
		out.lean = maxf(out.lean, rad_to_deg((rig.at("Neck") - rig.at("Hips")).angle_to(Vector3.UP)))
		if yard._dude_gesture.drawn() != "": out.drawn[yard._dude_gesture.drawn()] = true
		var own: Transform3D = dude.transform.affine_inverse()
		for b in JOINTS + ["LeftFoot", "RightFoot"]:
			var p: Vector3 = own * rig.at(b)
			if b.ends_with("Foot"):
				p.y = rig.at(b).y
				if not boots.has(b): boots[b] = p
				out.slip = maxf(out.slip, Vector2(p.x - boots[b].x, p.z - boots[b].z).length())
				out.lift = maxf(out.lift, absf(p.y - boots[b].y))
				continue
			low[b] = p.min(low.get(b, p))
			high[b] = p.max(high.get(b, p))
			out.jump = maxf(out.jump, p.distance_to(was.get(b, p)))
			was[b] = p
	for b in JOINTS: out.stillest = minf(out.stillest, (high[b] as Vector3).distance_to(low[b]))
	return out


func _judge(what: String, s: Dictionary, arms: bool) -> void:
	check("%s: knees nearly straight" % what, s.knee < 20.0 and s.firm < 10.0, "(most %.1f deg, the leg he stands on %.1f)" % [s.knee, s.firm])
	check("%s: his back is upright" % what, s.lean < 8.0, "(%.1f deg)" % s.lean)
	if arms: check("%s: his arms hang by his sides" % what, s.arm < 22.0 and s.elbow < 30.0, "(%.1f deg out, elbow %.1f)" % [s.arm, s.elbow])
	check("%s: hips, chest, head and hands all move" % what, s.stillest > 0.02, "(the stillest %.3f m)" % s.stillest)
	check("%s: smoothly" % what, s.jump < 0.01, "(%.4f m a frame)" % s.jump)
	check("%s: boots planted" % what, s.slip < 0.004 and s.lift < 0.012, "(slid %.4f m, rose %.4f m)" % [s.slip, s.lift])
