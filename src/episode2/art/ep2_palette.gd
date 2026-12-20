class_name Ep2Palette
extends RefCounted

## One surface definition. Kept as plain data so a test can assert over it.
class Surface extends RefCounted:
	var albedo: Color
	var metallic: float
	var roughness: float
	var emission: Color
	var emission_energy: float

	func _init(a: Color, m: float, r: float, e: Color = Color(0, 0, 0), ee: float = 0.0) -> void:
		albedo = a
		metallic = m
		roughness = r
		emission = e
		emission_energy = ee


## Helper so the table below reads as hex, the way the reference was sampled.
static func _hex(s: String) -> Color:
	return Color.html(s)


static func table() -> Dictionary:
	return {
		"rock": Surface.new(_hex("#3B2D25"), 0.0, 0.78),
		"rock_deep": Surface.new(_hex("#2B1F18"), 0.0, 0.92),
		"gold_vein": Surface.new(_hex("#D9AC48"), 0.65, 0.34, _hex("#FFC24D"), 0.12),

		# --- structure: timber + brass, the cart and the mine supports (ref 3) ---
		"wood": Surface.new(_hex("#51321C"), 0.0, 0.85),
		"wood_light": Surface.new(_hex("#6B4A2F"), 0.0, 0.80),
		"brass": Surface.new(_hex("#9A7039"), 0.75, 0.42),
		"iron": Surface.new(_hex("#9BA0A8"), 0.30, 0.38),
		"steel_cable": Surface.new(_hex("#777C83"), 0.80, 0.32),

		# --- value: what the player is here for (ref 3 nugget carts) ---
		"gold": Surface.new(_hex("#EDC35F"), 0.80, 0.23, _hex("#FFC85A"), 0.50),

		"lantern": Surface.new(_hex("#FFC170"), 0.0, 0.50, _hex("#FFB55E"), 1.1),
		# Pulley/wheel sparks (ref 1 and 2 both lead with them).
		"spark": Surface.new(_hex("#FFB259"), 0.0, 0.45, _hex("#FF9A3C"), 2.2),

		"boulder": Surface.new(_hex("#777773"), 0.0, 0.82),
		# Crates are cart timber with brass banding in ref 1 — deliberately the
		# lighter wood so a crate does not vanish into a support beam.
		"crate": Surface.new(_hex("#7A5227"), 0.0, 0.80),
		"arrow": Surface.new(_hex("#AD8050"), 0.0, 0.70, _hex("#FFB070"), 0.55),
		"arrow_head": Surface.new(_hex("#77797C"), 0.80, 0.40),

		# --- gameplay markers ---------------------------------------------
		# The chamber gate is a goal marker, not a mine surface. Kept the green
		# of Lil Blunt's own foliage (all three refs) so it reads as "yours".
		"gate": Surface.new(_hex("#4EC97A"), 0.0, 0.55, _hex("#5BE68C"), 0.9),
		# Lil Blunt's cart body carries his leaf green under the timber.
		"leaf_green": Surface.new(_hex("#4E8F35"), 0.0, 0.60),
		# Tax-collector bears in the chamber: the bandits of ref 1 are black
		# balaclavas over tan cloth. No weed theming on enemies (global rule).
		"bandit": Surface.new(_hex("#2B2A28"), 0.0, 0.75),
		"bandit_cloth": Surface.new(_hex("#6E6350"), 0.0, 0.85),
	}


static var _cache: Dictionary = {}


## Build (and cache) the StandardMaterial3D for a palette key.
## Returns a loud magenta error material rather than null so a bad key is
## visible on screen in one frame instead of reading as "art not done yet".
static func make(key: String) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var t: Dictionary = table()
	if not t.has(key):
		push_error("Ep2Palette: unknown surface key \"%s\"" % key)
		var bad := StandardMaterial3D.new()
		bad.albedo_color = Color(1, 0, 1)
		bad.emission_enabled = true
		bad.emission = Color(1, 0, 1)
		bad.emission_energy_multiplier = 2.0
		return bad
	var s: Surface = t[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = s.albedo
	m.metallic = s.metallic
	m.roughness = s.roughness
	if s.emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = s.emission
		m.emission_energy_multiplier = s.emission_energy
	_cache[key] = m
	return m


static func make_unique(key: String) -> StandardMaterial3D:
	return make(key).duplicate() as StandardMaterial3D


## Drop the cache. Only needed by tests that assert freshly-built materials.
static func clear_cache() -> void:
	_cache = {}


# --- environment --------------------------------------------------------------

static func make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _hex("#0B0908")

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _hex("#7C8794")
	env.ambient_light_energy = 0.42

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.0

	# Plain distance fog, NOT volumetric: volumetric fog does not exist in the
	# Compatibility backend the web build uses, so it would be a setting that
	# looks right in the editor and does nothing on itch.io.
	env.fog_enabled = true
	# WARM, not cool. The first pass used a blue-grey haze (#2A2F38) and the
	# browser capture came back reading as a blue night scene, not a gold mine:
	# with no walls yet, fog colour IS the background for most of the frame.
	env.fog_light_color = _hex("#3A2E22")
	env.fog_light_energy = 1.0
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0

	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	return env


static func make_forge_environment() -> Environment:
	var env := make_environment()
	env.background_color = _hex("#140C07")
	env.ambient_light_color = _hex("#C98A4E")
	env.ambient_light_energy = 0.55
	# Warm, denser haze: heat shimmer and furnace smoke, and it hides the far
	# wall so the cavern reads bigger than the box it is.
	env.fog_light_color = _hex("#6B3D1C")
	env.fog_density = 0.020
	# The molten pours are genuine HDR sources, so let them bloom properly.
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 1.1
	return env


## The forge key light: a low, hot up-light standing in for the pour glow.
static func make_forge_light() -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = _hex("#FF8A3C")
	o.light_energy = 6.0
	o.omni_range = 22.0
	o.omni_attenuation = 1.2
	o.shadow_enabled = false
	return o


## The cool, dim key light. A mine has no sun; this is the fill that keeps
## silhouettes legible, and the warm omnis below are the real light sources.
static func make_key_light() -> DirectionalLight3D:
	var d := DirectionalLight3D.new()
	d.light_color = _hex("#A8BCD2")
	d.light_energy = 0.7
	d.shadow_enabled = true
	d.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	return d


## A lantern. These are the readability fix AND on-model at the same time:
## every reference lights the mine with warm lamps hung on the timber posts.
static func make_lantern_light() -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = _hex("#FFB765")
	o.light_energy = 3.6
	o.omni_range = 17.0
	o.omni_attenuation = 1.5
	o.shadow_enabled = false     # dozens of these; shadows would cost the web build
	return o
