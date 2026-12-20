class_name LilBluntVisual
extends Node2D

const OUTFIT_TEXTURES := {
	Player.Outfit.DEFAULT: "res://src/assets/sprites/sprite_lil-blunt_cowboy.png",
	Player.Outfit.MINER: "res://src/assets/sprites/sprite_lil-blunt_miner.png",
	Player.Outfit.CRYSTAL: "res://src/assets/sprites/sprite_lil-blunt_crystal.png",
}
## Collision box is 32×32 centred on this node; its floor line is +16 below.
const FEET_LOCAL_Y: float = 16.0

var _spr: Sprite2D

var _anim_speed_scale: float = 1.0

## Power-up tint applied over the art (cyan/green/red glows). WHITE = normal.
var color: Color = Color.WHITE:
	set(value):
		color = value
		if _spr:
			_spr.self_modulate = value

var facing_right: bool = true:
	set(value):
		facing_right = value
		if _spr:
			_spr.flip_h = not value
		if _anim:
			_anim.flip_h = not value
		if _tool:
			_tool.flip_h = not value
			_tool.position.x = _tool_x_offset if value else -_tool_x_offset
			_tool.rotation = _tool_hold_angle if value else -_tool_hold_angle

## Ground-movement flag driven by the player each physics frame; while true
## the sprite gets a light run-bob (rotation + hop) so walking reads as
## animation even with single-pose art.
var moving: bool = false

## Held tool (pickaxe/torch power-ups). Offset from node centre to the hand.
const TOOL_HAND_X: float = 14.0
var _tool: Sprite2D
var _tool_path: String = ""
var _tool_base_y: float = 0.0
var _tool_hold_angle: float = 0.35
var _tool_x_offset: float = TOOL_HAND_X
var _art_top_local: float = 0.0
var _art_feet_local: float = 0.0
var _art_offset_y: float = 0.0
var _glow: Sprite2D
var _glow_tween: Tween
var _bob_time: float = 0.0

const OUTFIT_FRAMES := {
	Player.Outfit.DEFAULT: "res://src/assets/sprites/frames_lil-blunt_cowboy.tres",
	Player.Outfit.MINER: "res://src/assets/sprites/frames_lil-blunt_miner.tres",
	Player.Outfit.CRYSTAL: "res://src/assets/sprites/frames_lil-blunt_crystal.tres",
}
## One-shots hold until finished instead of being overwritten by state anims.
const ONESHOT_ANIMS := ["attack", "hurt", "death"]
var _anim: AnimatedSprite2D
var _current_anim: String = ""


func _ready() -> void:
	_spr = Sprite2D.new()
	add_child(_spr)
	set_outfit(Player.Outfit.DEFAULT)

## Ambient pace scale, driven by Player.set_movement_scale(). 1.0 = normal.
func set_speed_scale(scale: float) -> void:
	_anim_speed_scale = scale
	if _anim:
		_anim.speed_scale = scale

## Drive the named animation ("idle", "run", "jump_up", "jump_down", "attack",
## "hurt", "death"). Safe to call every frame; no-ops gracefully until a
## SpriteFrames resource exists for the current outfit.
func play_animation(anim: String) -> void:
	if _anim == null or _anim.sprite_frames == null:
		_current_anim = anim
		return
	if _current_anim in ONESHOT_ANIMS and _anim.is_playing() and not anim in ONESHOT_ANIMS:
		return
	if not _anim.sprite_frames.has_animation(anim):
		return
	if _current_anim != anim or anim in ONESHOT_ANIMS:
		_current_anim = anim
		_anim.play(anim)

func _process(delta: float) -> void:
	var feet_y := FEET_LOCAL_Y - _spr.texture.get_height() / 2.0 + _art_offset_y
	var dir := 1.0 if facing_right else -1.0
	if moving:
		_bob_time += delta * _anim_speed_scale
		var stride := _bob_time * 16.0                 # step cadence
		var lift := absf(sin(stride)) * 4.0            # body rises between steps
		# Body: bounce + a small lean into the walk (reads as arm/shoulder swing).
		_spr.position.y = feet_y - lift
		_spr.rotation = sin(stride) * 0.05 + dir * 0.04
		# _tool is a sibling of _spr (not a child), so it gets none of the
		# bob above for free — apply the same lift here or the held item
		# visibly drifts from the hand while walking (see tool-hold-anchor).
		if _tool:
			_tool.position.y = _tool_base_y - lift
			_tool.rotation = (_tool_hold_angle if facing_right else -_tool_hold_angle) + sin(stride) * 0.05 * dir
	else:
		if _bob_time != 0.0:
			_bob_time = 0.0
			_spr.rotation = 0.0
			_spr.position.y = feet_y
			if _tool:
				_tool.position.y = _tool_base_y
				_tool.rotation = _tool_hold_angle if facing_right else -_tool_hold_angle

## Show/hide the held tool. Pass "" to clear. Path is cached so calling
## every frame is free.
func set_tool(path: String, tool_scale: float = 1.0) -> void:
	if path == _tool_path:
		return
	_tool_path = path
	if path == "":
		if _tool:
			_tool.queue_free()
			_tool = null
		_clear_glow()
		return
	if _tool == null:
		_tool = Sprite2D.new()
		add_child(_tool)
	var is_sidearm := path.contains("revolver")
	_tool_hold_angle = 0.12 if is_sidearm else 0.35
	_tool.rotation = _tool_hold_angle if facing_right else -_tool_hold_angle
	_tool.texture = load(path)
	_tool.scale = Vector2(tool_scale, tool_scale)
	_tool.flip_h = not facing_right
	var tex_height := float(_tool.texture.get_height()) if _tool.texture else 0.0
	var tex_width := float(_tool.texture.get_width()) if _tool.texture else 0.0
	if is_sidearm:
		var hip_y := _art_top_local + (_art_feet_local - _art_top_local) * 0.78
		_tool_base_y = hip_y
		var forward_offset := tex_width * tool_scale * 0.3
		_tool_x_offset = TOOL_HAND_X + forward_offset
	else:
		var grip_from_bottom := tex_height * 0.25
		var hand_y := _art_top_local + (_art_feet_local - _art_top_local) * 0.55
		_tool_base_y = hand_y - (tex_height / 2.0 - grip_from_bottom)
		_tool_x_offset = TOOL_HAND_X
	_tool.position = Vector2(
		_tool_x_offset if facing_right else -_tool_x_offset,
		_tool_base_y)
	if path.contains("torch"):
		_show_glow(tex_height)
	else:
		_clear_glow()

## Soft additive glow at the flame tip, gently pulsing. Purely cosmetic — no
## light/shadow rendering, so it costs nothing and needs no scene setup.
func _show_glow(tool_tex_height: float) -> void:
	if _glow == null:
		_glow = Sprite2D.new()
		_glow.texture = _make_glow_texture()
		_glow.modulate = Color(1.0, 0.75, 0.35, 0.55)
		_glow.material = CanvasItemMaterial.new()
		_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_tool.add_child(_glow)
		_glow_tween = create_tween().set_loops()
		_glow_tween.tween_property(_glow, "scale", Vector2(1.15, 1.15), 0.5) \
			.set_trans(Tween.TRANS_SINE)
		_glow_tween.tween_property(_glow, "scale", Vector2(0.9, 0.9), 0.5) \
			.set_trans(Tween.TRANS_SINE)
	_glow.position = Vector2(0, -tool_tex_height / 2.0 + 4.0)

func _clear_glow() -> void:
	if _glow_tween:
		_glow_tween.kill()
		_glow_tween = null
	if _glow:
		_glow.queue_free()
		_glow = null

## 16x16 radial-falloff dot, generated once and cached — no art dependency
## for a one-off cosmetic effect.
var _glow_tex: ImageTexture
func _make_glow_texture() -> ImageTexture:
	if _glow_tex:
		return _glow_tex
	var size := 16
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size / 2.0, size / 2.0)
	for x in range(size):
		for y in range(size):
			var d := Vector2(x, y).distance_to(center) / (size / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex

const RENDER_SCALE: float = 1.25

func set_outfit(outfit: int) -> void:
	if _spr == null:
		return
	var path: String = OUTFIT_TEXTURES.get(outfit, OUTFIT_TEXTURES[Player.Outfit.DEFAULT])
	_spr.texture = load(path)
	_spr.scale = Vector2(RENDER_SCALE, RENDER_SCALE)
	# Anchor feet to the collision floor so he stands ON platforms (scaled).
	_spr.position = Vector2(0.0, FEET_LOCAL_Y - _spr.texture.get_height() * RENDER_SCALE / 2.0)
	# _art_offset_y is applied by _measure_art_bounds() below, once the real
	# opaque bounds of THIS outfit are known.
	_spr.flip_h = not facing_right
	_spr.self_modulate = color
	_measure_art_bounds()
	# A tool equipped before an outfit swap must re-anchor to the new art.
	if _tool and _tool_path != "":
		var reapply := _tool_path
		_tool_path = ""
		set_tool(reapply)
	_setup_frames_for_outfit(outfit)

func _measure_art_bounds() -> void:
	var tex := _spr.texture
	if tex == null:
		return
	# All vertical offsets are in the sprite's SCALED render space (RENDER_SCALE),
	# so the opaque feet still land on the collision floor after the scale-up.
	var h := float(tex.get_height())
	var sprite_top := _spr.position.y - h * RENDER_SCALE / 2.0
	_art_top_local = sprite_top
	_art_feet_local = sprite_top + h * RENDER_SCALE
	var img := tex.get_image()
	if img == null:
		return
	var used := img.get_used_rect()
	if used.size.y <= 0:
		return
	_art_top_local = sprite_top + float(used.position.y) * RENDER_SCALE
	_art_feet_local = sprite_top + float(used.position.y + used.size.y) * RENDER_SCALE
	# Drop the art so its last opaque row lands exactly on the collision floor.
	_art_offset_y = FEET_LOCAL_Y - _art_feet_local
	_spr.position.y += _art_offset_y
	# Keep the cached bounds in the same local space as the re-seated sprite,
	# or the held-tool grip (derived from them) drifts by the same amount.
	_art_top_local += _art_offset_y
	_art_feet_local += _art_offset_y

## If a frame-sheet resource exists for this outfit, switch to animated mode.
func _setup_frames_for_outfit(outfit: int) -> void:
	var frames_path: String = OUTFIT_FRAMES.get(outfit, "")
	if frames_path == "" or not ResourceLoader.exists(frames_path):
		if _anim:
			_anim.visible = false
		_spr.visible = true
		return
	if _anim == null:
		_anim = AnimatedSprite2D.new()
		add_child(_anim)
	_anim.sprite_frames = load(frames_path)
	# Feet-anchor using the 64×64 frame spec from ASSET_MANIFEST.md, scaled to
	# match the static sprite's RENDER_SCALE so the animated outfit is the same
	# (slightly bigger) size and its feet still land on the floor.
	_anim.scale = Vector2(RENDER_SCALE, RENDER_SCALE)
	_anim.position = Vector2(0.0, FEET_LOCAL_Y - 32.0 * RENDER_SCALE)
	_anim.visible = true
	_spr.visible = false
	if _current_anim != "":
		play_animation(_current_anim)
