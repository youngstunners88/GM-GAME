class_name Ep2GmFlag
extends RefCounted

const LOGO := "res://src/episode2/assets/textures/logos/logo_gold_mine.png"   # in the pack (Logan's cabin uses the same art)
const SHADER := "res://src/episode2/art/ep2_gm_flag.gdshader"
const COLS := 28
const ROWS := 10


## A flag `width` long (along +Z from the hoist at local z 0) and `height` tall (down from local y 0), facing +/-X.
## The shader shapes the cloth; whoever flies it turns its +Z downwind (Ep2ShipmentWear).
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
	mat.set_shader_parameter("size", Vector2(width, height))
	mat.set_shader_parameter("phase", phase)
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-0.3, -height - width, -0.1), Vector3(0.6, height + width + 0.1, width + 0.2))   # it sinks and ripples past the flat mesh
	mi.set_meta("ep2_gm_flag", true)
	return mi
