extends LevelBase

var _boss_arena_active: bool = false


func _ready() -> void:
	level_data = preload("res://src/resources/level_02_data.tres")
	super()
	# Cave level — Lil Blunt wears his miner gear here.
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		p.set_outfit(Player.Outfit.MINER)
	_setup_blaze_portal(Vector2(2100, 280), 2500, 2)
	_setup_depth_routes()
	AudioManager.set_reverb_profile("cave")
	# play_playlist + the intro voice, except on a RETURN from Blaze Rush (LevelBase).
	_start_stage_audio(["res://src/assets/music/level02_theme.ogg", "res://src/assets/music/level02_theme_alt.ogg", "res://src/assets/music/lil_blunt_theme.mp3"], "stage2_intro")

func _setup_depth_routes() -> void:
	# SPEEDRUNNER — crystal one-ways, mirrored left/right around the shaft.
	var crystal_oneways := [Vector2(1050, 470), Vector2(1250, 380), Vector2(1450, 290), Vector2(1650, 380), Vector2(1850, 470)]
	for pos: Vector2 in crystal_oneways:
		var plat := preload("res://src/level/one_way_platform.tscn").instantiate()
		plat.global_position = pos
		add_child(plat)
		var deck := plat.get_node_or_null("Deck")
		if deck:
			deck.color = Color(0.55, 0.85, 1.0, 1.0)  # crystal cyan
		EntitySpawner.spawn("coin_sol", pos + Vector2(0, -34), self)
		EntitySpawner.spawn("coin_diamonds", pos + Vector2(52, -34), self)
	var ladder1 := preload("res://src/level/ladder.tscn").instantiate()
	ladder1.global_position = Vector2(1420, 300)
	ladder1.height = 350.0
	ladder1.top_exit_offset = Vector2(130, -20)  # -> platform centre (1550, 280)
	add_child(ladder1)

	var ladder2 := preload("res://src/level/ladder.tscn").instantiate()
	ladder2.global_position = Vector2(3060, 250)
	ladder2.height = 400.0
	ladder2.top_exit_offset = Vector2(90, 30)  # -> platform centre (3150, 280)
	add_child(ladder2)
	# EXPLORER — secret walls hugging the pit edges (lore/tips/shards).
	for wall_pos: Vector2 in [Vector2(468, 586), Vector2(1968, 586), Vector2(3468, 586)]:
		var wall := preload("res://src/level/secret_wall.tscn").instantiate()
		wall.global_position = wall_pos
		add_child(wall)
	var vault_bridge := StaticBody2D.new()
	vault_bridge.collision_layer = 1
	var bcol := CollisionShape2D.new()
	var brect := RectangleShape2D.new()
	brect.size = Vector2(100, 70)
	bcol.shape = brect
	bcol.position = Vector2(2450, 685)  # fills the 2400-2500 pit, surface at y=650
	vault_bridge.add_child(bcol)
	var bdeck := ColorRect.new()
	bdeck.size = Vector2(100, 70)
	bdeck.position = Vector2(2400, 650)
	bdeck.color = Color(0.2, 0.28, 0.4, 1.0)  # match the crystal-cavern platform tone
	vault_bridge.add_child(bdeck)
	add_child(vault_bridge)

	var diamond_door := preload("res://src/level/vault_door.tscn").instantiate()
	diamond_door.protocol = "diamonds"
	diamond_door.realm_path = "res://src/level/diamond_vault_realm.tscn"
	diamond_door.global_position = Vector2(2450, 650)
	add_child(diamond_door)

func _on_boss_trigger(body: Node2D) -> void:
	if body.is_in_group("player") and not _boss_arena_active:
		_boss_arena_active = true
		# Raise the entry wall behind the player once they're actually inside.
		# It is NOT built at level load — doing so sealed the boss off entirely.
		arm_boss_arena_seal()
		set_boss_background()
		ScreenShake.zoom_to(0.85, 0.5)
		AudioManager.set_reverb_profile("boss")
		var boss := preload("res://src/boss/distributor.tscn").instantiate()
		boss.global_position = boss_spawn.global_position
		var arena: Dictionary = level_data.boss_arena
		var ax0: float = float(arena.get("start_x", 0.0))
		var ax1: float = float(arena.get("end_x", 0.0))
		var ay: float = float(boss_spawn.global_position.y)
		boss.arena_min = Vector2(ax0, ay - 320.0)
		boss.arena_max = Vector2(ax1, ay + 120.0)
		add_child(boss)
		AudioManager.play_playlist(["res://src/assets/music/boss02_theme.ogg", "res://src/assets/music/boss02_theme_alt.ogg"])
		AudioManager.play_voice("boss2_intro")
