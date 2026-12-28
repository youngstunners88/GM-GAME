extends Node
## Inferno's left arm at the saloon bar through Lil Blunt's own eyes: from the reach for his glass until his rifle is back in his fist no lamp
## flares on its black fur, and the fur keeps its soft sheen. Measured on drawn frames, so it needs a renderer:
##   xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy \
##       --fixed-fps 60 --resolution 960x540 --path . res://tests/ep2_bar_arm_light_test.tscn -> "EP2_BAR_ARM_LIGHT: 3 checks, 0 FAIL"
const BAR := preload("res://tools/ep2_forge/inferno_bar_arm_shot.gd")
const EVERY := 10                 # steps of 1/60 s between two measured moments
const AFTER := 40                 # steps measured once the rifle is in his fist again
const PALE := 95                  # a pixel of black fur brighter than this (of 255) is a flare
const MOST_PALE := 25             # pixels, in any one moment
const SHEEN := Vector2(12.0, 40.0)   # the middle brightness of the arm's fur, over the whole scene
const ARM_R := 0.30               # metres round the line from shoulder to elbow that count as his arm
const MASK := """shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float tone = max(c.r, max(c.g, c.b));
	ALBEDO = tone < (OUTPUT_IS_SRGB ? 0.29 : 0.07) ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
}"""
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok: _fails += 1
	print("%s %s  %s" % ["[PASS]" if ok else "[FAIL]", label, detail])


func _ready() -> void:
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps; drawn frames only for the measured moments, nothing here uses GPU particles
	var c: GoldTownChamber = await BAR.at_bar(self)
	var bull: Ep2Actor = c.get_bull()
	var hero: Ep2BullHero = bull.get_node("BullHero")
	var skins: Array = _skins(bull)
	var worst := 0
	var worst_at := ""
	var light := PackedInt32Array()                  # how many pixels of fur have each brightness
	light.resize(256)
	var fur := 0
	var moments := 0
	var seen := {}
	var after := AFTER
	for i in 60 * 70:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
		if hero.bar == null:
			continue
		if not seen.is_empty() and hero.bar.rifle_state == Ep2BullBar.BarRifle.HELD:
			after -= 1
			if after < 0: break
		var glass: int = hero.bar.glass_state
		if i % EVERY != 0 or glass == Ep2BullBar.Glass.TOAST or glass == Ep2BullBar.Glass.NONE and seen.is_empty():
			continue
		var state := "%s, %s" % [Ep2BullBar.Glass.keys()[glass], Ep2BullBar.BarRifle.keys()[hero.bar.rifle_state]]
		var drawn: Image = await _draw()
		for s in skins: s[0].set_surface_override_material(s[1], s[3])
		var mask: Image = await _draw()
		for s in skins: s[0].set_surface_override_material(s[1], s[2])
		if OS.has_environment("SHOT_OUT"):
			drawn.save_png("%s/%02d_drawn.png" % [OS.get_environment("SHOT_OUT"), moments])
			mask.save_png("%s/%02d_mask.png" % [OS.get_environment("SHOT_OUT"), moments])
		var m: Array = _measure(drawn, mask, bull, c._camera, light)
		seen[state] = maxi(seen.get(state, 0), m[0])
		moments += 1
		fur += m[1]
		if m[0] > worst:
			worst = m[0]
			worst_at = state
	for s in seen: print("  %s: %d pale pixels at most" % [s, seen[s]])
	var middle := 0
	var below := 0
	while middle < 255 and below + light[middle] < fur / 2:
		below += light[middle]
		middle += 1
	check("his arm is in view from the reach for the glass to the rifle in his fist", moments >= 20 and seen.has("REACHING, ON_BAR") and seen.has("NONE, LIFTING") and fur / maxi(moments, 1) > 3000,
		"%d moments, %d pixels of fur in each" % [moments, fur / maxi(moments, 1)])
	check("no pale patch or slit on its black fur", worst <= MOST_PALE, "%d pale pixels at most (%s), %d allowed" % [worst, worst_at, MOST_PALE])
	check("the fur keeps its sheen", middle > SHEEN.x and middle < SHEEN.y, "middle brightness %d, %.0f to %.0f" % [middle, SHEEN.x, SHEEN.y])
	print("EP2_BAR_ARM_LIGHT: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _draw() -> Image:
	RenderingServer.render_loop_enabled = true
	for f in 2: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


## His painted surfaces: [mesh, surface, its material, the same surface in green where its picture is black fur and blue elsewhere].
func _skins(bull: Ep2Actor) -> Array:
	var shader := Shader.new()
	shader.code = MASK
	var out: Array = []
	for mi in bull.skeleton.find_children("*", "MeshInstance3D", true, false):
		for k in (mi as MeshInstance3D).get_surface_override_material_count():
			var hide := (mi as MeshInstance3D).get_surface_override_material(k) as ShaderMaterial
			if hide == null: continue
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("albedo_tex", hide.get_shader_parameter("albedo_tex"))
			out.append([mi, k, hide, m])
	return out


## Whether the masked pixel at byte `o` is black fur.
static func _fur(m: PackedByteArray, o: int) -> bool:
	return m[o + 1] >= 150 and m[o] <= 110 and m[o + 2] <= 110


## [pale pixels, pixels] of the black fur on his left arm, without its outermost pixels; `light` counts them by brightness.
func _measure(drawn: Image, mask: Image, bull: Ep2Actor, cam: Camera3D, light: PackedInt32Array) -> Array:
	var top: Vector3 = Ep2SpatialFit.bone_world(bull.skeleton, bull.skeleton.find_bone("LeftArm")).origin
	var elbow: Vector3 = Ep2SpatialFit.bone_world(bull.skeleton, bull.skeleton.find_bone("LeftForeArm")).origin
	var k: float = drawn.get_width() / cam.get_viewport().get_visible_rect().size.x
	var a: Vector2 = cam.unproject_position(top) * k
	var b: Vector2 = cam.unproject_position(elbow) * k
	var r: float = a.distance_to(cam.unproject_position(top + cam.global_basis.x * ARM_R) * k)
	var box: Rect2i = Rect2i(Rect2(a, Vector2.ZERO).expand(b).grow(r)).intersection(Rect2i(Vector2i.ONE, drawn.get_size() - Vector2i(2, 2)))
	var w: int = drawn.get_width()
	var d: PackedByteArray = drawn.get_data()
	var m: PackedByteArray = mask.get_data()
	var pale := 0
	var count := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var o: int = (y * w + x) * 3
			if not (_fur(m, o) and _fur(m, o - 3) and _fur(m, o + 3) and _fur(m, o - w * 3) and _fur(m, o + w * 3)):
				continue
			var p := Vector2(x, y)
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) > r:
				continue
			var v: int = maxi(d[o], maxi(d[o + 1], d[o + 2]))
			count += 1
			light[v] += 1
			if v > PALE: pale += 1
	return [pale, count]
