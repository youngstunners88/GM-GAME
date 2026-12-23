class_name LevelBase
extends Node2D

@export var level_data: LevelData

@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var boss_trigger: Area2D = $BossTrigger
@onready var boss_spawn: Marker2D = $BossSpawn

var level_start_ms: int = 0

## Full-level-width x-ranges the kill zone must NOT cover (world space),
## registered before `_setup_kill_zone()` runs — see `_register_kill_zone_gaps()`.
var kill_zone_gaps: Array[Vector2] = []

const KILL_ZONE_EDGE_MARGIN: float = 3000.0

func _ready() -> void:
	level_start_ms = Time.get_ticks_msec()
	Engine.time_scale = 1.0
	_register_kill_zone_gaps()
	DifficultyManager.tuning_ready.connect(_on_difficulty_ready, CONNECT_ONE_SHOT)
	DifficultyManager.refresh()
	if boss_trigger:
		# deferred: the engine refuses hitbox and shape changes while it is reporting contacts
		boss_trigger.body_entered.connect(_on_boss_trigger, CONNECT_DEFERRED)
	if level_data and level_data.level_index >= 1:
		GameManager.current_level = level_data.level_index
	_setup_background()
	_setup_geometry()
	_setup_parallax()
	_setup_kill_zone()
	_setup_entities()
	_setup_boss_arena()
	_spawn_player()
	_setup_camera_limits()
	_setup_hud()
	_apply_token_perks()
	if level_data and level_data.level_index >= 1:
		GameManager.capture_stage_checkpoint()
		GameManager.save_session()
	StateMachine.change_state(StateMachine.State.PLAYING)
	# S10 T6/T7 — test-only boss warp, fired after the whole _ready chain (incl.
	# subclass geometry) has run. No-op unless the page is loaded with ?boss=N.
	call_deferred("_maybe_debug_boss_warp")
	call_deferred("_maybe_debug_spawn_warp")

func _maybe_debug_boss_warp() -> void:
	if level_data == null or level_data.boss_arena.is_empty():
		return
	var want := _requested_boss_warp()
	if want <= 0 or want != level_data.level_index:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or boss_trigger == null:
		return
	var start_x: float = level_data.boss_arena.get("start_x", 0.0)
	# Just inside the arena, east of the entry trigger, so the normal seal +
	# spawn logic runs identically to a walked-in approach.
	player.global_position = Vector2(start_x + 120.0, player.global_position.y)
	_on_boss_trigger(player)
	# Harness fast boss kill for the transition probe (stage 3 only). A complete no-op unless the web build carries
	# the gm_harness feature tag (GM_HARNESS=1 scripts/ep2-local-export.sh); see src/debug/harness_hooks.gd.
	preload("res://src/debug/harness_hooks.gd").kill_boss_after(self, level_data.level_index)

## Reads the `?boss=N` query param on web (0 if absent / not a web build).
## Tiny + side-effect-free so it cannot affect a normal production load.
func _requested_boss_warp() -> int:
	if not OS.has_feature("web"):
		return 0
	var q: Variant = JavaScriptBridge.eval(
		"new URLSearchParams(window.location.search).get('boss') || ''", true)
	var s := str(q)
	return int(s) if s.is_valid_int() else 0

func _maybe_debug_spawn_warp() -> void:
	if not OS.has_feature("web"):
		return
	var q: Variant = JavaScriptBridge.eval(
		"new URLSearchParams(window.location.search).get('spawn_x') || ''", true)
	var s := str(q)
	if not s.is_valid_float():
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	player.global_position = Vector2(s.to_float(), player.global_position.y)

# The three parallax sprites (far/mid/near) all sample the level's key art;
# kept as an array so the boss-arena swap can retexture every depth at once.
var _backdrop_sprites: Array[Sprite2D] = []

const TILE_SAFE_PAD_PX: float = 2.0

func _setup_background() -> void:
	if not level_data or level_data.background_path == "":
		return
	var tex: Texture2D = load(level_data.background_path)
	if tex == null:
		return
	var pbg := ParallaxBackground.new()
	pbg.name = "BackdropParallax"
	pbg.layer = -20
	add_child(pbg)
	var layer := ParallaxLayer.new()
	var view_h: float = get_viewport_rect().size.y
	var view_w: float = get_viewport_rect().size.x
	var fill: float = maxf(
		(view_h + TILE_SAFE_PAD_PX) / float(tex.get_height()),
		(view_w + TILE_SAFE_PAD_PX) / float(tex.get_width()))
	var drawn_width: float = ceilf(tex.get_width() * fill)
	fill = drawn_width / float(tex.get_width())  # keep scale and period consistent
	layer.motion_scale = Vector2(0.35, 0.0)
	layer.motion_mirroring = Vector2(drawn_width, 0.0)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.scale = Vector2(fill, fill)
	# Very slight cool tint keeps foreground gameplay readable over the art
	# without draining the painting's colour.
	spr.modulate = Color(0.9, 0.9, 0.94, 1.0)
	layer.add_child(spr)
	pbg.add_child(layer)
	_backdrop_sprites.append(spr)

const BOSS_ART_FLOOR_ROW: float = 605.0
const BOSS_ART_SCALE: float = 1.15
var _boss_backdrop_sprite: Sprite2D
var _boss_backdrop_skirt: Control

func set_boss_background() -> void:
	if level_data == null or level_data.boss_background_path == "":
		return
	var tex: Texture2D = load(level_data.boss_background_path)
	if tex == null:
		return

	if not is_instance_valid(_boss_backdrop_sprite):
		var pbg := ParallaxBackground.new()
		pbg.layer = -19  # in front of the regular -20 level backdrop, still behind gameplay (0)
		add_child(pbg)
		var layer := ParallaxLayer.new()
		# motion_scale 1 = moves in lockstep with the camera, exactly like real
		# geometry, so the art can never develop a parallax gap against the
		# ground it is supposed to be sitting on.
		layer.motion_scale = Vector2(1.0, 1.0)
		layer.motion_mirroring = Vector2(float(tex.get_width()) * BOSS_ART_SCALE, 0.0)
		pbg.add_child(layer)
		_boss_backdrop_sprite = Sprite2D.new()
		_boss_backdrop_sprite.centered = false
		layer.add_child(_boss_backdrop_sprite)
	_boss_backdrop_sprite.texture = tex
	_boss_backdrop_sprite.scale = Vector2(BOSS_ART_SCALE, BOSS_ART_SCALE)

	# Align the art's illustrated floor to the arena's REAL ground surface.
	var start_x: float = level_data.boss_arena.get("start_x", 0.0)
	var floor_y := _floor_y_at(start_x)
	var top_y := floor_y - BOSS_ART_FLOOR_ROW * BOSS_ART_SCALE
	_boss_backdrop_sprite.position = Vector2(0.0, top_y)

	if is_instance_valid(_boss_backdrop_skirt):
		_boss_backdrop_skirt.queue_free()
	var skirt := TextureRect.new()
	skirt.name = "BossBackdropSkirt"
	skirt.texture = tex
	skirt.stretch_mode = TextureRect.STRETCH_TILE
	# Darkened, not blackened: the art still reads through it as underground
	# rock rather than as an empty band.
	skirt.modulate = Color(0.42, 0.40, 0.50, 1.0)
	skirt.z_index = -6
	skirt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skirt.position = Vector2(-400.0, floor_y - 4.0)
	skirt.size = Vector2(level_data.bounds.x + 800.0, 1200.0)
	add_child(skirt)
	_boss_backdrop_skirt = skirt

## The ground segment's own Y at a given world X — used to align the boss
## backdrop's illustrated floor with the REAL collision surface instead of a
## guessed constant.
func _floor_y_at(x: float) -> float:
	for seg in level_data.ground_segments:
		if x >= seg.x and x < seg.x + seg.z:
			return seg.y
	push_warning("LevelBase._floor_y_at: no ground segment covers x=%.0f — falling back to kill_zone_y" % x)
	return level_data.kill_zone_y

func _setup_parallax() -> void:
	# Skip the flat color bands when a painted backdrop is present.
	if level_data and level_data.background_path != "":
		return
	if not level_data or level_data.parallax_layers.is_empty():
		return
	var bg := ParallaxBackground.new()
	add_child(bg)
	move_child(bg, 0)
	for layer_data in level_data.parallax_layers:
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(layer_data.get("speed", 0.5), 0.0)
		layer.motion_mirroring = Vector2(level_data.bounds.x, 0.0)
		var rect := ColorRect.new()
		rect.color = layer_data.get("color", Color.WHITE)
		rect.size = Vector2(level_data.bounds.x, layer_data.get("height", 100))
		rect.position = Vector2(0.0, layer_data.get("y", 0.0))
		layer.add_child(rect)
		bg.add_child(layer)

func _setup_geometry() -> void:
	# Ground + floating platforms get a dark body with a bright lip so they
	# read as solid ledges over the painted backdrop.
	for segment in level_data.ground_segments:
		_create_platform(segment.x, segment.y, segment.z, segment.w, level_data.platform_body_color, level_data.platform_lip_color)
	for platform in level_data.platforms:
		_create_platform(platform.x, platform.y, platform.z, platform.w, level_data.floating_platform_body_color, level_data.floating_platform_lip_color, false, true)

const BLOCK_TEX := preload("res://src/assets/sprites/tile_block-chain.png")

func _create_platform(x: float, y: float, w: float, h: float, body_color: Color, lip_color: Color = Color(0.5, 0.9, 0.6, 1.0), one_way: bool = false, soft_platform: bool = false) -> void:
	var plat := StaticBody2D.new()
	plat.position = Vector2(x, y)
	plat.collision_layer = 1
	if soft_platform:
		plat.add_to_group("boss_soft_platform")

	# Dark base under the blocks so gaps between tiles read as solid, not
	# see-through, and the platform still contrasts the painted backdrop.
	var base := ColorRect.new()
	base.color = body_color
	base.size = Vector2(w, h)
	plat.add_child(base)

	# Blockchain blocks: the tile texture repeated across the platform. This is
	# the subtle blockchain-tech theme in the level geometry itself — every
	# ledge is literally a chain of blocks. texture_repeat tiles the 96px cube.
	var blocks := Sprite2D.new()
	blocks.texture = BLOCK_TEX
	blocks.centered = false
	blocks.region_enabled = true
	blocks.region_rect = Rect2(0, 0, w, max(h, 24.0))
	blocks.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	blocks.position = Vector2(0, min(0.0, h - 24.0))
	blocks.modulate = Color(
		0.55 + lip_color.r * 0.55,
		0.55 + lip_color.g * 0.45,
		0.55 + lip_color.b * 0.45,
		1.0)
	plat.add_child(blocks)

	# Drop shadow under the lip — gives the ledge thickness so it reads as a
	# solid object rather than a flat sticker on the backdrop.
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.30)
	shade.size = Vector2(w, min(6.0, h))
	shade.position = Vector2(0, min(4.0, h))
	plat.add_child(shade)

	# Bright top lip — a glowing edge so the standable surface is unmistakable.
	var lip := ColorRect.new()
	lip.color = lip_color
	lip.size = Vector2(w, min(4.0, h))
	plat.add_child(lip)

	# Warm highlight inset just under the lip, and darker edge caps at both
	# ends: cheap bevel that reads as carved rock/metal instead of a bar.
	var inner := ColorRect.new()
	inner.color = Color(lip_color.r, lip_color.g, lip_color.b, 0.28)
	inner.size = Vector2(w, 2.0)
	inner.position = Vector2(0, min(4.0, h))
	plat.add_child(inner)
	for cap_x: float in [0.0, w - 3.0]:
		var cap := ColorRect.new()
		cap.color = Color(0.0, 0.0, 0.0, 0.35)
		cap.size = Vector2(3.0, h)
		cap.position = Vector2(cap_x, 0.0)
		plat.add_child(cap)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h)
	col.shape = shape
	col.position = Vector2(w / 2, h / 2)
	# One-way (floating ledges only): solid to land on from above, passable
	# from the side/below. Godot's one-way normal points "up" in the shape's
	# local space by default, which is what we want for a floor plate.
	col.one_way_collision = one_way
	plat.add_child(col)

	add_child(plat)

func _register_kill_zone_gaps() -> void:
	pass

func _setup_kill_zone() -> void:
	var full_width: float = level_data.bounds.x
	var y_centre: float = level_data.kill_zone_y + 175.0
	for interval: Vector2 in _kill_zone_strip_intervals(full_width):
		_build_kill_zone_strip(interval.x, interval.y, y_centre)
	_build_kill_zone_strip(-KILL_ZONE_EDGE_MARGIN, 0.0, y_centre)
	_build_kill_zone_strip(full_width, full_width + KILL_ZONE_EDGE_MARGIN, y_centre)

func _kill_zone_strip_intervals(full_width: float) -> Array[Vector2]:
	if kill_zone_gaps.is_empty():
		return [Vector2(0.0, full_width)]
	var gaps := kill_zone_gaps.duplicate()
	gaps.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var intervals: Array[Vector2] = []
	var cursor := 0.0
	for gap: Vector2 in gaps:
		var gap_lo: float = clampf(gap.x, 0.0, full_width)
		var gap_hi: float = clampf(gap.y, 0.0, full_width)
		if gap_lo > cursor:
			intervals.append(Vector2(cursor, gap_lo))
		cursor = maxf(cursor, gap_hi)
	if cursor < full_width:
		intervals.append(Vector2(cursor, full_width))
	return intervals

func _build_kill_zone_strip(x_lo: float, x_hi: float, y_centre: float) -> void:
	var w: float = x_hi - x_lo
	if w <= 0.0:
		return
	var kill_zone := Area2D.new()
	kill_zone.add_to_group("hazard")
	kill_zone.collision_layer = 0
	kill_zone.collision_mask = 2
	# Make the pit a tall band, not a 50px sliver — a fast fall (up to
	# max_fall_speed 720 px/s ≈ 12px/frame) can't tunnel past 400px, and it
	# also catches a player who clips slightly into level geometry.
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 400)
	col.shape = shape
	kill_zone.add_child(col)
	kill_zone.position = Vector2(x_lo + w / 2.0, y_centre)
	kill_zone.body_entered.connect(func(body: Node2D) -> void:
		# Pit falls are a HARD fail: pit_death() plays the devastating sound and
		# costs a LIFE (not just health). Falls back to die() only if a custom
		# player somehow lacks it.
		if body.is_in_group("player") and body.has_method("pit_death"):
			body.pit_death()
		elif body.is_in_group("player") and body.has_method("die"):
			body.die()
	)
	add_child(kill_zone)

func _setup_entities() -> void:
	# Spawn enemies
	for enemy_data in level_data.enemy_spawns:
		var entity := EntitySpawner.spawn(enemy_data.get("type", ""), enemy_data.get("pos", Vector2.ZERO), self)
	# Spawn collectibles
	for collectible_data in level_data.collectible_spawns:
		var entity := EntitySpawner.spawn(collectible_data.get("type", ""), collectible_data.get("pos", Vector2.ZERO), self)
	# Spawn powerups
	for powerup_data in level_data.powerup_spawns:
		var entity := EntitySpawner.spawn(powerup_data.get("type", ""), powerup_data.get("pos", Vector2.ZERO), self)
	# Spawn breakable blocks
	for block_pos in level_data.breakable_blocks:
		var entity := EntitySpawner.spawn("breakable_block", block_pos, self)
	# Checkpoints — level_index must be a pre-add_child prop like MineCart's
	# cart_type: Checkpoint._ready() reads it immediately on body_entered wiring.
	for i in range(level_data.checkpoints.size()):
		EntitySpawner.spawn("checkpoint", level_data.checkpoints[i], self,
			{"checkpoint_id": i, "level_index": level_data.level_index})
	# Spawn melt forges (Level 3 whitepaper mechanic)
	for forge_data in level_data.melt_forges:
		var entity := EntitySpawner.spawn("melt_forge", forge_data.get("pos", Vector2.ZERO), self)
	for cart_data in level_data.mine_carts_fast:
		EntitySpawner.spawn("mine_cart", cart_data.get("pos", Vector2.ZERO), self,
			{"cart_type": MineCart.CartType.FAST})
	for cart_data in level_data.mine_carts_slow:
		EntitySpawner.spawn("mine_cart", cart_data.get("pos", Vector2.ZERO), self,
			{"cart_type": MineCart.CartType.SLOW})

## The arena's backdrop, music and first line, read while the level loads: stepping into the arena then reads nothing.
var _boss_media: Array[Resource] = []

func _keep_boss_media() -> void:
	var n: int = level_data.level_index
	var paths: Array[String] = [level_data.boss_background_path]
	for track in ["theme", "theme_alt"]:
		paths.append("res://src/assets/music/boss%02d_%s.ogg" % [n, track])
	paths.append(AudioManager.voice_path("boss%d_intro" % n))
	paths.append_array(BossVoiceSystem.line_paths(["tax", "crystal", "bandit"][clampi(n - 1, 0, 2)], "intro"))
	for path in paths:
		if path != "" and ResourceLoader.exists(path):
			_boss_media.append(load(path))

func _setup_boss_arena() -> void:
	if level_data.boss_arena.is_empty():
		return
	_keep_boss_media()
	var end_x: float = level_data.boss_arena.get("end_x", 0.0)
	if end_x > 0:
		_create_wall(end_x, 400, 20, 600, true)

## Arm the entry wall. Called from each level's _on_boss_trigger; the wall is
## not built until the player has genuinely crossed into the arena, because
## the trigger fires while they are still WEST of start_x.
func arm_boss_arena_seal() -> void:
	if level_data.boss_arena.is_empty():
		return
	var start_x: float = level_data.boss_arena.get("start_x", 0.0)
	if start_x > 0.0:
		_seal_x = start_x
		set_process(true)

## -1 = seal not armed. Set by arm_boss_arena_seal().
var _seal_x: float = -1.0
## The entry wall, once raised. Kept so it can be taken back DOWN — see below.
var _seal_wall: StaticBody2D = null
var _seal_player_inside: bool = false

func _process(_delta: float) -> void:
	if _seal_x < 0.0:
		set_process(false)
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	if _seal_wall == null:
		# 60px of clearance so the wall never spawns on top of the player.
		if p.global_position.x > _seal_x + 60.0:
			_seal_wall = _create_wall(_seal_x, 400, 20, 600, true)
	elif p.global_position.x < _seal_x - 40.0:
		# Player is back outside (death + respawn at a western checkpoint):
		# drop the wall so they can walk in and re-engage.
		_seal_wall.queue_free()
		_seal_wall = null
	if p.global_position.x > _seal_x + 60.0:
		_seal_player_inside = true
	elif _seal_player_inside and p.global_position.x < _seal_x - 40.0:
		_seal_player_inside = false
		_end_boss_fight()

func _end_boss_fight() -> void:
	# `_boss_arena_active` is declared on each concrete level script, not here,
	# so it is cleared dynamically. get()/set() resolve it on the instance; the
	# guard keeps this a no-op for any level that has no boss.
	if get("_boss_arena_active") == null:
		return
	set("_boss_arena_active", false)
	for boss in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(boss):
			boss.queue_free()

func _create_wall(x: float, y: float, w: float, h: float, player_only: bool = false) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.position = Vector2(x, y)
	if player_only:
		wall.collision_layer = 256
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h)
	col.shape = shape
	wall.add_child(col)
	add_child(wall)
	return wall

func _spawn_player() -> void:
	var player := preload("res://src/player/player.tscn").instantiate()
	# Returning from a secret realm? Drop the player right back at the door they
	# entered (its saved position), then consume the return record.
	var sr: Dictionary = GameManager.secret_return
	if not sr.is_empty() and sr.get("scene_path", "") == scene_file_path:
		player.global_position = sr.get("position", Vector2(100, 500)) + Vector2(40, -50)
		GameManager.secret_return = {}
		add_child(player)
		return
	var checkpoint := GameManager.get_checkpoint(level_data.level_index)
	if checkpoint != Vector2.ZERO:
		player.global_position = checkpoint + Vector2(0, -50)
	elif player_spawn:
		player.global_position = player_spawn.global_position
	else:
		player.global_position = Vector2(100, 500)
	add_child(player)

func _setup_camera_limits() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("LevelBase: no player in group 'player' — camera limits not set")
		return
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		push_warning("LevelBase: player has no Camera2D child named 'Camera2D' — camera limits not set")
		return
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(level_data.bounds.x)
	cam.limit_bottom = int(level_data.kill_zone_y) + 100

func _on_difficulty_ready() -> void:
	# 1. Retro-apply Tax Collector slow-down to enemies that spawned before
	#    the analytics arrived (per-enemy meta guard prevents double-apply).
	if DifficultyManager.tax_speed_scale != 1.0:
		for e in get_tree().get_nodes_in_group("enemy"):
			if "patrol_speed" in e and e.get("analytics_id") == "tax" \
					and not e.has_meta("dd_scaled"):
				e.set_meta("dd_scaled", true)
				e.patrol_speed = e.patrol_speed * DifficultyManager.tax_speed_scale
	# 2. Slow runners get one extra mid-level checkpoint.
	if DifficultyManager.extra_checkpoint and level_data and level_data.checkpoints.size() >= 2:
		var a: Vector2 = level_data.checkpoints[0]
		var b: Vector2 = level_data.checkpoints[level_data.checkpoints.size() - 1]
		EntitySpawner.spawn("checkpoint", (a + b) / 2.0 + Vector2(0, -4), self,
			{"checkpoint_id": 90, "level_index": level_data.level_index})

## Glowing leaf near spawn; on pickup, draws a dotted guide line through the
## level's checkpoints for 5s. A nudge, not a walkthrough.
func _spawn_hint_leaf() -> void:
	if level_data == null or level_data.checkpoints.is_empty():
		return
	var leaf := Area2D.new()
	leaf.collision_layer = 0
	leaf.collision_mask = 2
	var spr := Sprite2D.new()
	spr.texture = load("res://src/assets/sprites/sprite_item_weed-leaf.png") \
			if ResourceLoader.exists("res://src/assets/sprites/sprite_item_weed-leaf.png") \
			else load("res://src/assets/sprites/sprite_item_eth-ring.png")
	spr.modulate = Color(0.7, 1.4, 0.7, 1.0)
	leaf.add_child(spr)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 30)
	cs.shape = rect
	leaf.add_child(cs)
	var anchor := player_spawn.global_position if player_spawn else Vector2(120, 500)
	leaf.global_position = anchor + Vector2(90, -20)
	leaf.body_entered.connect(func(b: Node2D) -> void:
		if b.is_in_group("player"):
			AudioManager.play_sfx("powerup")
			Web3Bridge.report_metric("powerup_used", {"type": "hint_leaf"})
			_show_hint_path()
			leaf.queue_free())
	add_child(leaf)

func _show_hint_path() -> void:
	var line := Line2D.new()
	line.width = 4.0
	line.default_color = Color(0.65, 1.0, 0.7, 0.65)
	line.z_index = 40
	for cp: Vector2 in level_data.checkpoints:
		line.add_point(cp)
	add_child(line)
	var tw := line.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(line, "modulate:a", 0.0, 0.8)
	tw.finished.connect(line.queue_free)

func _apply_token_perks() -> void:
	if not Engine.has_singleton("Web3Bridge") and not has_node("/root/Web3Bridge"):
		return
	if Web3Bridge.wallet_address == "":
		return
	if Web3Bridge.holds("smoke"):
		GameManager.activate_power_up("blaze", 30.0)
		Web3Bridge.track("perk_blaze")
	if Web3Bridge.holds("goldmine"):
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.modulate = Color(1.25, 1.12, 0.55, 1.0)  # golden GoldMine flex
		Web3Bridge.track("perk_golden")
	if Web3Bridge.holds("diamonds") and level_data and level_data.level_index == 1:
		_spawn_crystal_caverns_portal()
		Web3Bridge.track("perk_crystal_portal")

## Diamond-tinted bonus portal (DIAMONDS holders only). Reuses the secret-door
## warp so the on-chain perk unlocks a real, reachable bonus area rather than a
## cosmetic-only marker. Placed just past spawn so holders find it immediately.
func _spawn_crystal_caverns_portal() -> void:
	if not ResourceLoader.exists("res://src/level/secret_door.tscn"):
		return
	var portal := preload("res://src/level/secret_door.tscn").instantiate()
	var anchor := player_spawn.global_position if player_spawn else Vector2(100, 500)
	portal.global_position = anchor + Vector2(220, -8)
	add_child(portal)
	var spr := portal.get_node_or_null("Sprite")
	if spr:
		spr.modulate = Color(0.5, 0.9, 1.4, 1.0)  # crystal cyan

## Place this level's hidden Blaze Portal (Geometry-Dash secret run entrance).
## Locked until the player's accumulated score reaches `threshold`.
func _setup_blaze_portal(pos: Vector2, threshold: int, level_index: int) -> void:
	var portal := preload("res://src/dashmode/blaze_portal.tscn").instantiate()
	portal.global_position = pos
	portal.unlock_threshold = threshold
	portal.level_index = level_index
	add_child(portal)

func _start_stage_audio(paths: Array, voice: String = "", force_first: bool = false) -> void:
	var sr: Dictionary = GameManager.side_return
	GameManager.side_return = {}
	var came_back: bool = not sr.is_empty() \
			and int(sr.get("level", -1)) == level_data.level_index
	if came_back:
		if not AudioManager.is_playing_playlist(paths):
			AudioManager.play_playlist(paths, false)
		return
	AudioManager.play_playlist(paths, force_first)
	if voice != "":
		AudioManager.play_voice(voice)

func _setup_hud() -> void:
	# The pause menu wires its own buttons (src/ui/pause_menu.gd).
	add_child(preload("res://src/ui/pause_menu.tscn").instantiate())

func _on_boss_trigger(body: Node2D) -> void:
	pass  # Override in subclasses for boss arena logic
