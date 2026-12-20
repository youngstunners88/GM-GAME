class_name Ep2SessionRoot
extends Node
## Episode 2 — persistent session root. Owns the runner↔chamber loop.
##
## This is the "persistent session root + separate scenes + explicit transition
## states" from architecture rail #5
## (.claude/skills/gm-game-episode2-gold-mine-runner/SKILL.md). The runner and
## runners are disposable; visited story chambers are isolated and retained for backtracking; everything that must survive a mode swap
## — health, cumulative track distance, GOLD totals, which chambers are done —
## lives here, above both of them.
##
## Rail #5 names five specific guards. Each is implemented and each has a
## headless assertion in tests/ep2_session_root_test.gd:
##
##   1. Double-triggered rewards → `_rewarded_chambers`.
##   2. Stale input → `_mode`. Input verbs are routed by mode and are hard
##      no-ops during TRANSITION.
##   3. Duplicate player → `_teardown_active()` frees and NULLS the outgoing
##      scene before the incoming one is instantiated.
##   4. Wrong resume position → `_completed_distance` accumulates the runner's
##      distance at the moment the chamber was entered.
##   5. Visited worlds use disabled isolated viewports; configure clears them for a new run.
##
## ECONOMY: the chamber computes its outcome and emits it; THIS is where it is
## committed to GoldMineSystem (mine_gold / auction pool credit).

signal mode_changed(mode: int)
signal chamber_committed(index: int, result: Dictionary)
signal session_complete
signal session_failed
## The touch profile or the suspended flag may have changed. MobileLayoutManager connects to it the first time it reads
## this node and refreshes at once (it also polls 5x a second, which is all a PAUSED tree can rely on).
signal touch_profile_changed

enum Mode { IDLE, RUNNER, CHAMBER, TRANSITION }

# --- TOUCH (skill ep2-mobile-touch; DECISIONS section 4) -----------------------------------------------------------
# This node IS the profile source for the on-screen controls. MobileLayoutManager reads `touch_profile()` from the first
# node in the group below that has it; the profile names are the manager's. Joined in `_ready` (so there is no gap at the
# hand-off reveal) and only AFTER the scene swap, so it never coexists with the Stage 3 film's legacy group node.
const TOUCH_GROUP := &"touch_controls_wanted"
const PROFILE_RUNNER := &"ep2_runner"
const PROFILE_FOOT := &"ep2_foot"
const PROFILE_FILM := &"ep2_film"
const PROFILE_NONE := &"none"
## Touch-only verbs (no key event, so they can never collide with W = jump + move_up). The layout buttons register them too;
## registering here as well keeps a test without a layout, or a router without a touch layer, working.
const TOUCH_SWIPE := &"ep2_touch_swipe"
const TOUCH_RELOAD := &"ep2_touch_reload"
const TOUCH_AIM := &"ep2_touch_aim"
const TOUCH_JUMP := &"ep2_touch_jump"
const TOUCH_ACTIONS: Array[StringName] = [TOUCH_SWIPE, TOUCH_RELOAD, TOUCH_AIM, TOUCH_JUMP]

const RUNNER_SCENE := preload("res://src/episode2/runner/runner_graybox.tscn")
const CHAMBER_SCENES := {
	"smelting_facility": preload("res://src/episode2/chamber/smelting_facility.tscn"),
	"miner_shaft": preload("res://src/episode2/chamber/miner_shaft.tscn"),
	# The INTERLUDE chain (founder 2026-10-09): after the hideout the runner is paused - a mine lift, then the bear woods.
	"mine_lift": preload("res://src/episode2/chamber/mine_lift.tscn"),
	"woods_quad": preload("res://src/episode2/chamber/woods_quad.tscn"),
	# Out of the woods (founder 2026-10-14): Bull drops Lil Blunt in the GoldMine town - the sheriff, the saloon, the draw.
	"gold_town": preload("res://src/episode2/chamber/gold_town.tscn"),
	"lake_trail": preload("res://src/episode2/chamber/lake_trail.tscn"),
	"logans_lake": preload("res://src/episode2/chamber/logans_lake.tscn"),
	# Logan's overlook -> the day-88 ridge (founder lock 2026-11-04): cover the Shipment down the river to Utah's dock.
	"river_cover": preload("res://src/episode2/chamber/river_cover.tscn"),
	# Back at the lake after Utah's dock -> the short diagonal ride to the auction grounds (founder brief 2026-11-08).
	"auction_road": preload("res://src/episode2/chamber/auction_road.tscn"),
}
const DEFAULT_CHAMBER := "miner_shaft"

const DEFAULT_GOLD_PRINCIPAL := 1000

var armory: Ep2ArmoryState = Ep2ArmoryState.new()
var _armory_save_due: float = -1.0
var _runner_armory_checkpoint: Dictionary = {}
## What he held before an armed cart leg ("" = his hands were empty): handed back when the leg reaches its chamber (H6).
var _held_before_runner: String = ""
var _town_save_due: float = 20.0
var section_checkpoint: Dictionary = {}
var _mode: int = Mode.IDLE
var _active: Node = null
var _plan: Array = []
var _segment: int = 0
var _completed_distance: float = 0.0
var _rewarded_chambers: Dictionary = {}   # index -> true, guard #1
## The segment index the CURRENTLY-LOADED chamber belongs to (guard #1 key).
var _chamber_segment: int = -1
## Which chamber of the current segment is loaded ("" = the segment's own). Interlude chambers chain: a chamber's result
## may carry `next_chamber` (load that one next, in the same segment) or `end_session` (the playable slice ends here).
var _chain_id: String = ""
var _chain_n: int = 0
var _commit_to_economy: bool = true
var _totals: Dictionary = {"gold_awarded": 0, "gold_forfeited": 0, "diamonds_burned": 0, "btc_paid": 0}
## The last profile / suspended flag announced through `touch_profile_changed`.
var _touch_last_profile: StringName = &""
var _touch_last_suspended: bool = false
var _portrait_foot_camera: Camera3D
var _foot_camera_aspect: Camera3D.KeepAspect
## A held verb that began as an input event must end as one. Resync after a pause or armory overlay.
var _duck_by_event: bool = false
var _aim_by_touch: bool = false

func _ready() -> void:
	for action: StringName in TOUCH_ACTIONS:
		TouchActions.ensure_action(action)
	add_to_group(TOUCH_GROUP)
	mode_changed.connect(_on_mode_changed_touch)

func configure(plan: Array, commit_to_economy: bool = true) -> void:
	_persist_town()
	farmer_trip.clear()
	Ep2DrawMusic.finish_lake(self)
	Ep2DrawMusic.finish(self)
	world_routes.clear()
	Ep2ArmoryState.install_actions()
	var manager: Node = get_node_or_null("/root/GameManager")
	armory = Ep2ArmoryState.new()
	if manager != null:
		armory.restore(manager.personal_armory, manager.highest_unlocked_level >= 3 or manager.current_level >= 3)
	armory.changed.connect(_persist_armory)
	_plan = plan.duplicate(true)
	_commit_to_economy = commit_to_economy
	_segment = 0
	_completed_distance = 0.0
	_rewarded_chambers.clear()
	_chamber_segment = -1
	_chain_id = ""
	_chain_n = 0
	_totals = {"gold_awarded": 0, "gold_forfeited": 0, "diamonds_burned": 0, "btc_paid": 0}
	_runner_armory_checkpoint.clear()
	_held_before_runner = ""
	_teardown_active()
	_mode = Mode.IDLE

## One-shot handoff for a chamber restored from a save (restore_section -> _enter_chamber).
var _resume_handoff: Dictionary = {}

func capture_section_checkpoint() -> void:
	if is_instance_valid(_active) and _active.has_method("remember_retaliation_entry"):
		_active.remember_retaliation_entry()
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager == null: return
	var room: String = _chain_id
	if _mode == Mode.CHAMBER and room == "": room = str(_plan[_segment].get("chamber", DEFAULT_CHAMBER))
	var state: Dictionary = manager.session_data().duplicate(true)
	state["personal_armory"] = armory.snapshot()
	section_checkpoint = {"version": 1, "episode": 2, "label": "Episode 2 — " + (room.replace("_", " ").capitalize() if room != "" else "mine run %d" % (_segment + 1)), "state": state,
		"section": {"segment": _segment, "mode": _mode, "room": room, "chain_n": _chain_n,
		"distance": _completed_distance, "rewarded": _rewarded_chambers.keys(), "totals": _totals.duplicate(true),
		# a save at the lake after Utah's dock resumes there, not at Logan's first meeting (founder brief 2026-11-08)
		"after_day88": is_instance_valid(_active) and _active is LogansLakeChamber and bool(_active.after_day88)}}
	if is_instance_valid(_active) and _active is GoldTownChamber and _active.handoff.has("playtest"):
		section_checkpoint.section["playtest"] = Ep2Playtest.PRESET     # a save in the warped town resumes at Dude's (Ep2Playtest)

func restore_section(record: Dictionary) -> bool:
	if not GameManager.valid_resume(record) or int(record.episode) != 2: return false
	var section: Dictionary = record.section
	var segment: int = SaveSafe.to_int(section.get("segment"), -1)
	if segment < 0 or segment >= _plan.size(): return false
	_segment = segment
	_completed_distance = clampf(SaveSafe.to_float(section.get("distance"), 0), 0, 1000000)
	_chain_n = clampi(SaveSafe.to_int(section.get("chain_n"), 0), 0, 64)
	_rewarded_chambers.clear()
	var rewarded: Variant = section.get("rewarded", [])
	if not rewarded is Array: return false
	for key in rewarded:
		var n: int = SaveSafe.to_int(key, -1)
		if n >= 0 and n < 6500: _rewarded_chambers[n] = true
	for key in _totals:
		_totals[key] = maxi(0, SaveSafe.to_int(SaveSafe.to_dict(section.get("totals", {})).get(key), 0))
	if int(section.mode) == Mode.RUNNER:
		_enter_runner()
	else:
		_chain_id = str(section.room)
		if not CHAMBER_SCENES.has(_chain_id): return false
		_resume_handoff = {"after_day88": true} if bool(section.get("after_day88", false)) else {}
		if section.get("playtest") == Ep2Playtest.PRESET and _chain_id == "gold_town":
			_resume_handoff = Ep2Playtest.town_handoff()      # a save in the warped town resumes at Dude's
		# Legacy saves already at the ridge had passed Logan's staging beat.
		if _chain_id == "river_cover" and not SaveSafe.to_dict(record.state.get("personal_armory", {})).has("day88_outflow_started"):
			armory.mark_day88_outflow_started()
		_enter_chamber()
		_resume_handoff = {}
	return true

## Founder playtest preset (Ep2Playtest): gear up, then the preset's room (Dude's stables, the lake after day-88, the day-88 ridge)
## through the same room entry Continue uses, with the handoff a save of that moment would carry.
func start_playtest(preset: String = Ep2Playtest.PRESET) -> void:
	Ep2Playtest.grant(armory, preset)
	_segment = 0
	_chain_id = Ep2Playtest.room(preset)
	_resume_handoff = Ep2Playtest.handoff(preset)
	_enter_chamber()
	_resume_handoff = {}

func start() -> void:
	if _plan.is_empty():
		return
	_enter_runner()

# --- Mode entry ---------------------------------------------------------------

func _enter_runner() -> void:
	_mode = Mode.TRANSITION
	_teardown_active()
	# A fresh leg gets a fresh completion marker. Coins stay in the runner's
	# `_gold` until the leg actually finishes; a retry or a failed leg therefore
	# cannot spend an earlier attempt's tunnel BTC at Rich's.
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		manager.runner_btc_credited = 0
	var seg: Dictionary = _plan[_segment]
	if bool(seg.get("armed", false)):
		# The cart leg is fought with the runner's own revolver hand (the Remington is the only gun the runner has). H6 (founder
		# 2026-12-12 "no changing of weaponary"): whatever he held before the leg goes back into his hands when it ends.
		_held_before_runner = armory.equipped if armory.can_select(armory.equipped) else ""
		armory.acquire(Ep2ArmoryState.REM)
		armory.select(Ep2ArmoryState.REM)
	armory.firearm(Ep2ArmoryState.REM).cancel_reload()  # runner owns its timed cylinder reload
	_runner_armory_checkpoint = armory.snapshot()
	var r: Node = RUNNER_SCENE.instantiate()
	add_child(r)
	_active = r
	r.setup(
		float(seg.get("chamber_z", 200.0)),
		seg.get("obstacles", []),
		seg.get("zip_segments", []),
		seg.get("archers", []),
		bool(seg.get("armed", false)),
		{
			"rail_events": seg.get("rail_events", []),
			"carts_start": seg.get("carts_start", [true, true, true]),
			"start_lane": int(seg.get("start_lane", 1)),
			"speed": seg.get("speed", {}),
			"ends_at_cliff": bool(seg.get("ends_at_cliff", false)),
		}
	)
	r.bind_armory(armory)
	r.chamber_reached.connect(_on_chamber_reached, CONNECT_ONE_SHOT)
	r.archer_down.connect(_on_runner_archer_down)
	r.shovel_bear_down.connect(_on_runner_shovel_bear_down)
	if r.has_signal("cliff_panic"):
		r.cliff_panic.connect(_warm_chamber_assets, CONNECT_ONE_SHOT)
		_runner_music_faded = false
		r.cliff_panic.connect(_on_cliff_panic_music)
	r.run_failed.connect(_on_run_failed, CONNECT_ONE_SHOT)
	_mode = Mode.RUNNER
	_sync_mouse_mode()
	capture_section_checkpoint()
	mode_changed.emit(_mode)

func _enter_chamber() -> void:
	_mode = Mode.TRANSITION
	_sync_mouse_mode()
	if _active and _active.has_method("get_distance"):
		_completed_distance += float(_active.get_distance())
	_teardown_active()
	var seg: Dictionary = _plan[_segment]
	var chamber_id: String = _chain_id if _chain_id != "" else str(seg.get("chamber", DEFAULT_CHAMBER))
	if not CHAMBER_SCENES.has(chamber_id):
		push_error("Ep2SessionRoot: unknown chamber id \"%s\"; falling back to %s" % [chamber_id, DEFAULT_CHAMBER])
		chamber_id = DEFAULT_CHAMBER
	var c: Node = CHAMBER_SCENES[chamber_id].instantiate()
	if not _resume_handoff.is_empty() and "handoff" in c:
		c.handoff = _resume_handoff.duplicate()
	add_child(c)
	_active = c
	_wire_chamber(c)
	c.setup(
		int(seg.get("gold_principal", DEFAULT_GOLD_PRINCIPAL)),
		seg.get("bears", []),
		int(seg.get("diamonds_paid", 0))
	)
	_restore_town(c)
	c.chamber_cleared.connect(_on_chamber_cleared, CONNECT_ONE_SHOT)
	c.chamber_failed.connect(_on_chamber_failed, CONNECT_ONE_SHOT)
	_chamber_segment = _segment
	_mode = Mode.CHAMBER
	capture_section_checkpoint()
	mode_changed.emit(_mode)

## Load the next chamber of a chain in the same segment (no runner in between). If it was built in the background
## (`_on_prebuild_requested`), the hand-over is ONE cut in the same frame: the player keeps his gaze and his held keys, there is no
## freeze, no blackout, no title card (founder 2026-10-11: "one motion").
func _enter_chamber_chained(segment: int) -> void:
	_mode = Mode.TRANSITION
	var gaze: Dictionary = {}
	if _active != null and _active.has_method("get_handoff"):
		gaze = _active.get_handoff()
	gaze.merge(_chain_carry, true)                       # G7/G6: the horse he mounted and where, from the room's result
	_chain_carry = {}
	var c: Node = null
	var seamless: bool = false
	# The viewport the next room was built in. Held in a local, not `_pb_vp`: activating the room runs its setup(), and the lift's
	# setup asks for the woods at once (a NEW `_pb_vp`). Freeing `_pb_vp` after activate used to free that new viewport and the woods
	# being built inside it, so the woods were built from scratch at the lift's exit (a long freeze) and set up without the hand-over
	# (back at their own entrance, Inferno's opening line again: founder 2026-10-25 "long painful delay ... the scene rewinds").
	var built_vp: SubViewport = _pb_vp
	_pb_vp = null
	if _pb_node != null and is_instance_valid(_pb_node) and _pb_id == _chain_id:
		c = _pb_node
		seamless = true
	else:
		if _pb_node != null and is_instance_valid(_pb_node):
			_pb_node.queue_free()
		if built_vp != null and is_instance_valid(built_vp):
			built_vp.queue_free()
		built_vp = null
		c = CHAMBER_SCENES[_chain_id].instantiate()
	_pb_node = null
	_pb_id = ""
	_portal_on = false
	var old: Node = _active
	# Mounting at Dude's (founder 2026-11-01: "the transition of the music when going to mount the horse ... is not smooth and there is
	# a glitch"): the trail ADOPTS the town's own streets, cast and sounds. Parking the town first moved that whole street into a
	# separate world and then straight back (two moves of the biggest scene in one frame, ~100 ms) and stopped every town sound
	# mid-note. The town is parked AFTER the trail has taken its streets, so they move once and keep playing.
	var adopt_town: bool = c is LakeTrailChamber and old is GoldTownChamber
	if old != null:
		if old.has_method("portal_detach"):old.portal_detach()
		if old is LogansLakeChamber: old.return_trail()   # K8: the lent trail goes home before the lake goes anywhere
		_persist_town()
		if old.get_parent() == self and not adopt_town:
			if seamless and old is LakeTrailChamber and c is LogansLakeChamber:
				# Ridden straight into the lake (founder 2026-11-07 "no pause, no sudden swap"): the trail stops drawing in this frame and
				# is put away in the next, so the hand-over frame carries only the lake's own start.
				old.hide()
				if old._hud_layer != null: old._hud_layer.hide()     # its HUD is a canvas layer: hiding the room does not reach it
				old.process_mode = Node.PROCESS_MODE_DISABLED
				get_tree().process_frame.connect(_park_next_frame.bind(old), CONNECT_ONE_SHOT)
			else:
				world_routes.park(self,old)
			# Isolated viewport retains the visited world without leaking its camera, sky or lights.
	_active = c
	_wire_chamber(c)
	if seamless:
		c.call("activate", self, gaze)
		if built_vp != null and is_instance_valid(built_vp):
			built_vp.queue_free()
	else:
		add_child(c)
		# Cold and prebuilt rooms consume the same production handoff. In particular a cold
		# trail -> lake must retain the shore arrival, rather than reset him to its default spawn.
		if "handoff" in c: c.handoff = gaze
		if c is Ep2Interlude: c.handoff_seamless = true
		c.setup(0, [], 0)
	if c is RiverCoverChamber and old is LogansLakeChamber:
		c.adopt_lake(old)                                  # the lake he just walked out of stays behind him
	if c is AuctionRoadChamber and old is LogansLakeChamber:
		c.adopt_lake(old)                                  # ...and behind him on the road to the auction (founder 2026-11-22: no teleport)
	if c is LakeTrailChamber and old is LogansLakeChamber:
		c.adopt_lake(old)                                  # J13: ...and at the trail's lake end when the trail is built fresh from the shore
	if c is AuctionRoadChamber and old is LakeTrailChamber:
		c.adopt_trail(old)                                 # off the lake trail at the fork (C7): the trail stays behind him, where it is
	if c is LogansLakeChamber and old is LakeTrailChamber:
		c.adopt_trail(old)                                 # K8: ...and behind him at the shore - the road he rode in on never changes
	if adopt_town:
		var woods: Node3D = world_routes.rooms.get("woods_quad",{}).get("node",null)
		c.adopt_departure(old,woods)
		if old.get_parent() == self:
			world_routes.park(self,old)
	_restore_town(c)
	# Out of the wood on the quad into the town: the wood stays on the town's horizon and the road back into it stays open.
	if c is GoldTownChamber and world_routes.rooms.has("woods_quad"):
		c.open_woods_return(world_routes.rooms.woods_quad.node)
	c.chamber_cleared.connect(_on_chamber_cleared, CONNECT_ONE_SHOT)
	c.chamber_failed.connect(_on_chamber_failed, CONNECT_ONE_SHOT)
	_chamber_segment = segment
	_mode = Mode.CHAMBER
	capture_section_checkpoint()
	mode_changed.emit(_mode)


# --- background build of the next chamber (skill ep2-interlude-chain: "no blackouts") -------------------------------------------

## Millisecond budget per frame for the background build; raised while the player is already waiting at the hand-over door.
const PREBUILD_MS := 7.0
const PREBUILD_MS_WAITING := 40.0
## A next room is usually requested AT a crossing (Lil Blunt walks into the lift and the woods are asked for in that frame). Its build
## steps hold off this long so the crossing itself and his first strides never share a frame with one (founder 2026-11-01: "the
## transition between the smelting facility and the elevator ... jams and glitches"). A room that is waiting on the build never holds off.
const PREBUILD_SETTLE := 1.0
var _pb_settle: float = 0.0
var world_routes := Ep2WorldRoutes.new()
var farmer_trip := Ep2FarmerTrip.new()
var _pb_node: Node = null
var _pb_id: String = ""
var _pb_vp: SubViewport = null


## A chamber asked for the next one to be built behind it: instantiate it hidden and let `_process` build it a few ms per frame.
func _on_prebuild_requested(chamber_id: String) -> void:
	if not CHAMBER_SCENES.has(chamber_id) or (_pb_node != null and is_instance_valid(_pb_node)):
		return
	var n: Node = CHAMBER_SCENES[chamber_id].instantiate()
	if n.has_method("bind_armory"):
		n.bind_armory(armory.detached_copy())
	if n.has_method("prebuild_begin"):
		# An off-screen viewport with its OWN world: the chamber is built, lit and drawn there (so the GPU compiles its shaders and
		# uploads its meshes now, a few ms per frame) without touching the camera / environment of the chamber being played.
		_pb_vp = SubViewport.new()
		_pb_vp.name = "PrebuildViewport"
		_pb_vp.size = Vector2i(320, 180)
		_pb_vp.own_world_3d = true
		_pb_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_pb_vp)
		_pb_vp.add_child(n)
		n.call("prebuild_begin")
	else:
		add_child(n)
	_pb_node = n
	_pb_id = chamber_id
	_pb_settle = PREBUILD_SETTLE


## THE OPEN DOOR (founder 2026-10-24: no transition at the hideout's elevator door - "the door should be open and we should be able to
## see the elevator from within the smelting facility"). A chamber that wants to show the next room through a doorway answers
## `portal_view_wanted()` with the view in the next room's frame (or {}). Once that room is fully built behind it, its off-screen
## viewport matches the screen's aspect at bounded resolution, and its camera follows the player's view
## every frame for the doorway composite. The hand-over itself is unchanged: the same instance is activated in the same frame.
var _portal_on: bool = false
const PortalMask := preload("res://src/episode2/art/portal_foreground_mask.gd")


func _drive_portal() -> void:
	var portal_node: Node = _pb_node
	var portal_vp: SubViewport = _pb_vp
	var portal_ready: bool = _pb_id != "" and is_prebuilt(_pb_id)
	if _active is SmeltingFacilityChamber and _active._world_revisit and world_routes.rooms.has("mine_lift"):
		portal_node=world_routes.rooms.mine_lift.node
		portal_vp=world_routes.rooms.mine_lift.viewport
		portal_ready=true
	var want: Dictionary = {}
	if _active != null and is_instance_valid(_active) and _active.has_method("portal_view_wanted"):
		want = _active.call("portal_view_wanted")
	var ok: bool = not want.is_empty() and portal_vp != null and is_instance_valid(portal_vp) and portal_ready \
		and portal_node.has_method("portal_view")
	if not ok:
		if _portal_on and _active != null and is_instance_valid(_active) and _active.has_method("portal_detach"):
			_active.call("portal_detach")
		if portal_vp != null and is_instance_valid(portal_vp) and (_portal_on or portal_ready):
			# nothing to show: stop drawing the next room. Once its warm-up views have been rendered, a built room behind a lift
			# ride or a long scene is not drawn again every frame (the whole woods cost a second world's draw calls).
			portal_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_portal_on = false
		return
	var portal_size: Vector2i = PortalMask.composite_size(get_viewport().get_visible_rect().size)
	if portal_vp.size != portal_size:
		portal_vp.size = portal_size
	if not _portal_on:
		portal_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		portal_node.call("portal_begin")
		_active.call("portal_attach", portal_vp.get_texture())
		_portal_on = true
	portal_node.call("portal_view", want)


## H2 (FIX THE SHIT 3, founder 2026-12-12: "the path to the forest where Lil Blunt came from with Inferno must still be accessible and visible
## after Lil Blunt mounts"). The wood is on the town's horizon and the road back into it is open only while the woods room is held in the
## world (Ep2WorldRoutes.rooms). On a straight run it is (he rode out of it); entered any other way - Continue, the dude preset his laptop
## needs - there was no wood at all: flat desert behind the stables, on foot and in the saddle, and riding north ended at nothing
## (measured on the real session path). So whenever the town, or the trail that carries its streets, has no wood, one is built in the
## background (its own off-screen world, its own few ms, never the story's prebuild slot), parked as a revisit, and drawn on the horizon.
var _ww_node: Node = null
var _ww_vp: SubViewport = null
const WORLD_WOODS_MS := 3.0


func _needs_world_woods() -> bool:
	if world_routes.rooms.has("woods_quad") or _active == null or not is_instance_valid(_active):
		return false
	if _active is GoldTownChamber:
		return true
	return _active is LakeTrailChamber and is_instance_valid((_active as LakeTrailChamber)._adopted_town)


func _drive_world_woods(budget_ms: float) -> void:
	if _ww_node == null or not is_instance_valid(_ww_node):
		_ww_node = null
		if not _needs_world_woods():
			return
		_ww_node = CHAMBER_SCENES["woods_quad"].instantiate()
		_ww_node.set("world_backdrop", true)
		_ww_node.bind_armory(armory)
		_ww_vp = SubViewport.new()
		_ww_vp.name = "WorldWoodsBuild"
		_ww_vp.size = Vector2i(320, 180)
		_ww_vp.own_world_3d = true
		_ww_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_ww_vp)
		_ww_vp.add_child(_ww_node)
		_ww_node.call("prebuild_begin")
		return
	if not bool(_ww_node.call("prebuild_step", budget_ms)):
		return
	var woods: Node = _ww_node
	var vp: SubViewport = _ww_vp
	_ww_node = null
	_ww_vp = null
	if world_routes.rooms.has("woods_quad"):             # the real one arrived meanwhile: it wins
		woods.queue_free()
		vp.queue_free()
		return
	woods.call("world_backdrop_ready")
	world_routes.park(self, woods)                       # its own retained world, like every room he has left
	vp.queue_free()
	if _active is GoldTownChamber:
		_active.open_woods_return(woods)
	elif _active is LakeTrailChamber and is_instance_valid((_active as LakeTrailChamber)._adopted_town):
		Ep2WoodsHorizon.adopt(_active._visuals, woods, -GoldTownChamber.DEPART_HORSE, ["ForestFloor"])   # K3: what the town draws


## True once the chamber named `chamber_id` is fully built in the background (the active chamber holds its exit until then).
func is_prebuilt(chamber_id: String) -> bool:
	return _pb_node != null and is_instance_valid(_pb_node) and _pb_id == chamber_id and bool(_pb_node.call("is_prebuilt"))


## J11 (founder 2026-12-14: "On the way back to Logan when he speaks the game is glitchy and pauses"): a build step runs whole inside one
## frame (the next room's people, his body, its first-person rig: 0.15-0.4 s each on a desktop, more in a browser), and on the web a long
## frame also stutters the voice. While the room says a recorded line is playing (`prebuild_quiet()`), the background build waits; it goes
## on in the breath after the line. A room that is waiting on the build to let him through is never held.
func prebuild_held_for_speech(waiting: bool) -> bool:
	if waiting or _pb_node == null or not is_instance_valid(_pb_node):
		return false
	return _active != null and _active.has_method("prebuild_quiet") and bool(_active.call("prebuild_quiet"))


## Advance the background build. `step()` (the deterministic tests) finishes it; `_process` spends a few ms per frame.
func _drive_prebuild(budget_ms: float) -> void:
	if _pb_node == null or not is_instance_valid(_pb_node):
		return
	if budget_ms >= 1.0e8 and _pb_node.has_method("prebuild_finish"):
		_pb_node.call("prebuild_finish")
	elif _pb_node.has_method("prebuild_step"):
		_pb_node.call("prebuild_step", budget_ms)


func _wire_chamber(c: Node) -> void:
	if c.has_method("bind_armory"):
		c.bind_armory(armory)
	if c.has_signal("weapon_granted"):
		c.weapon_granted.connect(func(id: String) -> void: armory.acquire(id, c.get_gun()))
	if c.has_signal("prebuild_requested") and not c.prebuild_requested.is_connected(_on_prebuild_requested):
		c.prebuild_requested.connect(_on_prebuild_requested)
	if c is LogansLakeChamber and not c.shipment_staged.is_connected(capture_section_checkpoint):
		c.shipment_staged.connect(capture_section_checkpoint)
	if "handoff_ready" in c:
		c.set("handoff_ready", func() -> bool: return _pb_node == null or not is_instance_valid(_pb_node) or bool(_pb_node.call("is_prebuilt")))

## The film is requested while Lil Blunt is still panicking on the cart, so the cut to it never waits on a read. The hideout's own
## models used to be requested here too (every .glb in two folders); Ep2HideoutWarm now reads exactly the ones the room uses before
## the cart starts, and on the non-threaded web build that request did its work on the game thread at the end of the runner.
func _warm_chamber_assets(_level: int = 0) -> void:
	if ResourceLoader.exists(SmeltingFacilityChamber.FILM_VIDEO):
		ResourceLoader.load_threaded_request(SmeltingFacilityChamber.FILM_VIDEO)

## Founder 2026-10-04: the mine music must phase out BEFORE Lil Blunt goes into the film (the film brings the stage
## theme in itself). Panic level 2 is ~90 m before the mouth (~3.5 s at speed): a 3 s fade ends right at the cut.
const RUNNER_MUSIC_FADE_LEVEL := 2
const RUNNER_MUSIC_FADE_SECONDS := 3.0
var _runner_music_faded: bool = false
func _on_cliff_panic_music(level: int) -> void:
	if level >= RUNNER_MUSIC_FADE_LEVEL and not _runner_music_faded and has_node("/root/AudioManager"):
		_runner_music_faded = true
		get_node("/root/AudioManager").fade_out_music(RUNNER_MUSIC_FADE_SECONDS)

func _teardown_active() -> void:
	if _active:
		_persist_town()
		_active.queue_free()
		_active = null
	if _pb_node != null and is_instance_valid(_pb_node) and _chain_id == "":
		_pb_node.queue_free()
		_pb_node = null
		_pb_id = ""
		if _pb_vp != null:
			_pb_vp.queue_free()
			_pb_vp = null

# --- Signal handlers ----------------------------------------------------------

func _on_chamber_reached() -> void:
	if _mode != Mode.RUNNER:
		return
	# Tunnel BTC becomes purse BTC only when the leg FINISHES. Mark the amount
	# before purse_add emits: even a re-entrant listener cannot pay this leg a
	# second time. setup()/retry keeps the coins in the runner and reaches no
	# handler, so failed attempts credit nothing.
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null and _active != null and _active.has_method("get_gold"):
		var run_btc: int = int(_active.get_gold())
		if run_btc > 0 and int(manager.runner_btc_credited) == 0:
			manager.runner_btc_credited = run_btc
			manager.purse_add("btc", run_btc)
	if _held_before_runner != "":
		armory.hand_back(_held_before_runner)            # H6: the cart's Remington was lent for the ride; his own choice comes back
	_held_before_runner = ""
	_enter_chamber()

func _on_runner_archer_down(_archer_id: String) -> void:
	GameManager.tally_bear("archer")
	GameManager.purse_add_btc(0.5)
	AudioManager.play_sfx("coin")

func _on_runner_shovel_bear_down(_obstacle_index: int) -> void:
	GameManager.tally_bear("shovel")
	GameManager.purse_add_btc(0.5)
	AudioManager.play_sfx("coin")

## The second half of a ride-in hand-over (see `_enter_chamber_chained`): the room he left is kept as it was, one frame later.
func _park_next_frame(old: Node) -> void:
	if is_instance_valid(old) and old.get_parent() == self and old != _active:
		old.show()
		if old._hud_layer != null: old._hud_layer.show()
		world_routes.park(self, old)


func _on_chamber_cleared(result: Dictionary) -> void:
	armory.active_gun().cancel_reload()
	_persist_armory()
	var manager: Node = get_node_or_null("/root/GameManager")
	# The handoff runs this same frame. The save timer armed above writes after
	# the crossing, rather than putting a synchronous save in the doorway.
	var lift_crossing: bool = _active is SmeltingFacilityChamber and str(result.get("next_chamber", "")) == "mine_lift"
	if manager != null and not lift_crossing:
		manager.save_session()
	var owner_segment: int = _chamber_segment
	# Guard #1 is keyed per chamber: a chained interlude gets its own key (segment * 100 + its place in the chain), so the
	# first chamber's payout can never be paid twice and a chained one is never swallowed by it.
	var key: int = owner_segment + _chain_n * 100
	if owner_segment < 0 or _rewarded_chambers.has(key):
		return
	_rewarded_chambers[key] = true

	var awarded: int = int(result.get("gold_awarded", 0))
	var forfeited: int = int(result.get("gold_forfeited", 0))
	var burned: int = int(result.get("diamonds_burned", 0))
	_totals["gold_awarded"] = int(_totals["gold_awarded"]) + awarded
	_totals["gold_forfeited"] = int(_totals["gold_forfeited"]) + forfeited
	_totals["diamonds_burned"] = int(_totals["diamonds_burned"]) + burned
	# The narrative price of the gear (ONE Bitcoin, Inferno Bull). A ledger line only: GoldMine is not touched.
	_totals["btc_paid"] = int(_totals.get("btc_paid", 0)) + int(result.get("btc_paid", 0))

	if _commit_to_economy:
		var gm: Node = get_node_or_null("/root/GoldMineSystem")
		if gm:
			if awarded > 0 and gm.has_method("mine_gold"):
				gm.mine_gold(awarded)
			# Deliberately NOT gm.forfeit_to_auction() — that debits the player
			# (tests/ep2_session_root_test.gd test 15). The unvested remainder
			# was never in the balance, so it is a plain pool credit.
			if forfeited > 0:
				gm.auction_gold_pool += forfeited

	chamber_committed.emit(owner_segment, result)
	var next_chamber: String = str(result.get("next_chamber", ""))
	if bool(result.get("respawn_at_dude", false)):
		_respawn_at_dude(owner_segment)
		return
	if bool(result.get("end_session", false)):
		_chain_id = ""
		_chain_n = 0
		_chamber_segment = -1
		_mode = Mode.IDLE
		_teardown_active()
		_sync_mouse_mode()
		session_complete.emit()
		return
	if next_chamber != "" and CHAMBER_SCENES.has(next_chamber):
		_chain_id = next_chamber
		_chain_n += 1
		_chamber_segment = -1
		_chain_carry.clear()
		for k in CHAIN_CARRY_KEYS:
			if result.has(k): _chain_carry[k] = result[k]
		_enter_chamber_chained(owner_segment)
		return
	_chain_id = ""
	_chain_n = 0
	_chamber_segment = -1
	_advance_segment()

## Logan shot him: back to the start of the ride, at Dude's, in the saddle. The trail he rode is usually parked and comes back as it was; if this run was
## loaded at the lake, one is built. Either way the trail's own restart puts him at its first metre with the horse patched up.
## G7/G6 (FIX THE SHIT 2, founder 2026-12-09: "when he mounts the horse changes to a brown horse"): the story keys a room's RESULT hands
## to the next room in the chain. The hand-over gave the next room only the gaze (get_handoff), so the town's "horse_coat", "horse_index" and
## "mount_at" never reached the prebuilt trail: it rode the default coat from the default rail spot, and the horse he mounted stayed in
## the yard. Only these keys are carried (a whitelist: every other room's hand-off is unchanged).
const CHAIN_CARRY_KEYS := ["horse_coat", "horse_index", "mount_at"]
var _chain_carry: Dictionary = {}


func _respawn_at_dude(owner_segment: int) -> void:
	var was_parked: bool = world_routes.rooms.has("lake_trail")
	if was_parked:
		world_routes.travel(self, "lake_trail", Vector3.ZERO)
	else:
		_chain_id = "lake_trail"
		_chamber_segment = -1
		_enter_chamber_chained(owner_segment)
	(_active as LakeTrailChamber).respawn_at_dude()
	_chain_n += 1                                      # the ride's rooms clear again on a new key: nothing is paid twice, nothing is swallowed
	_chamber_segment = owner_segment
	capture_section_checkpoint()


func _on_chamber_failed() -> void:
	var retry_section: bool = is_instance_valid(_active) and bool(_active.get_meta("protected_npc_defeat", false))
	if retry_section and _active.has_method("retry_protected_npc"):
		# The existing failure signal owns the restart. Keep this story instance,
		# purchases and ordinary NPC state; only rewind the defeated player's entry.
		call_deferred("_retry_protected_section", _active)
		return
	_chamber_segment = -1
	_mode = Mode.IDLE
	_teardown_active()
	_sync_mouse_mode()
	session_failed.emit()


func _retry_protected_section(chamber: Node) -> void:
	if not is_instance_valid(chamber) or _active != chamber: return
	if not chamber.chamber_failed.is_connected(_on_chamber_failed):
		chamber.chamber_failed.connect(_on_chamber_failed, CONNECT_ONE_SHOT)
	chamber.retry_protected_npc()
	_sync_mouse_mode()

func _on_run_failed() -> void:
	if _mode != Mode.RUNNER:
		return
	if not _runner_armory_checkpoint.is_empty():
		armory.restore(_runner_armory_checkpoint)
	_mode = Mode.IDLE
	_teardown_active()
	_sync_mouse_mode()
	session_failed.emit()

func _advance_segment() -> void:
	_segment += 1
	if _segment >= _plan.size():
		_mode = Mode.IDLE
		_teardown_active()
		_sync_mouse_mode()
		session_complete.emit()
		return
	_enter_runner()

# --- Input routing (guard #2) -------------------------------------------------

func runner_switch_lane_left() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.switch_lane_left()

func runner_switch_lane_right() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.switch_lane_right()

func runner_jump() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.jump()

func runner_duck_start() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.duck_start()

func runner_duck_end() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.duck_end()

## Keyboard auto-aim shot at the nearest archer ahead (no-op on unarmed legs).
func runner_shoot() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.shoot()

## Mouse-aimed revolver shot through the given screen position.
func runner_fire_at_screen(pos: Vector2) -> void:
	if _mode != Mode.RUNNER or _active == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		_active.fire_ray(cam.project_ray_origin(pos), cam.project_ray_normal(pos))

func runner_reload() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.reload()

## Pickaxe swipe — knocks a boarding bear off the cart.
func runner_swipe() -> void:
	if _mode == Mode.RUNNER and _active:
		_active.swipe()

func chamber_start_rig(payment: String = "eth") -> bool:
	if _mode == Mode.CHAMBER and _active:
		return _active.start_rig(payment)
	return false

func chamber_shoot() -> bool:
	if _mode == Mode.CHAMBER and _active:
		if _free_roam() and _active.wants_mouse_capture() and not TouchUi.is_touch():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return _active.shoot()
	return false

func chamber_early_claim() -> bool:
	if _mode == Mode.CHAMBER and _active:
		return _active.early_claim()
	return false

func chamber_walk(direction: float) -> void:
	if _mode == Mode.CHAMBER and _active and _active.has_method("walk"):
		_active.walk(direction)


func chamber_walk_stop() -> void:
	if _mode == Mode.CHAMBER and _active and _active.has_method("walk_stop"):
		_active.walk_stop()


func chamber_take_cover() -> void:
	if _mode == Mode.CHAMBER and _active:
		_active.take_cover()

func chamber_leave_cover() -> void:
	if _mode == Mode.CHAMBER and _active:
		_active.leave_cover()

func step(delta: float) -> void:
	_drive_prebuild(1.0e9)      # deterministic callers have no frame clock: the background build simply completes
	_drive_world_woods(1.0e9)   # H2
	if _active and (_mode == Mode.RUNNER or _mode == Mode.CHAMBER):
		_active.step(delta)

# --- Getters ------------------------------------------------------------------
func get_mode() -> int: return _mode
func get_segment() -> int: return _segment
func get_active() -> Node: return _active
func get_totals() -> Dictionary: return _totals.duplicate()

## Which Episode 2 mode we are in (skill ep2-fps-exit): the cart RUNNER, the story HIDEOUT, or first-person FPS.
## Damage, input hints and the camera read this, so there is exactly one place that knows.
func get_episode_mode() -> int:
	if _mode == Mode.CHAMBER and _active != null and is_instance_valid(_active) and _active.has_method("get_episode_mode"):
		return int(_active.get_episode_mode())
	if _mode == Mode.CHAMBER:
		return Episode2Mode.Mode.HIDEOUT
	return Episode2Mode.Mode.RUNNER
func get_total_distance() -> float:
	var live: float = 0.0
	if _mode == Mode.RUNNER and _active and _active.has_method("get_distance"):
		live = float(_active.get_distance())
	return _completed_distance + live

# --- Touch profile (the controls the phone shows right now) -------------------------------------------------------------
#
#   RUNNER, running                          -> ep2_runner   (swipe pad + attack + pickaxe + pause)
#   CHAMBER, free roam, player in control    -> ep2_foot     (stick + look pad + fire/jump/aim/reload/interact/run + pause)
#   CHAMBER, armory open                     -> ep2_foot, SUSPENDED (the walking thumb is not orphaned)
#   CHAMBER, a skippable film is up          -> ep2_film     (one SKIP button; the film's own hold timer decides)
#   TRANSITION, IDLE, a scripted beat, anything else -> none (the manager hides the controls and releases everything)
#
# The run-over screen (retry + home) is Ep2Entry's profile (`ep2_end`): this node is IDLE then.

## Which touch profile the scene asks for. Duck-typed: MobileLayoutManager reads it from the first group node that has it.
func touch_profile() -> StringName:
	if _active == null or not is_instance_valid(_active):
		return PROFILE_NONE
	match _mode:
		Mode.RUNNER:
			if _runner_live():
				return PROFILE_RUNNER
		Mode.CHAMBER:
			if _active.has_method("is_film_skippable") and bool(_active.call("is_film_skippable")):
				return PROFILE_FILM
			if _foot_ok():
				return PROFILE_FOOT
	return PROFILE_NONE

## Keep the controls up but inert: the armory is open (the weapon selector reads raw fingers and the holster hold must not
## fight a live stick). The walking thumb keeps its finger; nothing is injected until the armory closes.
func touch_suspended() -> bool:
	return _mode == Mode.CHAMBER and _armory_is_open()

func _runner_live() -> bool:
	return _active.has_method("is_running") and bool(_active.call("is_running"))

func _armory_is_open() -> bool:
	return _active != null and is_instance_valid(_active) and _active.has_method("armory_open") and bool(_active.call("armory_open"))

## On foot AND the player is the one driving (or the armory is open on top of a driven room).
func _foot_ok() -> bool:
	if not _free_roam():
		return false
	return (_active.has_method("has_player_control") and bool(_active.call("has_player_control"))) or _armory_is_open()

## A chamber is playing a scripted beat: it has not handed the player control, no skippable film
## owns the screen, the armory is closed, and the sim is playing. The touch layer is hidden then,
## so Ep2Entry keeps one wordless mini PAUSE pad (`touch_profile() != none` for control/film).
func is_scripted_beat() -> bool:
	if _mode != Mode.CHAMBER or _active == null or not is_instance_valid(_active):
		return false
	if not StateMachine.is_playing() or _armory_is_open():
		return false
	if _active.has_method("is_film_skippable") and bool(_active.call("is_film_skippable")):
		return false
	return _active.has_method("has_player_control") and not bool(_active.call("has_player_control"))

## Ends a duck / an ADS whose release event was dropped while the tree was paused (the polled input is the truth).
func _resync_held_verbs() -> void:
	if _duck_by_event and not Input.is_action_pressed(&"move_down"):
		_duck_by_event = false
		runner_duck_end()
	if _aim_by_touch and not Input.is_action_pressed(TOUCH_AIM):
		_aim_by_touch = false
		if _mode == Mode.CHAMBER and _active != null and is_instance_valid(_active) and _active.has_method("set_aim"):
			_active.set_aim(false)

## Announce a changed profile / suspended flag (the manager then refreshes at once instead of at its next 5 Hz poll).
func _touch_changed() -> void:
	var profile: StringName = touch_profile()
	var suspended: bool = touch_suspended()
	if profile == _touch_last_profile and suspended == _touch_last_suspended:
		return
	_touch_last_profile = profile
	_touch_last_suspended = suspended
	touch_profile_changed.emit()

func _on_mode_changed_touch(_mode_now: int) -> void:
	_touch_changed()

# --- Mouse cursor ---------------------------------------------------------------
# The runner view draws its own reticle, so the OS cursor is hidden in RUNNER
# mode and visible everywhere else (chambers, menus, after the session ends).

func _process(_delta: float) -> void:
	world_routes.tick(self,_delta)
	if _mode==Mode.CHAMBER:farmer_trip.tick(self,_delta)
	_town_save_due -= _delta
	if _town_save_due <= 0.0 and _town_save_ok():
		# Twenty seconds of town state (every body's pose and errand, the cart) plus a JSON write is ~1.5 ms measured, but it used to
		# land on whatever frame it fell due on - mid-duel, mid-cutscene, mid-ride. It now waits for a frame where the player actually
		# has control, and the next window is jittered so it cannot lock onto a beat boundary.
		_town_save_due = 20.0 + randf() * 4.0
		_persist_town()
	if _armory_save_due >= 0.0:
		_armory_save_due -= _delta
		if _armory_save_due <= 0.0:
			_armory_save_due = -1.0
			var manager: Node = get_node_or_null("/root/GameManager")
			if manager != null:
				manager.personal_armory = armory.snapshot()
				manager.save_session()
	_sync_mouse_mode()
	_poll_free_roam()
	_resync_held_verbs()
	_touch_changed()
	_update_foot_framing()
	var waiting: bool = _active != null and _active.has_method("is_waiting_for_handoff") and bool(_active.call("is_waiting_for_handoff"))
	if _pb_settle > 0.0 and not waiting:
		_pb_settle -= _delta
	elif prebuild_held_for_speech(waiting):
		pass
	else:
		_drive_prebuild(PREBUILD_MS_WAITING if waiting else PREBUILD_MS)
	# H2: the wood the world is missing, a few ms a frame - only while the story's own build is not using the frame
	var town_scene: bool = _active is GoldTownChamber and _active.armory_approach_in_progress()
	if not town_scene and (_pb_node == null or not is_instance_valid(_pb_node) or not _pb_node.has_method("is_prebuilding") or not bool(_pb_node.call("is_prebuilding"))):
		_drive_world_woods(WORLD_WOODS_MS)
	_drive_portal()
	_hold_trigger()
	drive_previews()
	_drive_ridge_warm()


## K8 (FIX THE SHIT 5): the ridge's models and textures are read on the ride down the lake trail, once the lake itself is built, a
## resource a frame - so building the ridge behind the lake later costs construction only, never a cold read (Ep2RidgeWarm).
const RIDGE_WARM_MS := 2.0
var _ridge_warm: Ep2RidgeWarm
func _drive_ridge_warm() -> void:
	if _active is LakeTrailChamber and _pb_id == "logans_lake" and is_prebuilt("logans_lake"):
		if _ridge_warm == null:
			_ridge_warm = Ep2RidgeWarm.new()
		if not _ridge_warm.done():
			_ridge_warm.step(RIDGE_WARM_MS)
	elif _ridge_warm != null and _ridge_warm.done() and ridge_behind_lake() != null:
		_ridge_warm.release()                             # built from them: the ridge holds what it uses now
		_ridge_warm = null


## The next room's real scenery shown in the current one, a root per frame, once it is built (tests that clock the session call this too).
func drive_previews() -> void:
	if _active is LakeTrailChamber and _pb_id=="logans_lake" and is_prebuilt("logans_lake"):
		_active.preview_lake(_pb_node)
	elif _active is LakeTrailChamber and _pb_id=="auction_road" and is_prebuilt("auction_road"):
		_active.preview_road(_pb_node)                    # the road ahead from the fork (C7), before he turns onto it
	elif _active is GoldTownChamber and _pb_id=="lake_trail" and is_prebuilt("lake_trail"):
		_active.preview_trail_rocks(_pb_node)            # K3: the trail's rocks stand in the desert before he mounts, not after
	elif _active is LogansLakeChamber:
		var ridge: Node = ridge_behind_lake()
		if ridge != null:
			_active.preview_ridge(ridge)                  # the ridge's real scenery up the shore path, long before the swap (2026-12-10)


## The ridge room standing behind the lake: built in the background, or parked after a visit (null when there is none yet).
func ridge_behind_lake() -> Node:
	if _pb_id == "river_cover" and is_prebuilt("river_cover") and is_instance_valid(_pb_node):
		return _pb_node
	var parked: Node = world_routes.rooms.get("river_cover", {}).get("node", null) if world_routes != null else null
	return parked if is_instance_valid(parked) and parked is RiverCoverChamber else null

## Keep the first-person horizontal view usable upright. Leave scripted cameras and
## landscape projection to the room, including any FOV it chooses for aiming.
func _update_foot_framing() -> void:
	var camera: Camera3D
	if TouchUi.is_touch() and TouchUi.is_portrait() and _mode == Mode.CHAMBER and _foot_ok():
		camera = get_viewport().get_camera_3d()
	if camera == _portrait_foot_camera:
		return
	_restore_foot_framing()
	if camera != null:
		_portrait_foot_camera = camera
		_foot_camera_aspect = camera.keep_aspect
		camera.keep_aspect = Camera3D.KEEP_WIDTH

func _restore_foot_framing() -> void:
	if is_instance_valid(_portrait_foot_camera):
		_portrait_foot_camera.keep_aspect = _foot_camera_aspect
	_portrait_foot_camera = null

## FULL AUTO (the Bergmann MP18 and the golden Thompson, founder 2026-11-01): while the trigger is HELD - the left mouse button with
## the pointer captured, or the touch FIRE button (`attack`) - the room is asked for a shot every frame and the gun's own cycle time
## decides the cadence. Lever, hammer and break-action guns still fire once per press.
func _hold_trigger() -> void:
	if _mode != Mode.CHAMBER or not input_enabled or not _free_roam() or not _active.has_method("get_viewmodel"):
		return
	var vm: Variant = _active.get_viewmodel()
	if vm == null or vm.gun == null or not bool(vm.gun.automatic):
		return
	var held: bool = (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) \
		or (InputMap.has_action("attack") and Input.is_action_pressed("attack"))
	if held and not vm.gun.is_cycling():
		_active.shoot()


func _restore_town(chamber: Node) -> void:
	if not chamber is GoldTownChamber: return
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null and chamber.get_people() != null:
		chamber.get_people().restore(manager.town_people_state)
		var saved: Variant=manager.town_people_state.get("farmer_trip",{})
		farmer_trip.enter_town(chamber,world_routes.rooms.get("woods_quad",{}).get("node",null),saved if saved is Dictionary else {})
	_town_save_due = 20.0

## Quiet frames only: never inside a transition, a film, a cutscene or a scripted show.
func _town_save_ok() -> bool:
	if _mode != Mode.CHAMBER:
		return false
	if _active is GoldTownChamber and _active.armory_approach_in_progress():
		return false
	if is_instance_valid(_active) and _active.has_method("has_player_control"):
		return _active.has_player_control()
	return true


func _persist_town() -> void:
	var town: GoldTownChamber=farmer_trip.town
	if is_instance_valid(_active) and _active is GoldTownChamber:town=_active as GoldTownChamber
	if not is_instance_valid(town): return
	var manager: Node = get_node_or_null("/root/GameManager")
	var crowd: Ep2TownPeople = town.get_people()
	if manager != null and crowd != null:
		manager.town_people_state = crowd.snapshot()
		if is_instance_valid(farmer_trip.cart):manager.town_people_state["farmer_trip"]=farmer_trip.snapshot()
		manager.save_session()

func _sync_mouse_mode() -> void:
	if _mode == Mode.CHAMBER and _free_roam() and _active.wants_mouse_capture():
		return      # the player captured it for mouse look (click); leave it, ESC/the browser releases it
	var want: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if _mode == Mode.RUNNER else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want

# --- Free roam (the Smelting Facility hideout) -------------------------------------------------------------
# Founder 2026-10-01: Up / W = forward, Down / S = back, Left / A = left, Right / D = right, Space = jump,
# mouse = look. Movement is polled (held keys), forwarded only when it changes so a test driving walk()
# directly is never overwritten by an idle keyboard.
var _last_move: Vector2 = Vector2.ZERO
var _last_run: bool = false

func _free_roam() -> bool:
	return _active != null and is_instance_valid(_active) and _active.has_method("set_move_input")

func _poll_free_roam() -> void:
	# The touch look pad banks a drag delta every event; the room drains it ONCE a frame, into the very verb the mouse
	# uses (so LOOK_SENSITIVITY and the ADS scale apply identically). Always drained so a stale drag never waits.
	var look_delta: Vector2 = TouchActions.take_look()
	if not input_enabled or _mode != Mode.CHAMBER or not _free_roam():
		_last_move = Vector2.ZERO
		_last_run = false
		return
	var v := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up"))
	var run: bool = InputMap.has_action("sprint") and Input.is_action_pressed("sprint")
	if _active.has_method("armory_open") and _active.armory_open():
		v = Vector2.ZERO
		run = false
		look_delta = Vector2.ZERO
	if v != _last_move or run != _last_run:
		_last_move = v
		_last_run = run
		_active.set_move_input(v, run)
	if look_delta != Vector2.ZERO and _active.has_method("look"):
		_active.look(look_delta)

## Mouse + Space + E/LMB for the hideout. Returns true when the event was used.
func _route_free_roam(event: InputEvent) -> bool:
	if _active.has_method("select_weapon"):
		if event.is_action_pressed("ep2_weapon_1"):
			_active.select_weapon(Ep2ArmoryState.WIN)
			return true
		if event.is_action_pressed("ep2_weapon_2"):
			_active.select_weapon(Ep2ArmoryState.REM)
			return true
		if event.is_action_pressed("ep2_weapon_3"):
			_active.select_weapon(Ep2ArmoryState.BOW)
			return true
		for slot in range(3, Ep2ArmoryState.SLOT_ACTIONS.size()):       # 4 / 5 / 6: the coach gun, the MP18, the Thompson
			if InputMap.has_action(Ep2ArmoryState.SLOT_ACTIONS[slot]) and event.is_action_pressed(Ep2ArmoryState.SLOT_ACTIONS[slot]):
				_active.select_weapon(Ep2ArmoryState.IDS[slot])
				return true
		if InputMap.has_action(Ep2ArmoryState.PICK_ACTION) and event.is_action_pressed(Ep2ArmoryState.PICK_ACTION):
			_active.select_weapon(Ep2ArmoryState.PICK)       # his own pick, any time (founder 2026-11-14)
			return true
		if event.is_action_pressed("ep2_weapon_previous"):
			_active.select_previous_weapon()
			return true
		if event.is_action_pressed("ep2_armory"):
			_active.toggle_armory()
			return true
		if _active.armory_open():
			return true
	# TOUCH (audit F8). A finger makes an emulated mouse event (device == DEVICE_ID_EMULATION) wherever no control covers it;
	# on foot that must never look, fire or capture the pointer: look comes from the look pad (TouchActions.take_look) and fire
	# from the FIRE button (the `attack` action). A real mouse (device 0) is untouched.
	if event is InputEventMouse and (event as InputEventMouse).device == InputEvent.DEVICE_ID_EMULATION:
		return false
	# Touch-only verbs (audit F6 / F7): jump, hold-to-aim, reload. W stays move_up, never jump.
	if event.is_action(TOUCH_AIM) and _active.has_method("set_aim"):
		_aim_by_touch = event.is_pressed()
		_active.set_aim(event.is_pressed())
		return true
	if event.is_action_pressed(TOUCH_JUMP):
		_active.jump()
		return true
	if event.is_action_pressed(TOUCH_RELOAD) and _active.has_method("reload"):
		_active.reload()
		return true
	if event is InputEventMouseMotion:
		_active.look((event as InputEventMouseMotion).relative)
		return true
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# First click locks the pointer for mouse look (browsers need a click for that), and still fires.
			if _active.wants_mouse_capture() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			chamber_shoot()
			return true
		# RMB held = aim down the sights (Modern Warfare style); released = back to the hip.
		if mb.button_index == MOUSE_BUTTON_RIGHT and _active.has_method("set_aim"):
			if mb.pressed and _active.wants_mouse_capture(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_active.set_aim(mb.pressed)
			return true
		return false
	if event is InputEventKey:
		var k: InputEventKey = event
		# Keyboard movement/drawing is a real browser gesture too. Reacquire relative
		# mouse look after focus loss so the screen edge cannot fence in aiming.
		if k.pressed and not k.echo and not TouchUi.is_touch() and _active.wants_mouse_capture() and _active.has_player_control() 				and k.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER]:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if k.pressed and k.physical_keycode == KEY_SPACE:
			_active.jump()
			return true
		if k.pressed and not k.echo and k.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and _active.has_method("draw_weapon"):
			if _active.draw_weapon():
				return true
		# C / Ctrl = duck behind the day-88 ridge barrack (founder 2026-11-08); only rooms with a barrack answer it.
		if k.pressed and not k.echo and k.physical_keycode in [KEY_C, KEY_CTRL] and _active.has_method("toggle_cover"):
			_active.toggle_cover()
			return true
		# R = load shells, one at a time (the Winchester's tube magazine).
		if k.pressed and k.physical_keycode == KEY_R and _active.has_method("reload"):
			_active.reload()
			return true
	# W / S / arrows are movement here, never "jump" or "take cover": swallow them so the shaft bindings
	# (move_down = cover, move_left/right = walk) cannot fire on top of free roam. Hoisted out of the key branch (audit F5):
	# the touch stick (and a gamepad D-pad) presses these as InputEventAction / joypad events, which are not keys, and used
	# to fall through to chamber_walk / take_cover (a horizontal push walked FORWARD). _poll_free_roam reads the same axes.
	if event.is_action("move_up") or event.is_action("move_down") or event.is_action("move_left") \
			or event.is_action("move_right"):
		return true
	return false

func _exit_tree() -> void:
	_restore_foot_framing()
	Ep2DrawMusic.finish_lake(self)
	Ep2DrawMusic.finish(self)
	_persist_town()
	farmer_trip.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# --- Live player input (guard #2 still applies) --------------------------------
#
#   Runner   move_left/move_right = switch rail · jump = jump · move_down = duck (hold)
#            LMB = fire revolver at the reticle · RMB / X = pickaxe swipe (F toggled the browser's fullscreen/resized the screen)
#            R = reload · attack (J/Enter) = auto-aim shot
#   Hideout  Up/W forward · Down/S back · Left/A + Right/D strafe · Space jump (double) · Shift run
#            mouse = look (click locks the pointer) · E talk / take · LMB fire
#   Chamber  attack = shoot · interact = start the Miner Rig
#            move_down = take cover (hold) · dash = pull the Early Claim lever
#
# The revolver/pickaxe/reload bindings read raw mouse buttons and physical keys
# so no project.godot input-map edits are needed.

@export var input_enabled: bool = true

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or event.is_echo():
		return
	match _mode:
		Mode.RUNNER:
			if event is InputEventMouseButton:
				var mb: InputEventMouseButton = event
				if mb.pressed:
					if mb.button_index == MOUSE_BUTTON_LEFT:
						runner_fire_at_screen(mb.position)
					elif mb.button_index == MOUSE_BUTTON_RIGHT:
						runner_swipe()
				# Mouse buttons never fall through to actions (an "attack" mapped
				# to LMB would otherwise fire twice).
				return
			if event is InputEventKey:
				var k: InputEventKey = event
				if k.pressed:
					if k.physical_keycode == KEY_R:
						runner_reload()
						return
					if k.physical_keycode == KEY_X:
						runner_swipe()
						return
					if k.physical_keycode == KEY_UP:
						# Founder 2026-10-03: Up arrow jumps in the cart, same as Space (lanes stay on A/D / Left/Right).
						runner_jump()
						return
			if event.is_action_pressed("move_left"):
				runner_switch_lane_left()
			elif event.is_action_pressed("move_right"):
				runner_switch_lane_right()
			elif event.is_action_pressed("jump"):
				runner_jump()
			elif event.is_action_pressed("move_down"):
				_duck_by_event = true
				runner_duck_start()
			elif event.is_action_released("move_down"):
				_duck_by_event = false
				runner_duck_end()
			elif event.is_action_pressed("attack"):
				runner_shoot()
			# touch-only verbs (the pickaxe button; the runner has no reload button - it reloads itself - but the verb exists)
			elif event.is_action_pressed(TOUCH_SWIPE):
				runner_swipe()
			elif event.is_action_pressed(TOUCH_RELOAD):
				runner_reload()
		Mode.CHAMBER:
			if _free_roam() and _route_free_roam(event):
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("attack"):
				chamber_shoot()
			elif event.is_action_pressed("interact"):
				# (the touch RUN button is a persistent toggle: on a phone it must never pick the Diamond-burn payment - audit F13)
				chamber_start_rig("eth_diamonds" if Input.is_action_pressed("sprint") and TouchUi.keys_shown() else "eth")
			elif event.is_action_pressed("dash"):
				chamber_early_claim()
			elif event.is_action_pressed("move_down"):
				chamber_take_cover()
			elif event.is_action_released("move_down"):
				chamber_leave_cover()
			elif event.is_action_pressed("move_right"):
				chamber_walk(1.0)
			elif event.is_action_pressed("move_left"):
				chamber_walk(-1.0)
			elif event.is_action_released("move_right") or event.is_action_released("move_left"):
				chamber_walk_stop()


func _persist_armory() -> void:
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		manager.personal_armory = armory.snapshot()
		_armory_save_due = 0.75


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_persist_armory()
		var manager: Node = get_node_or_null("/root/GameManager")
		if manager != null:
			manager.save_session()
