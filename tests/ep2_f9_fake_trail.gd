extends Node3D
## Fixture for ep2_auction_road_f9_test: the three things the auction road borrows from the trail at the fork (its visuals with the drawn
## branch, its WorldEnvironment and its sun), lit the trail's golden way, without building the whole trail room.
var _visuals: Node3D
var _env_node: WorldEnvironment
var _sun: DirectionalLight3D


func build() -> void:
	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)
	Ep2LakeRoad.build(_visuals)
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.36, 0.50, 0.66)
	sky.sky_horizon_color = Color(0.92, 0.74, 0.52)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.tonemap_white = 1.6
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.ambient_light_color = Color(0.7, 0.6, 0.5)
	_env_node = WorldEnvironment.new()
	_env_node.environment = env
	add_child(_env_node)
	_sun = DirectionalLight3D.new()
	_sun.light_energy = 1.7
	_sun.rotation = Vector3(deg_to_rad(-22.0), deg_to_rad(60.0), 0)
	add_child(_sun)
