extends Node
## Arms of the people who talk to him up close: the hotel's five women and the Assay Office giant. Every clip they speak or stand with is
## measured frame by frame: hands and wrists stay out of the body, elbows bend the way elbows do, no hand jumps, and hands move with a line.
## Run: godot --headless --path . res://tests/ep2_talk_arms_test.tscn

const CLIPS := ["Idle", "Talk", "Greet", "Shift", "Laugh"]
const LADY_CLIPS := ["Idle", "Talk", "Greet", "Shift", "Beckon", "Kiss"]
const STEP := 0.05
const INTO_BODY := 0.0                     # m a wrist may be inside the torso's skin
const HAND_SPEED := 2.6                    # m/s
const ELBOW := Vector2(8.0, 140.0)         # deg an elbow is bent

var checks := 0
var failures := 0


func check(what: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", what, detail])


func _ready() -> void:
	var root := Node3D.new()
	add_child(root)
	var h := Ep2GrandHotel.new()
	var speakers: Array = []
	var own: bool = OS.get_cmdline_user_args().has("own")      # measures the models' own clips instead: how the check is shown to bite
	for row in Ep2GrandHotel.PARLOUR_GIRLS: speakers.append([row[0], row[2], "", LADY_CLIPS, "Idle"])
	for i in Ep2GrandHotel.WINDOW_CAST.size(): speakers.append([Ep2GrandHotel.WINDOW_CAST[i], 1.7, "", LADY_CLIPS, "Idle"])
	speakers.append(["assayer_giant", Ep2AssayOffice.TALL, "side", ["Talk", "Greet", "Laugh"], "Observe"])
	h.free()
	check("all five women and the giant are measured", speakers.size() == 6)
	for s in speakers:
		var f := Ep2TownFolk.new()
		root.add_child(f)
		f.setup(Ep2GrandHotel.PEOPLE + str(s[0]) + ".glb", float(s[1]))
		var made: bool = own or (Ep2GrandHotel.teach(f, s[0]) if s[2] == "" else Ep2TalkArms.install(f, s[2], 1.0, s[3], s[4]))
		check("%s has arms laid out for talking" % s[0], made)
		if made: _measure(str(s[0]), f, s[3])
		f.queue_free()
		await get_tree().process_frame
	print("EP2_TALK_ARMS: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _measure(who: String, f: Ep2TownFolk, clips: Array) -> void:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(f)
	var idx: Dictionary = Ep2SeatPose.bones(sk)
	var ap: AnimationPlayer = f.anim_player()
	var inv: Transform3D = f.global_transform.affine_inverse() * sk.global_transform
	var bad: Array = []
	var talk_travel := 0.0
	for clip in clips:
		if not ap.has_animation(clip): continue
		var last := {}
		ap.play(clip, 0.0)
		var long: float = ap.get_animation(clip).length
		for k in int(long / STEP):
			ap.seek(k * STEP, true)
			ap.advance(0.0)
			sk.force_update_all_bone_transforms()
			var chest: Vector3 = inv * sk.get_bone_global_pose(idx.head).origin
			var hips: Vector3 = inv * sk.get_bone_global_pose(idx.hips).origin
			for s in ["l", "r"]:
				var a: Vector3 = inv * sk.get_bone_global_pose(idx["arm_" + s]).origin
				var e: Vector3 = inv * sk.get_bone_global_pose(idx["fore_" + s]).origin
				var w: Vector3 = inv * sk.get_bone_global_pose(idx["hand_" + s]).origin
				var bend: float = rad_to_deg((e - a).angle_to(w - e))
				if bend < ELBOW.x or bend > ELBOW.y: bad.append("%s %.1f elbow_%s %.0f deg" % [clip, k * STEP, s, bend])
				var spine: Vector3 = hips.lerp(chest, clampf((w.y - hips.y) / (chest.y - hips.y), 0.0, 1.0))
				var wide: float = absf(a.x - (inv * sk.get_bone_global_pose(idx["arm_" + ("r" if s == "l" else "l")]).origin).x) * 0.5
				var off := Vector2((w.x - spine.x) / wide, (w.z - spine.z) / (wide * 0.62))
				if w.y > hips.y and off.length() < 1.0 + INTO_BODY: bad.append("%s %.1f hand_%s in the body" % [clip, k * STEP, s])
				if e.z < a.z - 0.26 * f.height_m / 1.7: bad.append("%s %.1f elbow_%s behind the back" % [clip, k * STEP, s])
				if last.has(s):
					var v: float = w.distance_to(last[s]) / STEP
					if clip == "Talk": talk_travel += w.distance_to(last[s])
					if v > HAND_SPEED: bad.append("%s %.1f hand_%s %.1f m/s" % [clip, k * STEP, s, v])
				last[s] = w
	check("%s: hands out of the body, elbows bend right, nothing jumps" % who, bad.is_empty(), "%d frames: %s" % [bad.size(), str(bad.slice(0, 4))])
	check("%s: the hands move with a line" % who, talk_travel > 0.8, "%.1f m" % talk_travel)
