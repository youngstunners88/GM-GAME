extends Node
## FIX THE SHIT 2 round 2 (founder 2026-12-09: "the Armory, the Sharps lesson Was never fixed"). Records the WHOLE Sharps lesson on real
## frames, through Lil Blunt's own first-person camera at the counter, and logs per drawn frame every writer of Rich's pose:
## the intro stage + clock, the clip the AnimationPlayer plays (and where in it), the clip he holds, each case-reach IK's weights, the
## pose-inertia layer's look, his root yaw, and the per-frame step of every gated bone (Ep2SpatialTap: the DRAWN pose).
## Every frame is stamped with its number, so a line of the log and a PNG of the movie are the same moment.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 30 \
##     --resolution 960x540 --write-movie <dir>/f.png --path . res://tools/ep2_shots/sharps_lesson_frames.tscn -- [log=<file>]
##   (headless, no movie: godot --headless --fixed-fps 30 ... same scene: the log alone)
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const BONES := ["Hips", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]

var _log: FileAccess = null
var _stamp: Label = null


func _ready() -> void:
	var log_path := "user://sharps_lesson_frames.log"
	var witness_cam := false                               # cam=side: a fixed witness camera beside the case instead of his eyes (diagnosis)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("log="): log_path = a.substr(4)
		elif a == "cam=side": witness_cam = true
	_log = FileAccess.open(log_path, FileAccess.WRITE)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_stamp = Label.new()
	_stamp.position = Vector2(8, 4)
	_stamp.add_theme_font_size_override("font_size", 18)
	_stamp.add_theme_color_override("font_color", Color(1, 1, 0.2))
	_stamp.add_theme_color_override("font_outline_color", Color.BLACK)
	_stamp.add_theme_constant_override("outline_size", 5)
	layer.add_child(_stamp)
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var rich: Ep2TownFolk = c.get_rich()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var idx: Dictionary = {}
	for b in BONES: idx[b] = SOLVE._find(sk, b)
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._player_pos = counter
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var case_node: Ep2SharpsCase = null
	for n in c.find_children("*", "Node3D", true, false):
		if n is Ep2SharpsCase: case_node = n
	var ap: AnimationPlayer = rich.anim_player()
	var witness: Camera3D = null
	if witness_cam:
		witness = Camera3D.new()
		witness.fov = 40.0
		add_child(witness)
		var L := func(p: Vector3) -> Vector3: return Ep2GoldTown.local_to_world("Bldg_Armory", p)
		witness.global_position = L.call(Vector3(1.0, 1.6, -3.4))
		witness.look_at(L.call(Vector3(2.35, 1.2, -5.35)), Vector3.UP)
	var prev: Dictionary = {}
	var prev_cap := -1
	var prev_yaw: float = rich.rotation.y
	var f := 0
	var started := false
	_w("frame\tstage\tt\tclip\tanim@pos\tblend\tikR(r/h)\tikL\tinertia\tyaw_step\tsteps(deg/cm)")
	for i in 30 * 80:
		# Lil Blunt stands at the counter and watches Rich (his view follows Rich's chest)
		var eye: Vector3 = c._player_pos + Vector3(0.0, c.eye_height, 0.0)
		var d: Vector3 = (rich.global_position + Vector3(0.0, 1.2, 0.0)) - eye
		c._look_yaw = atan2(d.x, d.z)
		c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
		if witness != null: witness.make_current()
		await get_tree().process_frame
		f += 1
		if intro.is_busy(): started = true
		var st: String = Ep2ArmoryIntro.Stage.keys()[intro.stage]
		_stamp.text = "f%04d  %s  %.2f s  clip %s" % [f, st, intro.stage_time(), rich.current_clip()]
		if started and (not intro.is_busy() or intro.stage >= Ep2ArmoryIntro.Stage.GATLING_WALK):
			_w("END %d" % f)
			break
		if tap.captures == prev_cap:
			_w("%d\t%s\t%.3f\t(no skeleton pass)" % [f, st, intro.stage_time()])
			continue
		prev_cap = tap.captures
		var inv: Transform3D = tap.skeleton_at_capture.affine_inverse()
		var unit: float = sk.global_basis.get_scale().y
		var steps := []
		for b in BONES:
			if int(idx[b]) < 0: continue
			var xf: Transform3D = inv * tap.world(int(idx[b]))
			if prev.has(b):
				var p: Transform3D = prev[b]
				var dd: float = rad_to_deg(p.basis.orthonormalized().get_rotation_quaternion().angle_to(xf.basis.orthonormalized().get_rotation_quaternion()))
				var dc: float = p.origin.distance_to(xf.origin) * unit * 100.0
				steps.append("%s %.1f/%.1f" % [b, dd, dc])
			prev[b] = xf
		var ik_s := ""
		for side in ["Right", "Left"]:
			var ik: Ep2ArmIK = case_node._ik.get(side) if case_node != null else null
			ik_s += ("%.2f/%.2f\t" % [ik.reach_weight, ik.hand_weight]) if ik != null else "-\t"
		# the Sharps itself (the case's free rifle or the one on his hand bone), in Rich's own frame: his turn cannot leak into it
		var gun: Node3D = rich.held_prop("Sharps")
		if gun != null and not gun.is_visible_in_tree(): gun = null
		if gun == null and case_node != null and case_node.rifle != null and case_node.rifle.visible: gun = case_node.rifle
		var gun_s := "gun -"
		if gun != null:
			var gl: Transform3D = rich.global_transform.affine_inverse() * gun.global_transform
			if prev.has("_gun"):
				var pg: Transform3D = prev["_gun"]
				gun_s = "gun %.1f/%.1f%s" % [rad_to_deg(pg.basis.orthonormalized().get_rotation_quaternion().angle_to(gl.basis.orthonormalized().get_rotation_quaternion())), pg.origin.distance_to(gl.origin) * 100.0, ("H" if gun == rich.held_prop("Sharps") else "F")]
			prev["_gun"] = gl
			# the rifle's grip against his drawn right wrist (the hand holds it, or it is lying in the case)
			gun_s += " grip %.1fcm" % ((gun.global_transform * POSE.wrist_on_rifle("Right")).distance_to(tap.world(int(idx.RightHand)).origin) * 100.0)
			# H10 (FIX THE SHIT 3): the left hand on the fore-end, and how far each elbow is bent (180 = straight)
			gun_s += " lgrip %.1fcm" % ((gun.global_transform * POSE.wrist_on_rifle("Left")).distance_to(tap.world(int(idx.LeftHand)).origin) * 100.0)
		else:
			prev.erase("_gun")
		for side in ["Left", "Right"]:
			var sh: Vector3 = tap.world(int(idx[side + "Arm"])).origin
			var el: Vector3 = tap.world(int(idx[side + "ForeArm"])).origin
			var wr: Vector3 = tap.world(int(idx[side + "Hand"])).origin
			gun_s += " elbow%s %.0f" % [side.left(1), rad_to_deg((sh - el).angle_to(wr - el))]
		steps.append(gun_s)
		if OS.has_environment("CASE_DBG") and gun != null and gun == rich.held_prop("Sharps") and case_node != null:
			var gl2: Transform3D = rich.global_transform.affine_inverse() * gun.global_transform
			var hl: Transform3D = case_node._held_local
			print("HELDCMP f%d angle %.1f deg dist %.1f cm  fwd_act %s fwd_calc %s" % [f, rad_to_deg(gl2.basis.orthonormalized().get_rotation_quaternion().angle_to(hl.basis.orthonormalized().get_rotation_quaternion())), gl2.origin.distance_to(hl.origin) * 100.0, str(gl2.basis.z.normalized()), str(hl.basis.z.normalized())])
		var pi: Ep2PoseInertia = sk.get_node_or_null("PoseInertia") as Ep2PoseInertia
		var dy: float = rad_to_deg(angle_difference(prev_yaw, rich.rotation.y))
		prev_yaw = rich.rotation.y
		_w("%d\t%s\t%.3f\t%s\t%s@%.2f\t%.2f\t%s%s\t%.2f\t%s" % [f, st, intro.stage_time(), rich.current_clip(), ap.current_animation.get_file(), ap.current_animation_position, ap.playback_default_blend_time, ik_s, ("look" if pi != null and pi.look_on else "-"), dy, ", ".join(steps)])
	_log.close()
	get_tree().quit()


func _w(s: String) -> void:
	_log.store_line(s)
