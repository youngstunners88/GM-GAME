extends Node3D
## A GRAND CLAIM NIGHT (founder brief 2026-11-29: "the auction more grand and beautiful - less flat"). The hall already has its fire, logos and
## lamplight (spectacle.gd); this dresses the room in cloth and depth, Western claim-event rather than casino:
##   - velvet stage drapes on the back wall framing the GM logo and Renegade, with a swagged valance and gold fringe,
##   - a pleated velvet skirt along the stage front with a gold fringe, so the block stands up out of the floor,
##   - a gold-edged red runner up the centre aisle from the doors to the block - the eye walks to the auctioneer,
##   - strings of pennants across the hall under the rafters (red, gold, cream), giving the space above the floor a middle layer.
## Procedural (meshes from code, no textures, no pack bytes beyond this script). Streamed (extras/auction, by path). Added by Ep2AuctionHouse.

const W := 22.0
const Z0 := 2.0
const Z1 := 32.0
const STAGE_Z0 := 24.0
const STAGE_X := 6.5
const STAGE_H := 1.1
const FLOOR_Y := 0.12
const VELVET := Color(0.40, 0.035, 0.05)
const GOLD := Color(0.93, 0.70, 0.28)
const TIE_V := 0.4                                  # the tie-back's height up the drape (fraction)
const TIE_WAIST := 0.22                             # the gathered waist as a fraction of the drape's width
## Pennant strings sit between the two chandeliers (z 9 and 18.5, hung at 6.9 m), never through them (was z 8 and 20, 1 m off).
## The one nearest the block hangs higher and tauter so it runs above THIS WEEK'S CLAIM, not across it. [z, height, sag]
const PENNANT_Z := [4.8, 13.75, 22.4]
const PENNANT_HANG := {22.4: [7.05, 0.3]}
const CHANDELIER_Z := [9.0, 18.5]
## A warm wash on the back wall behind Renegade and the logo: an unshaded additive glow, not a light (no new OmniLight - the Compatibility
## renderer's per-object light limit and the web's cost).
const BACK_GLOW := Color(1.0, 0.62, 0.32, 0.16)

var pieces: Dictionary = {}                         # name -> node (the gate counts them)


func build() -> void:
	name = "GrandDress"
	var velvet := _velvet()
	var gold := _mat(GOLD, 0.95, 0.32, 0.18)
	# back-wall drapes, either side of the GM logo (logo 3.2 m wide at x 0, y 4.35): from the deck up to the valance
	# U6 (2026-11-29): each drape is tied back toward its OUTER edge (the stage and the logo open between them): its inner edge curves in from
	# the head to a narrow waist at the tie, then flares back out to the deck; a gold rope round the waist with a tassel hanging from it.
	for side in [-1.0, 1.0]:
		var drape := _pleated(4.3, 5.9, 13, 0.11, 2.2, true, -side)
		drape.name = "StageDrape" + ("L" if side < 0 else "R")
		drape.material_override = velvet
		drape.position = Vector3(side * 4.15, STAGE_H, Z1 - 0.38)
		drape.rotation.y = PI
		add_child(drape)
		pieces[drape.name] = drape
		var waist_x: float = side * (4.15 + 4.3 * (0.5 - TIE_WAIST * 0.5))     # world x of the gathered bundle's middle
		var rope := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 4.3 * TIE_WAIST * 0.5 + 0.02
		torus.outer_radius = torus.inner_radius + 0.07
		torus.rings = 20
		torus.ring_segments = 6
		rope.mesh = torus
		rope.material_override = gold
		rope.name = "TieRope" + ("L" if side < 0 else "R")
		rope.position = Vector3(waist_x, STAGE_H + 5.9 * TIE_V, Z1 - 0.38)
		rope.scale = Vector3(1.0, 1.0, 0.36)                # flattened round the shallow bundle against the wall
		add_child(rope)
		pieces[rope.name] = rope
		var knob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		sm.radial_segments = 10
		sm.rings = 5
		knob.mesh = sm
		knob.material_override = gold
		knob.position = rope.position + Vector3(-side * torus.inner_radius * 0.6, -0.1, -0.12)
		add_child(knob)
		var tassel := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.025
		cone.bottom_radius = 0.075
		cone.height = 0.32
		cone.radial_segments = 10
		cone.rings = 1
		tassel.mesh = cone
		tassel.material_override = _fringe_mat(GOLD)
		tassel.position = knob.position + Vector3(0, -0.22, 0)
		tassel.name = "Tassel" + ("L" if side < 0 else "R")
		add_child(tassel)
		pieces[tassel.name] = tassel
	# the valance across the top: three swags, each a sagging velvet band, with a gold fringe under it
	for k in 3:
		var swag := _swag(4.6, 0.9, 0.55)
		swag.name = "Valance%d" % k
		swag.material_override = velvet
		swag.position = Vector3(-4.4 + 4.4 * float(k), 6.65, Z1 - 0.45)
		swag.rotation.y = PI
		add_child(swag)
		var fringe := _swag(4.6, 0.16, 0.55, 0.92)
		fringe.material_override = _fringe_mat(GOLD)          # strands, not a solid band (alpha scissor: no sorting, cheap on the web)
		fringe.name = "Fringe%d" % k
		fringe.position = swag.position + Vector3(0, -0.06, -0.02)
		fringe.rotation.y = PI
		add_child(fringe)
	pieces["Valance"] = get_node("Valance1")
	var glow := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(9.5, 5.2)
	glow.mesh = quad
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = BACK_GLOW
	var fall := GradientTexture2D.new()
	fall.fill = GradientTexture2D.FILL_RADIAL
	fall.fill_from = Vector2(0.5, 0.62)
	fall.fill_to = Vector2(1.0, 0.62)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	fall.gradient = g
	gm.albedo_texture = fall
	glow.material_override = gm
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.name = "BackWallGlow"
	glow.position = Vector3(0, STAGE_H + 2.7, Z1 - 0.42)
	glow.rotation.y = PI
	add_child(glow)
	pieces["BackWallGlow"] = glow
	# the stage skirt: pleated velvet from the floor to under the footlights, gold fringe at its hem
	var skirt := _pleated(STAGE_X * 2.0, STAGE_H - FLOOR_Y - 0.08, 64, 0.03, 0.0, false)
	skirt.name = "StageSkirt"
	skirt.material_override = velvet
	skirt.position = Vector3(0, FLOOR_Y, STAGE_Z0 - 0.05)
	skirt.rotation.y = PI
	add_child(skirt)
	pieces["StageSkirt"] = skirt
	var hem := _box(Vector3(STAGE_X * 2.0, 0.07, 0.05), Vector3(0, STAGE_H - 0.06, STAGE_Z0 - 0.09), gold)
	hem.name = "SkirtTrim"
	# the runner up the aisle: deep red with gold edges, from inside the doors to the foot of the block
	var runner := _box(Vector3(1.5, 0.012, STAGE_Z0 - Z0 - 0.6), Vector3(0, FLOOR_Y + 0.006, (Z0 + STAGE_Z0) * 0.5 - 0.05), _mat(Color(0.34, 0.03, 0.04), 0.0, 0.82))
	runner.name = "AisleRunner"
	pieces["AisleRunner"] = runner
	for side in [-1.0, 1.0]:
		_box(Vector3(0.07, 0.014, STAGE_Z0 - Z0 - 0.6), Vector3(side * 0.71, FLOOR_Y + 0.007, (Z0 + STAGE_Z0) * 0.5 - 0.05), gold)
	# pennant strings under the rafters, wall to wall
	var cloths := [_mat(Color(0.62, 0.06, 0.06), 0.0, 0.85), _mat(Color(0.93, 0.70, 0.28), 0.4, 0.5), _mat(Color(0.92, 0.86, 0.72), 0.0, 0.85)]
	for z in PENNANT_Z:
		var hang: Array = PENNANT_HANG.get(z, [6.35, 0.9])
		var line := _pennants(W - 0.6, float(hang[0]), float(hang[1]), cloths)
		line.name = "Pennants%d" % int(z)
		line.position = Vector3(0, 0, z)
		add_child(line)
		pieces[line.name] = line


func _mat(c: Color, metal: float = 0.0, rough: float = 0.8, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Velvet: deep, a soft sheen at grazing angles (rim), never shiny.
func _velvet() -> StandardMaterial3D:
	var m := _mat(VELVET, 0.0, 0.72)
	m.rim_enabled = true
	m.rim = 0.55
	m.rim_tint = 0.35
	return m


func _box(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func _cyl(r: float, h: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	mi.mesh = c
	mi.material_override = m
	return mi


## A hanging cloth `w` wide and `h` tall with `folds` pleats `depth` deep (x across, y up from its foot, the folds in z).
## `gather` > 0 pulls the folds tighter and deeper toward the inner (x = -w/2) edge's tie-back height - a drape tied back.
func _pleated(w: float, h: float, folds: int, depth: float, gather: float, tied: bool, outer: float = 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = folds * 6
	var rows: int = 10
	var pts: Array = []
	for j in rows + 1:
		var v: float = float(j) / float(rows)
		var row: Array = []
		for i in cols + 1:
			var u: float = float(i) / float(cols)
			var x: float = (u - 0.5) * w
			var d: float = depth
			if tied:
				# gathered toward the outer edge (local x = outer * w/2): the waist at TIE_V is TIE_WAIST of the width; above it the inner edge
				# curves smoothly up to the full head, below it the cloth flares out again but stays partly held (a real tie-back's hourglass)
				var spread: float = 0.2 if v > TIE_V else 0.34
				var k: float = exp(-pow((v - TIE_V) / spread, 2.0))
				k = maxf(k, 0.32 * (1.0 - v / TIE_V)) if v < TIE_V else k
				var pinch: float = 1.0 - (1.0 - TIE_WAIST) * k
				var from_outer: float = u if outer < 0.0 else 1.0 - u
				x = outer * (w * 0.5 - from_outer * w * pinch)
				d = depth * (1.0 + gather * 0.35 * k)
			var z: float = d * sin(u * float(folds) * TAU)
			row.append(Vector3(x, v * h, z))
		pts.append(row)
	for j in rows:
		for i in cols:
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i + 1]
			var c: Vector3 = pts[j + 1][i]
			var e: Vector3 = pts[j + 1][i + 1]
			var n: Vector3 = (b - a).cross(c - a).normalized()
			for p in [a, c, e, a, e, b]:
				st.set_normal(n)
				st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	return mi


## A swag: a band `w` wide and `h` deep that sags `sag` at its middle (a valance scallop, or its fringe with a smaller depth).
func _swag(w: float, h: float, sag: float, keep: float = 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 24
	for i in n:
		var u0: float = float(i) / float(n)
		var u1: float = float(i + 1) / float(n)
		var x0: float = (u0 - 0.5) * w
		var x1: float = (u1 - 0.5) * w
		var s0: float = -sag * sin(u0 * PI) * keep
		var s1: float = -sag * sin(u1 * PI) * keep
		var a := Vector3(x0, s0, 0.06 * sin(u0 * PI))
		var b := Vector3(x1, s1, 0.06 * sin(u1 * PI))
		var c := Vector3(x0, s0 - h * (0.7 + 0.3 * sin(u0 * PI)), 0.1 * sin(u0 * PI))
		var e := Vector3(x1, s1 - h * (0.7 + 0.3 * sin(u1 * PI)), 0.1 * sin(u1 * PI))
		var nn: Vector3 = (b - a).cross(c - a).normalized()
		var uvs: Dictionary = {0: Vector2(u0, 0), 1: Vector2(u0, 1), 2: Vector2(u1, 1), 3: Vector2(u0, 0), 4: Vector2(u1, 1), 5: Vector2(u1, 0)}
		var q: int = 0
		for p in [a, c, e, a, e, b]:
			st.set_normal(nn)
			st.set_uv(uvs[q])
			st.add_vertex(p)
			q += 1
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	return mi


## A string of triangle pennants across the hall at height `y`, sagging `sag` at its middle, colours in turn.
## Gold fringe strands: vertical threads with ragged ends, drawn into a 64 x 32 image here (no pack bytes), alpha-scissored.
func _fringe_mat(c: Color) -> StandardMaterial3D:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1129
	for x in 64:
		var thread: bool = x % 3 != 2
		var length: int = 32 - rng.randi_range(0, 5)
		for y in 32:
			var on: bool = thread and y < length
			var shade: float = 0.75 + 0.25 * float(x % 3 == 0)
			img.set_pixel(x, y, Color(shade, shade, shade, 1.0 if on else 0.0))
	var m := _mat(c, 0.9, 0.35, 0.18)
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(18.0, 1.0, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m


func _pennants(span: float, y: float, sag: float, cloths: Array) -> Node3D:
	var root := Node3D.new()
	var count: int = int(span / 0.42)
	var sts: Array = []
	for c in cloths:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	for i in count:
		var u: float = (float(i) + 0.5) / float(count)
		var x: float = (u - 0.5) * span
		var yy: float = y - sag * sin(u * PI)
		var st: SurfaceTool = sts[i % sts.size()]
		var a := Vector3(x - 0.16, yy, 0.0)
		var b := Vector3(x + 0.16, yy, 0.0)
		var c := Vector3(x, yy - 0.36, 0.02 * sin(float(i)))
		for p in [a, c, b]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(p)
	for k in sts.size():
		var mi := MeshInstance3D.new()
		mi.mesh = (sts[k] as SurfaceTool).commit()
		mi.material_override = cloths[k]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	# the cord itself
	var cord := SurfaceTool.new()
	cord.begin(Mesh.PRIMITIVE_LINES)
	for i in 41:
		var u: float = float(i) / 40.0
		cord.add_vertex(Vector3((u - 0.5) * span, y - sag * sin(u * PI), 0.0))
		if i > 0 and i < 40:
			cord.add_vertex(Vector3((u - 0.5) * span, y - sag * sin(u * PI), 0.0))
	var cm := MeshInstance3D.new()
	cm.mesh = cord.commit()
	cm.material_override = _mat(Color(0.25, 0.18, 0.1))
	root.add_child(cm)
	return root
