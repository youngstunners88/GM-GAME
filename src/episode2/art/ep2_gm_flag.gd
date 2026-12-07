class_name Ep2GmFlag
extends RefCounted
## The GM logo flag (founder 2026-12-06, F10): a cloth on a pole, the founder's GM logo on a dark-green field, legible from both
## sides and fluttering at the free edge (ep2_gm_flag.gdshader). It replaces the plain red pennant on the Day-88 Shipment.

const LOGO := "res://src/episode2/assets/textures/logos/logo_gold_mine.png"   # in the pack (Logan's cabin uses the same art)
const SHADER := "res://src/episode2/art/ep2_gm_flag.gdshader"
const COLS := 14
const ROWS := 6


## A flag `width` long (along +Z from the hoist at local z 0) and `height` tall (down from local y 0), facing +/-X.
static func build(width: float = 1.2, height: float = 0.8, phase: float = 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in ROWS:
		for c in COLS:
			var quad: Array = [Vector2i(c, r), Vector2i(c + 1, r), Vector2i(c + 1, r + 1), Vector2i(c, r), Vector2i(c + 1, r + 1), Vector2i(c, r + 1)]
			for q in quad:
				var u: float = float(q.x) / COLS
				var v: float = float(q.y) / ROWS
				st.set_normal(Vector3.RIGHT)
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(0.0, -v * height, u * width))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.set_shader_parameter("logo", load(LOGO))
	mat.set_shader_parameter("aspect", width / height)
	mat.set_shader_parameter("phase", phase)
	mi.material_override = mat
	mi.set_meta("ep2_gm_flag", true)
	return mi
