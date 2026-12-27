extends Node
## FIX THE SHIT 4 J7 (founder 2026-12-14: "The transition at arriving at Logan's lake it glitchy."). Measured on the real session path
## (tools/ep2_shots/lake_arrival_probe.gd, case=trail, GL compatibility = the web renderer), the hand-over frame from the lake trail
## into Logan's Lake had two pops:
##   1. the whole screen brightened ~22% in one frame. The trail's desert grade renders through the post pass (glow + a colour
##      adjustment); the lake has both OFF. The trail lerped their values but left them on to the last metre, and switching the post pass
##      off brightens the frame even at neutral values. Now glow / adjustment / white point reach the lake's values by POST_OFF_AT, the
##      post pass goes off there with the exposure held at the measured match, and the exposure eases to the lake's by the shore.
##   2. the horse under him rode in as a flat, blown-out shape and turned into a textured horse at the hand-over: the trail coats its
##      horse when built and again on the mount frame (G7), and a second Ep2HorseCoat.apply read its own coat shader (no texture,
##      base white) as the horse's material. A coat is now always made from the horse's own material.
## This gate:
##   LIGHT  the trail's environment along its whole length against the real lake room's: at the shore the trail renders on the lake's
##          path (glow / adjustment switched as the lake's) with the lake's exposure, white point and neutral adjustments; the post pass
##          only switches where glow and adjustment no longer show; the post-equivalent exposure never steps more than 1% per half metre.
##   COAT   white applied twice keeps every surface's own texture and colour; a coat over a coat starts from the horse's own material;
##          brown puts the horse's own materials back.
const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
## Measured in GL compatibility (the web renderer): the no-post frame at 0.66x exposure = the post frame at 1x (the lake's white point).
## Kept here as well as in LakeTrailChamber.POST_PATH_MATCH so the gate also runs on a build without the fix.
const MATCH := 0.66
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	_test_light()
	_test_coat()
	print("EP2_LAKE_ARRIVAL: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


static func _post_on(env: Environment) -> bool:
	return env.glow_enabled or env.adjustment_enabled


## The exposure a frame reads at, in post-pass terms (no-post at POST_PATH_MATCH x exposure = post at 1x, measured in GL compatibility).
static func _equiv(env: Environment) -> float:
	return env.tonemap_exposure if _post_on(env) else env.tonemap_exposure / MATCH


func _test_light() -> void:
	print("-- LIGHT")
	var lake: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	add_child(lake)
	lake.set_physics_process(false)
	lake.setup(0, [], 0)
	var trail: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	trail._lake_reference = lake
	var env: Environment = trail._env_node.environment
	var lk: Environment = lake._env_node.environment
	var total: float = trail.get_route_length()
	var worst_step := 0.0
	var worst_at := 0.0
	var switches := 0
	var switch_clean := true
	var switch_detail := ""
	var prev_equiv := -1.0
	var prev_post: bool = true
	var s := 0.0
	while s <= total + 0.001:
		trail._route_s = minf(s, total)
		trail._blend_lake_light()
		var e: float = _equiv(env)
		var post: bool = _post_on(env)
		if prev_equiv > 0.0:
			var step: float = absf(e - prev_equiv) / prev_equiv
			if step > worst_step:
				worst_step = step
				worst_at = s
		if post != prev_post:
			switches += 1
			var neutral: bool = env.glow_intensity < 0.001 and absf(env.adjustment_saturation - 1.0) < 0.001 \
				and absf(env.adjustment_contrast - 1.0) < 0.001 and absf(env.adjustment_brightness - 1.0) < 0.001
			switch_clean = switch_clean and neutral
			switch_detail += "at %.1f m glow %.4f sat %.3f con %.3f; " % [s, env.glow_intensity, env.adjustment_saturation, env.adjustment_contrast]
		prev_equiv = e
		prev_post = post
		s += 0.5
	trail._route_s = total
	trail._blend_lake_light()
	check("at the shore the trail renders on the lake's path (glow %s / adjustment %s; the lake %s / %s)" % [env.glow_enabled, env.adjustment_enabled, lk.glow_enabled, lk.adjustment_enabled],
		env.glow_enabled == lk.glow_enabled and env.adjustment_enabled == lk.adjustment_enabled)
	check("at the shore the exposure and white point are the lake's",
		is_equal_approx(env.tonemap_exposure, lk.tonemap_exposure) and is_equal_approx(env.tonemap_white, lk.tonemap_white),
		"exposure %.3f/%.3f white %.3f/%.3f" % [env.tonemap_exposure, lk.tonemap_exposure, env.tonemap_white, lk.tonemap_white])
	check("the picture stays on the post pass the whole ride (off it the same light reads 1.6x brighter, or not, by what was drawn before)", switches == 0 and _post_on(lk), switch_detail)
	check("the frame's exposure never steps more than 1% per half metre of road", worst_step < 0.01, "worst %.2f%% at %.1f m" % [worst_step * 100.0, worst_at])
	trail._route_s = 0.0
	trail._blend_lake_light()
	check("riding back to the desert the grade returns (post pass on again at the start of the road)", _post_on(env) and env.glow_intensity > 0.4,
		"glow %.2f" % env.glow_intensity)
	trail.queue_free()
	lake.queue_free()


func _surfaces(horse: Node) -> Array:
	var out: Array = []
	for mi in horse.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			out.append([m, s])
	return out


func _test_coat() -> void:
	print("-- COAT")
	var horse: Node3D = (load(LakeTrailChamber.HORSE_MODEL) as PackedScene).instantiate() as Node3D
	add_child(horse)
	var surf: Array = _surfaces(horse)
	var own: Array = []
	var textured := 0
	for e in surf:
		var mat: Material = (e[0] as MeshInstance3D).get_active_material(int(e[1]))
		own.append(mat)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
			textured += 1
	check("the horse model has textured surfaces to keep", textured > 0, "%d of %d" % [textured, surf.size()])
	Ep2HorseCoat.apply(horse, "white")
	Ep2HorseCoat.apply(horse, "white")          # the trail's build and its mount frame (G7)
	var kept := 0
	var colour_kept := 0
	for i in surf.size():
		var mat: Material = (surf[i][0] as MeshInstance3D).get_active_material(int(surf[i][1]))
		var src: Material = own[i]
		if mat is ShaderMaterial and src is BaseMaterial3D:
			if (src as BaseMaterial3D).albedo_texture == null or (mat as ShaderMaterial).get_shader_parameter("albedo_tex") == (src as BaseMaterial3D).albedo_texture:
				kept += 1
			if ((mat as ShaderMaterial).get_shader_parameter("base_color") as Color).is_equal_approx((src as BaseMaterial3D).albedo_color):
				colour_kept += 1
	check("white applied twice keeps every surface's own texture", kept == surf.size(), "%d of %d" % [kept, surf.size()])
	check("white applied twice keeps every surface's own colour", colour_kept == surf.size(), "%d of %d" % [colour_kept, surf.size()])
	Ep2HorseCoat.apply(horse, "black")
	var black_ok := 0
	for i in surf.size():
		var mat: Material = (surf[i][0] as MeshInstance3D).get_active_material(int(surf[i][1]))
		var src: Material = own[i]
		if mat is ShaderMaterial and src is BaseMaterial3D and ((src as BaseMaterial3D).albedo_texture == null or (mat as ShaderMaterial).get_shader_parameter("albedo_tex") == (src as BaseMaterial3D).albedo_texture):
			black_ok += 1
	check("a coat over a coat starts from the horse's own material", black_ok == surf.size() and Ep2HorseCoat.coat_of(horse) == "black", "%d of %d" % [black_ok, surf.size()])
	Ep2HorseCoat.apply(horse, "brown")
	var back := 0
	for i in surf.size():
		if (surf[i][0] as MeshInstance3D).get_active_material(int(surf[i][1])) == own[i]:
			back += 1
	check("brown puts the horse's own materials back", back == surf.size() and Ep2HorseCoat.coat_of(horse) == "brown", "%d of %d" % [back, surf.size()])
	horse.queue_free()
