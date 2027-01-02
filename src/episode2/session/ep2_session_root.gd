class_name Ep2SessionRoot
extends Node

signal mode_changed(mode: int)
signal chamber_committed(index: int, result: Dictionary)
signal session_complete
signal session_failed
## The touch profile or the suspended flag may have changed. MobileLayoutManager connects to it the first time it reads
## this node and refreshes at once (it also polls 5x a second, which is all a PAUSED tree can rely on).
signal touch_profile_changed

enum Mode { IDLE, RUNNER, CHAMBER, TRANSITION }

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
const RETIRE_MS := 1.5          # of a frame goes to freeing a ride that is over
var _retired: Array = []        # the pieces of a ride that is over, still to be freed
const CHAMBER_SCENES := {
	"smelting_facility": preload("res://src/episode2/chamber/smelting_facility.tscn"),
	"miner_shaft": preload("res://src/episode2/chamber/miner_shaft.tscn"),
	"mine_lift": preload("res://src/episode2/chamber/mine_lift.tscn"),
	"woods_quad": preload("res://src/episode2/chamber/woods_quad.tscn"),
	"gold_town": preload("res://src/episode2/chamber/gold_town.tscn"),
	"lake_trail": preload("res://src/episode2/chamber/lake_trail.tscn"),
	"logans_lake": preload("res://src/episode2/chamber/logans_lake.tscn"),
	"river_cover": preload("res://src/episode2/chamber/river_cover.tscn"),
	"auction_road": preload("res://src/episode2/chamber/auction_road.tscn"),
}
## The auction hall's big scripts, compiled when Episode 2 loads: read on the ride, each is one long frame.
const HALL_SCRIPTS := [preload("res://src/episode2/chamber/auction_hall/heist.gd"), preload("res://src/episode2/chamber/auction_hall/seated.gd"),
	preload("res://src/episode2/chamber/auction_hall/band_play.gd")]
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
	Ep2HoofFalls.watch(self)

func configure(plan: Array, commit_to_economy: bool = true) -> void:
	_persist_town()
	farmer_trip.clear()
	burials.clear()
	Ep2DrawMusic.finish_lake(self)
	Ep2DrawMusic.finish(self)
	world_routes.clear()
	Ep2ArmoryState.install_actions()
	var manager: Node = get_node_or_null("/root/GameManager")
	armory = Ep2ArmoryState.new()
	if manager != null:
		armory.restore(manager.personal_armory, manager.highest_unlocked_level >= 3 or manager.current_level >= 3)
	armory.changed.connect(_persist_armory)
	Ep2GoldCoat.follow(armory)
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
		"after_day88": _river_done()}}
	if is_instance_valid(_active) and _active is GoldTownChamber and _active.handoff.has("playtest"):
		section_checkpoint.section["playtest"] = Ep2Playtest.PRESET     # a save in the warped town resumes at Dude's (Ep2Playtest)

## The river battle is behind him.
func _river_done() -> bool:
	if armory.river_won:
		return true
	if not is_instance_valid(_active):
		return false
	return (_active is LogansLakeChamber and _active.after_day88) or (_active is LakeTrailChamber and _active.river_done)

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
		burials.restore(SaveSafe.to_dict(record.state.get("town_people_state", {})).get("burials"))
		_resume_handoff = section_handoff(section)
		# Legacy saves already at the ridge had passed Logan's staging beat.
		if _chain_id == "river_cover" and not SaveSafe.to_dict(record.state.get("personal_armory", {})).has("day88_outflow_started"):
			armory.mark_day88_outflow_started()
		if _chain_id == "auction_road" or bool(section.get("after_day88", false)):
			armory.mark_river_won()                          # a save from before the fact was kept
		_enter_chamber()
		_resume_handoff = {}
	return true

## What a saved section hands to the room it resumes in.
static func section_handoff(section: Dictionary) -> Dictionary:
	if section.get("playtest") == Ep2Playtest.PRESET and str(section.get("room")) == "gold_town":
		return Ep2Playtest.town_handoff()      # a save in the warped town resumes at Dude's
	return {"after_day88": true} if bool(section.get("after_day88", false)) else {}

## Starts building the room a save stands in, so the wait can show progress; `restore_section` then enters the finished room.
## False when the save opens on a cart run or in the hideout, which have no background build.
func begin_section_build(record: Dictionary) -> bool:
	if not GameManager.valid_resume(record) or int(record.episode) != 2: return false
	var section: Dictionary = record.section
	var room: String = str(section.get("room", ""))
	if int(section.get("mode", Mode.IDLE)) == Mode.RUNNER or room == "smelting_facility" or not CHAMBER_SCENES.has(room): return false
	return _begin_entry_build(room, section_handoff(section))

func begin_playtest_build(preset: String) -> bool:
	Ep2Playtest.grant(armory, preset)
	return _begin_entry_build(Ep2Playtest.room(preset), Ep2Playtest.handoff(preset))

func _begin_entry_build(room: String, room_handoff: Dictionary) -> bool:
	_on_prebuild_requested(room)
	if _pb_id != room or not _pb_node is Ep2Interlude: return false
	(_pb_node as Ep2Interlude).handoff = room_handoff.duplicate()
	if _pb_node is GoldTownChamber: (_pb_node as GoldTownChamber).wants_entry_cart = true
	_pb_settle = 0.0
	return true

## Spends `budget_ms` on that build. Returns 0..1, 1 when the room is ready to enter.
func advance_section_build(budget_ms: float) -> float:
	var room := _pb_node as Ep2Interlude
	if room == null or room.is_prebuilt(): return 1.0
	_drive_prebuild(budget_ms)
	return room.build_progress()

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

func advance_opening_lift() -> float:
	if _pb_id != "mine_lift" or not is_instance_valid(_pb_node):
		return 0.0
	_drive_prebuild(PREBUILD_MS_WAITING)
	return _pb_node.build_progress()


func opening_lift_progress() -> float:
	return _pb_node.build_progress() if _pb_id == "mine_lift" and is_instance_valid(_pb_node) else 0.0


func opening_lift_ready() -> bool:
	if _plan.is_empty() or _plan[_segment].get("chamber", "") != "smelting_facility":
		return true
	if _pb_node == null:
		_on_prebuild_requested("mine_lift")
		_pb_settle = 0.0
		_pb_draws = false
		_pb_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_pb_vp.size = Vector2i(80, 45)
	var lift := _pb_node as MineLiftChamber
	if lift != null and lift.is_prebuilding() and not lift.has_build_steps():
		_pb_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return is_prebuilt("mine_lift")


func _enter_runner() -> void:
	_mode = Mode.TRANSITION
	_teardown_active(is_prebuilt("mine_lift"))
	# A fresh leg gets a fresh completion marker. Coins stay in the runner's
	# `_gold` until the leg actually finishes; a retry or a failed leg therefore
	# cannot spend an earlier attempt's tunnel BTC at Rich's.
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		manager.runner_btc_credited = 0
	var seg: Dictionary = _plan[_segment]
	if bool(seg.get("armed", false)):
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
	_teardown_active(is_prebuilt("mine_lift") and _plan[_segment].get("chamber", "") == "smelting_facility")
	var seg: Dictionary = _plan[_segment]
	var chamber_id: String = _chain_id if _chain_id != "" else str(seg.get("chamber", DEFAULT_CHAMBER))
	if not CHAMBER_SCENES.has(chamber_id):
		push_error("Ep2SessionRoot: unknown chamber id \"%s\"; falling back to %s" % [chamber_id, DEFAULT_CHAMBER])
		chamber_id = DEFAULT_CHAMBER
	var c: Node = _take_built_room(chamber_id)
	if c == null:
		c = CHAMBER_SCENES[chamber_id].instantiate()
	if not _resume_handoff.is_empty() and "handoff" in c:
		c.handoff = _resume_handoff.duplicate()
	add_child(c)
	if c is Ep2Interlude and c._camera != null:
		c._camera.current = true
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

## The background-built room for `id`, finished and out of its build viewport; null when there is none.
func _take_built_room(id: String) -> Node:
	if _pb_id != id or not _pb_node is Ep2Interlude or not is_instance_valid(_pb_node):
		return null
	var room: Ep2Interlude = _pb_node
	room.prebuild_finish()
	room.get_parent().remove_child(room)
	if is_instance_valid(_pb_vp): _pb_vp.queue_free()
	_pb_vp = null
	_pb_node = null
	_pb_id = ""
	return room

func _enter_chamber_chained(segment: int) -> void:
	_mode = Mode.TRANSITION
	var gaze: Dictionary = {}
	if _active != null and _active.has_method("get_handoff"):
		gaze = _active.get_handoff()
	gaze.merge(_chain_carry, true)                       # G7/G6: the horse he mounted and where, from the room's result
	_chain_carry = {}
	var c: Node = null
	var seamless: bool = false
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
		if c is AuctionRoadChamber:
			c.receive_farmer(_farmer_sets_out())
	_pb_node = null
	_pb_id = ""
	_portal_on = false
	var old: Node = _active
	var adopt_town: bool = c is LakeTrailChamber and old is GoldTownChamber
	if old != null:
		if old.has_method("portal_detach"):old.portal_detach()
		if old is LogansLakeChamber: old.return_trail()   # K8: the lent trail goes home before the lake goes anywhere
		_persist_town()
		if old.get_parent() == self and not adopt_town:
			if seamless and old is LakeTrailChamber and (c is LogansLakeChamber or c is AuctionRoadChamber):
				if c is AuctionRoadChamber: world_routes.hush(old)       # its ground is lent to the road below: seen there, not heard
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
	Ep2Mouth.pass_on(old, c)                               # a line still being said goes on in the mouth of the same man in the new room
	if c is RiverCoverChamber and old is LogansLakeChamber:
		c.adopt_lake(old)                                  # the lake he just walked out of stays behind him
	if c is AuctionRoadChamber and old is LogansLakeChamber:
		c.adopt_lake(old)
	if c is LakeTrailChamber and old is LogansLakeChamber:
		c.hold_music()
		Ep2DrawMusic.leave_lake(c)
		c.adopt_lake(old)                                  # J13: ...and at the trail's lake end when the trail is built fresh from the shore
	if c is AuctionRoadChamber and old is LakeTrailChamber:
		c.adopt_trail(old)                                 # off the lake trail at the fork (C7): the trail stays behind him, where it is
	if c is LogansLakeChamber and old is LakeTrailChamber:
		c.adopt_trail(old)                                 # K8: ...and behind him at the shore - the road he rode in on never changes
	_stand_trail_behind_lake()
	if c is AuctionRoadChamber:
		(c as AuctionRoadChamber).fill_world()             # entered with no trail behind him (Continue, the lake): the town still stands
		if world_routes.rooms.has("woods_quad"):
			(c as AuctionRoadChamber).show_woods(world_routes.rooms.woods_quad.node)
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
const PREBUILD_MS_TOWN := 2.5              # in town the trail builds in thin slices, from the walk back to Mike Dean on
const PREBUILD_SETTLE := 1.0
var _pb_settle: float = 0.0
var world_routes := Ep2WorldRoutes.new()
var farmer_trip := Ep2FarmerTrip.new()
var burials := Ep2BurialDetail.new()
var _pb_node: Node = null
var _pb_id: String = ""
var _pb_vp: SubViewport = null


## A chamber asked for the next one to be built behind it: instantiate it hidden and let `_process` build it a few ms per frame.
# The woods include the entire approach to town. Start while the player trains,
# once the lift owns a complete portal. Keep its viewport separate until boarding.
var _surface: WoodsQuadChamber
var _surface_view: SubViewport

func _prepare_surface(budget_ms: float = 1.0) -> void:
	if not is_instance_valid(_surface):
		_surface_view = SubViewport.new()
		_surface_view.own_world_3d = true
		_surface_view.size = Vector2i(80, 45)
		_surface_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_surface_view)
		_surface = CHAMBER_SCENES["woods_quad"].instantiate()
		_surface.bind_armory(armory.detached_copy())
		_surface_view.add_child(_surface)
		_surface.prebuild_begin()
	elif _surface.is_prebuilding():
		_surface.prebuild_step(budget_ms)
		if not _surface.has_build_steps():
			_draw_hidden_room(_surface_view, _surface, false)


## The longest the loading picture is held for the rooms ahead, and the longest of that spent waiting for the streamed pack.
const AHEAD_LIMIT_MS := 240000
const AHEAD_PACK_MS := 30000
var _ahead_since_ms: int = 0
var _ahead_lift_draws: int = 0

## Builds the lift, then the woods and town, while a still picture covers the screen, so neither is built while he walks or rides.
## Call once a frame until it returns 1.0.
func build_ahead() -> float:
	var now: int = Time.get_ticks_msec()
	if _ahead_since_ms == 0:
		_ahead_since_ms = now
	if now - _ahead_since_ms >= AHEAD_LIMIT_MS:
		return 1.0
	if not is_prebuilt("mine_lift"):
		if _pb_id != "mine_lift":
			_on_prebuild_requested("mine_lift")
		if _pb_id != "mine_lift":
			return 1.0
		(_pb_node as Ep2Interlude).covered = true
		_pb_settle = 0.0
		_drive_prebuild(PREBUILD_MS_WAITING)
		return 0.2 * float(_pb_node.call("build_progress"))
	if _draw_lift_ahead():
		return 0.2
	if Ep2Extras.state() == "loading":
		Ep2Extras.mount_now()             # the woods and town draw their people from the pack
		if Ep2Extras.state() == "loading":
			return 0.2 if now - _ahead_since_ms < AHEAD_PACK_MS else 1.0
	_prepare_surface(PREBUILD_MS_WAITING)
	_surface.covered = true
	if _surface.is_prebuilt():
		return 1.0
	return 0.2 + 0.79 * _surface.build_progress()


## One view of the built lift a frame, so its shaders are ready however it was built. True while views remain.
func _draw_lift_ahead() -> bool:
	var lift := _pb_node as MineLiftChamber
	if lift == null or _pb_vp == null or not Ep2LookWarm.wanted():
		return false
	var views: Array = lift._warm_views()
	var states: Array = lift._warm_states()
	if _ahead_lift_draws >= views.size() + states.size():
		return false
	if _ahead_lift_draws < views.size():
		lift._apply_warm_view(views[_ahead_lift_draws])
	else:
		(states[_ahead_lift_draws - views.size()] as Callable).call()
	_ahead_lift_draws += 1
	_pb_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true


func _on_prebuild_requested(chamber_id: String) -> void:
	# The trail asks repeatedly near the fork. A return ride uses the parked
	# road directly, so a second hall would occupy the build slot indefinitely.
	if chamber_id == "auction_road" and world_routes.rooms.has(chamber_id):
		return
	# A run resumed at the lake has no trail in the world: the trail is the room he rides into next, and it asks for the road at the fork.
	if chamber_id == "auction_road" and _active is LogansLakeChamber and not world_routes.rooms.has("lake_trail"):
		chamber_id = "lake_trail"
	if not CHAMBER_SCENES.has(chamber_id):
		return
	if _pb_node != null and is_instance_valid(_pb_node):
		# On a loaded trail the road and the lake are both ahead: the one he is riding toward has the build slot.
		if not (_active is LakeTrailChamber and _active.river_done and _pb_id != chamber_id):
			return
		_pb_node.queue_free()
		if is_instance_valid(_pb_vp): _pb_vp.queue_free()
		_pb_node = null
		_pb_vp = null
	if chamber_id == "woods_quad" and _active is MineLiftChamber and is_instance_valid(_surface):
		_pb_node = _surface
		_pb_vp = _surface_view
		_pb_id = chamber_id
		_pb_settle = 0.0
		_pb_draws = true
		_surface = null
		_surface_view = null
		return
	var n: Node = CHAMBER_SCENES[chamber_id].instantiate()
	if n is AuctionRoadChamber:
		n.receive_farmer(_farmer_sets_out())
	# _enter_chamber_chained moves this exact town into the trail at mount.
	if n is LakeTrailChamber and _active is GoldTownChamber:
		n.reuse_departure_town = true
	if n.has_method("bind_armory"):
		n.bind_armory(armory.detached_copy())
	if n.has_method("prebuild_begin"):
		# An off-screen viewport with its OWN world: the chamber is built, lit and drawn there (so the GPU compiles its shaders and
		# uploads its meshes now, a few ms per frame) without touching the camera / environment of the chamber being played.
		_pb_vp = SubViewport.new()
		_pb_vp.name = "PrebuildViewport"
		var lift_route := chamber_id == "mine_lift" or (_active is MineLiftChamber and chamber_id == "woods_quad")
		_pb_vp.size = Vector2i(80, 45) if lift_route else Vector2i(320, 180)
		_pb_vp.own_world_3d = true
		_pb_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if lift_route else SubViewport.UPDATE_ALWAYS
		add_child(_pb_vp)
		_pb_vp.add_child(n)
		n.call("prebuild_begin")
	else:
		add_child(n)
	_pb_node = n
	_pb_id = chamber_id
	_pb_settle = PREBUILD_SETTLE
	_pb_draws = true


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


var _ww_node: Node = null
var _ww_vp: SubViewport = null
const WORLD_WOODS_MS := 3.0


func _needs_world_woods() -> bool:
	if world_routes.rooms.has("woods_quad") or _active == null or not is_instance_valid(_active):
		return false
	if _active is AuctionRoadChamber:
		return (_active as AuctionRoadChamber).stands_alone()
	return _active is GoldTownChamber or _active is LakeTrailChamber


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
		_draw_hidden_room(_ww_vp, _ww_node, true)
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
	woods.call("release_farmer")                         # he is in town or at the claim office, never also back on this road
	world_routes.park(self, woods)                       # its own retained world, like every room he has left
	vp.queue_free()
	if _active is GoldTownChamber:
		_active.open_woods_return(woods)
	elif _active is LakeTrailChamber:
		Ep2WoodsHorizon.adopt(_active._visuals, woods, -GoldTownChamber.DEPART_HORSE, ["ForestFloor"])   # the same pieces the town draws
	elif _active is AuctionRoadChamber:
		(_active as AuctionRoadChamber).show_woods(woods as Node3D)


## True once the chamber named `chamber_id` is fully built in the background (the active chamber holds its exit until then).
func is_prebuilt(chamber_id: String) -> bool:
	return _pb_node != null and is_instance_valid(_pb_node) and _pb_id == chamber_id and bool(_pb_node.call("is_prebuilt"))


func prebuild_held_for_speech(waiting: bool) -> bool:
	if waiting or _pb_node == null or not is_instance_valid(_pb_node):
		return false
	return _active != null and _active.has_method("prebuild_quiet") and bool(_active.call("prebuild_quiet"))


## After the river battle: what is being built is the auction road, or the trail that leads to it.
func _next_is_the_auction() -> bool:
	return _pb_id in ["auction_road", "lake_trail"] and is_instance_valid(_pb_node) and not is_prebuilt(_pb_id) and _river_done()


## Advance the background build. `step()` (the deterministic tests) finishes it; `_process` spends a few ms per frame.
## Frames between two draws of a room that is still being built off screen. A draw compiles the shaders of the new pieces, but it
## costs a whole second world, so it is not made every frame.
const HIDDEN_DRAW_EVERY := 15
## False while a caller draws the hidden room itself, or needs no draw before the warm-up views.
var _pb_draws: bool = true

func _draw_hidden_room(vp: SubViewport, room: Node, while_building: bool) -> void:
	if vp == null or not is_instance_valid(vp) or not room is Ep2Interlude:
		return
	if (room as Ep2Interlude).has_build_steps():
		# The lift and surface have dedicated warm-up views. Drawing the
		# half-built forest here compiles unrelated shaders during dialogue.
		var due: bool = while_building and not (room is MineLiftChamber or room is WoodsQuadChamber) and Engine.get_process_frames() % HIDDEN_DRAW_EVERY == 0
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE if due else SubViewport.UPDATE_DISABLED
	else:
		# Two callers can come here in one frame (`_process` and the loading bar): a call without a new look must leave the draw the other
		# one asked for, or no shader is prepared. UPDATE_ONCE ends by itself after its draw.
		if (room as Ep2Interlude).take_look_change():
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		elif vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _drive_prebuild(budget_ms: float) -> void:
	if _pb_node == null or not is_instance_valid(_pb_node):
		return
	if budget_ms >= 1.0e8 and _pb_node.has_method("prebuild_finish"):
		_pb_node.call("prebuild_finish")
	elif _pb_node.has_method("prebuild_step"):
		_pb_node.call("prebuild_step", budget_ms)
		if _pb_draws and not is_prebuilt(_pb_id):
			_draw_hidden_room(_pb_vp, _pb_node, _active != null)


func _wire_chamber(c: Node) -> void:
	if c.has_method("bind_armory"):
		c.bind_armory(armory)
	if c.has_signal("weapon_granted"):
		c.weapon_granted.connect(func(id: String) -> void: armory.acquire(id, c.get_gun()))
	if c.has_signal("prebuild_requested") and not c.prebuild_requested.is_connected(_on_prebuild_requested):
		c.prebuild_requested.connect(_on_prebuild_requested)
	if c is LogansLakeChamber and not c.shipment_staged.is_connected(capture_section_checkpoint):
		c.shipment_staged.connect(capture_section_checkpoint)
	if c is WoodsQuadChamber and not c.lift_restart_requested.is_connected(_restart_at_elevator):
		c.lift_restart_requested.connect(_restart_at_elevator, CONNECT_DEFERRED)
	if c is LakeTrailChamber:
		c.road_ready = func() -> bool: return is_prebuilt("auction_road")
	if c is GoldTownChamber or c is AuctionRoadChamber:
		if not c.person_died.is_connected(_on_person_died):
			c.person_died.connect(_on_person_died.bind(c))
	if c is AuctionRoadChamber: burials.enter_road()
	if "rooms_ahead" in c:
		_ahead_since_ms = 0
		_ahead_lift_draws = 0
		c.set("rooms_ahead", build_ahead)
	if "handoff_ready" in c:
		c.set("handoff_ready", func() -> bool: return _pb_node == null or not is_instance_valid(_pb_node) or bool(_pb_node.call("is_prebuilt")))

func _on_person_died(who: String, body: Node3D, laid_out: bool, room: Node) -> void:
	burials.report(who, body, laid_out, room)

## The cliff or the wolves in the bear woods: he starts again at the bottom of the mine elevator, and the wood waits as it was reset.
func _restart_at_elevator() -> void:
	var woods: WoodsQuadChamber = _active as WoodsQuadChamber
	if woods == null:
		return
	if not world_routes.rooms.has("mine_lift"):
		var lift: MineLiftChamber = CHAMBER_SCENES["mine_lift"].instantiate()      # a run resumed in the woods has no elevator yet
		lift.bind_armory(armory)
		add_child(lift)
		lift.setup(0, [], 0)
		if lift._show != null:
			lift._show.running = false
		lift._beat = MineLiftChamber.Beat.DONE
		world_routes.park(self, lift)
	var story: bool = woods.story_open
	if world_routes.travel(self, "mine_lift", MineLiftChamber.START_POS):
		(_active as MineLiftChamber).restart_at_bottom(story)


func _warm_chamber_assets(_level: int = 0) -> void:
	if ResourceLoader.exists(SmeltingFacilityChamber.FILM_VIDEO):
		ResourceLoader.load_threaded_request(SmeltingFacilityChamber.FILM_VIDEO)

const RUNNER_MUSIC_FADE_LEVEL := 2
const RUNNER_MUSIC_FADE_SECONDS := 3.0
var _runner_music_faded: bool = false
func _on_cliff_panic_music(level: int) -> void:
	if level >= RUNNER_MUSIC_FADE_LEVEL and not _runner_music_faded and has_node("/root/AudioManager"):
		_runner_music_faded = true
		get_node("/root/AudioManager").fade_out_music(RUNNER_MUSIC_FADE_SECONDS)

func _teardown_active(keep_prebuild: bool = false) -> void:
	if _active:
		_persist_town()
		if _active is Ep2Interlude:
			_active.queue_free()
		else:
			_retire(_active)
		_active = null
	if not keep_prebuild and is_instance_valid(_surface_view):
		_surface_view.queue_free()
		_surface_view = null
		_surface = null
	if not keep_prebuild and _pb_node != null and is_instance_valid(_pb_node) and _chain_id == "":
		_pb_node.queue_free()
		_pb_node = null
		_pb_id = ""
		if _pb_vp != null:
			_pb_vp.queue_free()
			_pb_vp = null

## The mine ride is thousands of pieces and the next thing on screen may be a film: it stops and leaves the tree at the end of this
## frame, and is freed a few pieces a frame.
func _retire(ride: Node) -> void:
	ride.process_mode = Node.PROCESS_MODE_DISABLED
	(func() -> void:
		if not is_instance_valid(ride):
			return
		if ride.get_parent() != null:
			ride.get_parent().remove_child(ride)
		_retired.append(ride)
		_retired.append_array(ride.find_children("*", "", true, false))).call_deferred()


## Parents come before their children in the list, so it is freed from the back.
func _free_retired(budget_ms: float) -> void:
	var until: int = Time.get_ticks_usec() + int(budget_ms * 1000.0)
	while not _retired.is_empty() and Time.get_ticks_usec() < until:
		var n: Variant = _retired.pop_back()
		if is_instance_valid(n):
			(n as Node).free()


# --- Signal handlers ----------------------------------------------------------

func _on_chamber_reached() -> void:
	if _mode != Mode.RUNNER:
		return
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
	var destination := str(result.get("next_chamber", ""))
	var lift_crossing := (_active is SmeltingFacilityChamber and destination == "mine_lift") or (_active is MineLiftChamber and destination == "woods_quad")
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


func _process(_delta: float) -> void:
	_free_retired(RETIRE_MS)
	world_routes.tick(self,_delta)
	if _mode==Mode.CHAMBER:
		farmer_trip.tick(self,_delta)
		burials.tick(self,_delta)
	_town_save_due -= _delta
	if _town_save_due <= 0.0 and _town_save_ok():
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
	var turned_off: bool = _active is LakeTrailChamber and _active.riding_to_auction()
	var resting: bool = _ride_rest > 0.0 and not waiting and not turned_off
	_ride_rest = maxf(0.0, _ride_rest - minf(_delta, 1.0 / 30.0))     # the heavy frame's own length is not rest
	resting = resting or (_active is GoldTownChamber and _active.in_a_game_of_skill())
	var work_from: int = Time.get_ticks_usec()
	if _pb_settle > 0.0 and not waiting:
		_pb_settle -= _delta
	elif resting:
		pass
	elif _active is SmeltingFacilityChamber and _active.get_beat_name() == "VERB_TEACH" and is_prebuilt("mine_lift") and _active.has_player_control():
		_prepare_surface()
	elif prebuild_held_for_speech(waiting):
		if _next_is_the_auction():
			_drive_prebuild(PREBUILD_MS_TOWN)            # Logan talks for a minute after the river: the road is built in thin slices meanwhile
			_rest_after(work_from, RIDE_REST)
	else:
		# No gameplay competes with shader preparation before the cart starts.
		var opening := _mode == Mode.IDLE and _pb_id == "mine_lift"
		var riding := _active is MineLiftChamber or _active is SmeltingFacilityChamber
		var budget := 3.0 if riding else (PREBUILD_MS_TOWN if _active is GoldTownChamber else PREBUILD_MS)
		_drive_prebuild(PREBUILD_MS_WAITING if waiting or opening else budget)
	# H2: the wood the world is missing, a few ms a frame - only while the story's own build is not using the frame
	var town_scene: bool = _active is GoldTownChamber and (_active.armory_approach_in_progress() or _active.is_mounting_departure())
	if not town_scene and not resting and (_pb_node == null or not is_instance_valid(_pb_node) or not _pb_node.has_method("is_prebuilding") or not bool(_pb_node.call("is_prebuilding"))):
		_drive_world_woods(WORLD_WOODS_MS)
	_drive_portal()
	_hold_trigger()
	if not resting:
		drive_previews()
		if is_prebuilt("logans_lake") and _active is LakeTrailChamber and not (_active as LakeTrailChamber).lake_preview_done():
			pass                                         # the lake on the horizon first, then the ridge's files: never both in one frame
		else:
			_drive_ridge_warm()
	if _active is LakeTrailChamber or (not resting and not waiting and (_active is MineLiftChamber or _active is SmeltingFacilityChamber)):
		_rest_after(work_from, AUCTION_REST if _active is LakeTrailChamber and _next_is_the_auction() else RIDE_REST)
	elif _active is GoldTownChamber and not resting and not waiting and is_instance_valid(_pb_node) and not is_prebuilt(_pb_id):
		_ride_rest += float(Time.get_ticks_usec() - work_from) / 1.0e6 * TOWN_REST


## Work done since `from` (usec) is followed by `times` as long without any; a short piece needs no rest.
func _rest_after(from: int, times: float) -> void:
	_ride_rest += float(Time.get_ticks_usec() - from) / 1.0e6 * times
	if _ride_rest < RIDE_REST_MIN:
		_ride_rest = 0.0


## K8 (FIX THE SHIT 5): the ridge's models and textures are read on the ride down the lake trail, once the lake itself is built, a
## resource a frame - so building the ridge behind the lake later costs construction only, never a cold read (Ep2RidgeWarm).
const RIDGE_WARM_MS := 2.0
## In the saddle on the trail, background work that took a while is followed by this many times as long without any, so the ride
## never gets several heavy frames in a row. A room he is already waiting for is not held back.
const RIDE_REST := 2.0
const RIDE_REST_MIN := 0.016
## ...and this many times as long while it is the auction road he is riding to.
const AUCTION_REST := 1.0
## In town every slice of the next room's build is followed by this many times as long without any: one slice at a time, a moment apart.
const TOWN_REST := 12.0
var _ride_rest: float = 0.0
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


func drive_previews() -> void:
	if _active is LakeTrailChamber and _pb_id=="logans_lake" and is_prebuilt("logans_lake"):
		_active.preview_lake(_pb_node)
	elif _active is LakeTrailChamber and _pb_id=="auction_road" and is_prebuilt("auction_road"):
		_active.preview_road(_pb_node)                    # the road ahead from the fork (C7), before he turns onto it
	elif _active is GoldTownChamber and _pb_id=="lake_trail" and is_prebuilt("lake_trail"):
		_active.preview_trail_rocks(_pb_node)            # the trail's rocks stand in the desert before he mounts, not after
	elif _active is LogansLakeChamber:
		var ridge: Node = ridge_behind_lake()
		if ridge != null:
			_active.preview_ridge(ridge)
		_stand_trail_behind_lake()


## Whichever way he came to the lake (the ride in, back off the ridge, a resumed run), the trail to Dude's stands behind the shore as soon as
## there is one: parked after a visit, or built in the background.
func _stand_trail_behind_lake() -> void:
	if not (_active is LogansLakeChamber) or _active.has_trail_behind():
		return
	var trail: Node = world_routes.rooms.get("lake_trail", {}).get("node", null)
	if trail == null and _pb_id == "lake_trail" and is_prebuilt("lake_trail"):
		trail = _pb_node
	if is_instance_valid(trail):
		_active.adopt_trail(trail)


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

func _hold_trigger() -> void:
	if _mode == Mode.CHAMBER and is_instance_valid(_active) and _active.has_method("wants_release") and _active.wants_release():
		var down: bool = (not TouchUi.is_touch() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) \
			or (InputMap.has_action("attack") and Input.is_action_pressed("attack"))
		if not down:
			_active.release_trigger()
		return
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
		burials.enter_town(chamber)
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


## The road farmer is one man: when the claim office checkpoint is built he and his cart go there, out of the town (and off the woods road).
func _farmer_sets_out() -> Ep2RoadCart:
	var woods: Node = world_routes.rooms.get("woods_quad", {}).get("node", null)
	if is_instance_valid(woods):
		woods.release_farmer()
	return farmer_trip.leave_for_auction()


func _persist_town() -> void:
	var town: GoldTownChamber=farmer_trip.town
	if is_instance_valid(_active) and _active is GoldTownChamber:town=_active as GoldTownChamber
	var manager: Node = get_node_or_null("/root/GameManager")
	if not is_instance_valid(town):
		if manager != null and not burials.ledger.is_empty():
			manager.town_people_state["burials"] = burials.snapshot()
			manager.save_session()
		return
	var crowd: Ep2TownPeople = town.get_people()
	if manager != null and crowd != null:
		manager.town_people_state = crowd.snapshot()
		manager.town_people_state["burials"] = burials.snapshot()
		if is_instance_valid(farmer_trip.cart):manager.town_people_state["farmer_trip"]=farmer_trip.snapshot()
		manager.save_session()

func _sync_mouse_mode() -> void:
	if _mode == Mode.CHAMBER and _free_roam() and _active.wants_mouse_capture():
		return      # the player captured it for mouse look (click); leave it, ESC/the browser releases it
	var want: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if _mode == Mode.RUNNER else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want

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
			_active.select_weapon(Ep2ArmoryState.PICK)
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
		if k.pressed and not k.echo and k.physical_keycode in [KEY_C, KEY_CTRL] and _active.has_method("toggle_cover"):
			_active.toggle_cover()
			return true
		# R = load shells, one at a time (the Winchester's tube magazine).
		if k.pressed and k.physical_keycode == KEY_R and _active.has_method("reload"):
			_active.reload()
			return true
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
	burials.clear()
	Ep2Interlude.release_shared_art()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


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
	if what == NOTIFICATION_PREDELETE:
		_free_retired(1.0e6)
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_persist_armory()
		var manager: Node = get_node_or_null("/root/GameManager")
		if manager != null:
			manager.save_session()
