extends Node
class ExitProbe extends "res://src/episode2/ep2_entry.gd":
 var left: bool = false
 func _ready() -> void: pass
 func _go_home() -> void: left=true
var checks: int = 0
var failures: int = 0
## Continue builds the saved room behind the progress bar and enters it when it is ready.
func _room_entered(entry: Node) -> void:
 check("the saved room is built behind a bar, not in one frame",entry._enter_room.is_valid() and entry._banner.text!="")
 for i in 1500:
  if not entry._enter_room.is_valid(): break
  await get_tree().process_frame
 check("...and the bar is gone once he is in",not entry._enter_room.is_valid() and entry._banner.text=="")

func check(label: String, ok: bool) -> void:
 checks += 1
 if not ok: failures += 1
 print("[PASS] "+label if ok else "[FAIL] "+label)
func menu_route() -> String:
 var old: Node = get_tree().current_scene
 var menu := Node.new()
 menu.scene_file_path = GameManager.MENU_SCENE
 get_tree().root.add_child(menu);get_tree().current_scene = menu
 var route: String = GameManager.level_scene(GameManager.highest_unlocked_level)
 get_tree().current_scene = old;menu.free()
 return route
func playing() -> void:
 if StateMachine.is_paused(): StateMachine.change_state(StateMachine.State.PLAYING)
 if not StateMachine.is_playing():
  if not StateMachine.is_state(StateMachine.State.TRANSITIONING): StateMachine.change_state(StateMachine.State.TRANSITIONING)
  StateMachine.change_state(StateMachine.State.PLAYING)
func _ready() -> void:
 var existed: bool = FileAccess.file_exists(GameManager.SAVE_PATH)
 var original: String = FileAccess.get_file_as_string(GameManager.SAVE_PATH) if existed else ""
 for fixture in [[true,true],[1,true],[false,false],[0,false],[null,false],["true",false],["1",false],[2,false],[-1,false],[1.0,false]]:
  var result: Variant = fixture[0]
  check("browser write confirmation type %d value %s" % [typeof(result),str(result)],GameManager._browser_write_confirmed(result)==fixture[1])
 GameManager.manual_resume = {};GameManager.reset_session()
 # Every shipped chamber must survive the same validation used by Save AND load.
 # The ride to the lake was added to the scene registry but omitted from this allowlist.
 for room in Ep2SessionRoot.CHAMBER_SCENES:
  var record: Dictionary = {"version":1,"episode":2,"state":GameManager.session_data().duplicate(true),"section":{"mode":2,"segment":0,"room":room}}
  check("Save confirms the registered room " + room,GameManager.save_manual_checkpoint(record) and GameManager.manual_save_status()==1)
  GameManager.manual_resume={}
  check("disk reload retains the registered room " + room,GameManager.load_session() and GameManager.manual_resume.get("section",{}).get("room")==room)
 check("unknown chamber remains rejected",not GameManager.valid_resume({"version":1,"episode":2,"state":{},"section":{"mode":2,"segment":0,"room":"untrusted_room"}}))
 GameManager.manual_resume = {};GameManager.reset_session()
 GameManager.highest_unlocked_level = 3
 GameManager.current_level = 1
 GameManager.total_score = 150
 GameManager.purse_add("btc", 4)
 GameManager.save_checkpoint(1, 2, Vector2(1400, 300))
 GameManager.purse_add("btc", 6)
 GameManager.total_score = 900
 var pm: CanvasLayer = load("res://src/ui/pause_menu.tscn").instantiate()
 add_child(pm);playing()
 await get_tree().process_frame
 var pause_key := InputEventKey.new();pause_key.pressed=true;pause_key.keycode=KEY_P;pause_key.physical_keycode=KEY_P
 check("P is mapped to pause",pause_key.is_action_pressed("pause"))
 pm._unhandled_input(pause_key)
 check("Episode1 pause freezes the tree",StateMachine.is_paused() and get_tree().paused)
 pm.get_node("VBox/SaveBtn").pressed.emit()
 check("pause Save writes a real checkpoint",FileAccess.file_exists(GameManager.SAVE_PATH) and GameManager.manual_resume.get("episode")==1)
 check("manual save does not unpause the game",StateMachine.is_paused())
 check("checkpoint owns immutable currency, not later mutations",GameManager.manual_resume.state.token_purse.btc==4)
 GameManager.save_session() # rolling autosave must not erase the explicit slot
 GameManager.reset_session()
 check("saved file reloads",GameManager.load_session())
 check("Episode1 checkpoint and score restore together",GameManager.get_checkpoint(1)==Vector2(1400,300) and GameManager.total_score==150 and GameManager.purse_balance("btc")==4)
 check("Continue chooses saved stage rather than highest unlock",menu_route()==GameManager.LEVEL_SEQUENCE[0])
 var previous: String = FileAccess.get_file_as_string(GameManager.SAVE_PATH)
 check("failed storage write reports failure",not GameManager.write_session({},"user://missing-directory/save.json"))
 check("failed write preserves existing save",FileAccess.get_file_as_string(GameManager.SAVE_PATH)==previous)
 check("malformed manual record is rejected",not GameManager.save_manual_checkpoint({"version":1,"episode":2,"state":{},"section":{"mode":2,"segment":999,"room":"gold_town"}}))
 check("rejected save preserves previous checkpoint",FileAccess.get_file_as_string(GameManager.SAVE_PATH)==previous)
 pm._unhandled_input(pause_key)
 check("P resumes Episode1",StateMachine.is_playing() and not get_tree().paused)
 check("Episode1 has no HUD pause button",pm._run_controls.get_node_or_null("PauseButton")==null)
 pm.queue_free();await get_tree().process_frame
 playing()
 GameManager.manual_resume={};GameManager.ep2_story_unlocked=true
 var entry: Node = load("res://src/episode2/ep2_entry.tscn").instantiate()
 add_child(entry);await get_tree().process_frame
 var root: Ep2SessionRoot = entry._root
 root.get_active().set_physics_process(false)
 check("Episode2 retains Save without a HUD pause button",entry._run_controls.get_node_or_null("PauseButton")==null and entry._run_controls.save_button!=null)
 check("HUD Save cannot capture jump/Space focus",entry._run_controls.save_button.focus_mode==Control.FOCUS_NONE)
 entry._unhandled_input(pause_key)
 check("P pauses Episode2",entry.is_pause_open() and StateMachine.is_paused())
 await get_tree().process_frame
 entry.get_overlay()._input(pause_key)
 check("P resumes Episode2",not entry.is_pause_open() and StateMachine.is_playing())
 var event := InputEventKey.new();event.pressed=true;event.keycode=KEY_ESCAPE;event.physical_keycode=KEY_ESCAPE
 entry._unhandled_input(event)
 check("desktop Escape opens pause instead of leaving",entry.is_pause_open() and StateMachine.is_paused())
 check("paused Episode2 exposes the mouse pointer for Save and Home",Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
 var distance: float = root.get_active().get_distance()
 await get_tree().process_frame
 check("paused runner distance stays frozen",root.get_active().get_distance()==distance)
 entry._run_controls.save_button.pressed.emit()
 check("visible Save stores the runner checkpoint",GameManager.manual_resume.get("episode")==2 and GameManager.manual_resume.section.mode==1)
 check("save confirms the restore point",entry._run_controls.status.text.begins_with("Saved: Episode 2"))
 entry.get_overlay()._input(event)
 check("Escape resumes the paused runner",not entry.is_pause_open() and StateMachine.is_playing())
 var exit_probe:=ExitProbe.new();add_child(exit_probe);exit_probe._unhandled_input(event)
 check("nonpausable contexts retain an Escape exit",exit_probe.left)
 exit_probe.queue_free()
 # Save a later actual room, not just a segment number on paper.
 root.armory.acquire(Ep2ArmoryState.WIN)
 root.armory.firearm(Ep2ArmoryState.WIN).rounds=3
 root._rewarded_chambers={0:true,100:true}
 root._totals.gold_awarded=23
 root._chain_id="logans_lake";root._chain_n=4;root._completed_distance=1800
 root._enter_chamber()
 root.get_active().set_physics_process(false)
 check("later section Save succeeds",entry._save_checkpoint())
 var saved_btc: int = GameManager.purse_balance("btc")
 GameManager.purse_add("btc",15)
 root.armory.firearm(Ep2ArmoryState.WIN).rounds=1
 GameManager.save_session() # mutate autosave after the explicit save
 entry.queue_free();await get_tree().process_frame
 check("fresh session reloads later section",GameManager.load_session() and menu_route()==GameManager.EPISODE2_SCENE)
 GameManager.ep2_story_unlocked=false
 check("saved data never grants an access bypass",not GameManager.ep2_story_unlocked)
 GameManager.ep2_story_unlocked=true # fixture already earned the episode, no shipped bypass
 var next: Node = load("res://src/episode2/ep2_entry.tscn").instantiate()
 add_child(next);await get_tree().process_frame
 await _room_entered(next)
 var restored: Ep2SessionRoot = next._root
 check("Continue enters the saved lake instead of the opening run",restored.get_mode()==Ep2SessionRoot.Mode.CHAMBER and restored.get_active().name.contains("Lake"))
 check("completed reward guards and totals survive JSON",restored._rewarded_chambers.has(100) and restored._totals.gold_awarded==23 and restored._chain_n==4)
 check("later transient spending rolls back with the section",GameManager.purse_balance("btc")==saved_btc and restored.armory.firearm(Ep2ArmoryState.WIN).rounds>1)
 check("Logan story restarts at its coherent section checkpoint",restored.get_active().has_method("get_beat") and restored.get_active().get_beat()==LogansLakeChamber.Beat.ARRIVE and restored.get_active().staging_count()==0)
 # Exercise the previously rejected ride through the actual restore path, too.
 restored._chain_id="lake_trail";restored._enter_chamber()
 restored.get_active().set_physics_process(false)
 check("ride to the lake Save succeeds",next._save_checkpoint())
 GameManager.save_session()
 next.queue_free();await get_tree().process_frame
 GameManager.manual_resume={};GameManager.pending_episode2_resume={}
 check("Continue routes the saved ride through Episode2 entry",GameManager.load_session() and menu_route()==GameManager.EPISODE2_SCENE)
 GameManager.ep2_story_unlocked=false
 var gated: Node = load("res://src/episode2/ep2_entry.tscn").instantiate()
 add_child(gated);await get_tree().process_frame
 check("saved ride waits behind the access gate",gated._gate!=null and gated._root==null and GameManager.pending_episode2_resume.get("section",{}).get("room")=="lake_trail")
 gated.queue_free();await get_tree().process_frame
 GameManager.ep2_story_unlocked=true # earned-access fixture; never serialized
 next=load("res://src/episode2/ep2_entry.tscn").instantiate()
 add_child(next);await get_tree().process_frame
 await _room_entered(next)
 check("Continue restores the ride instead of the opening mine",next._root.get_active() is LakeTrailChamber and GameManager.pending_episode2_resume.is_empty())
 var saves: Array = [0]
 next._run_controls.save_action = func() -> bool:
  saves[0] += 1
  return true
 var button: Button = next._run_controls.save_button
 Input.action_press("move_right")
 var down := InputEventScreenTouch.new();down.index=3;down.pressed=true;down.position=button.size*.5
 var up := InputEventScreenTouch.new();up.index=3;up.pressed=false;up.position=down.position
 button.gui_input.emit(down);button.gui_input.emit(up);button.pressed.emit()
 check("second finger saves once without releasing the steering thumb",saves[0]==1 and Input.is_action_pressed("move_right"))
 Input.action_release("move_right")
 await get_tree().process_frame
 var disk_before: String = FileAccess.get_file_as_string(GameManager.SAVE_PATH)
 next._run_controls.save_action = func() -> bool: return GameManager.write_session({},"user://missing-directory/save.json")
 button.pressed.emit()
 check("visible storage failure never claims a save or damages the old one",next._run_controls.status.text.begins_with("Save failed") and FileAccess.get_file_as_string(GameManager.SAVE_PATH)==disk_before)
 next.queue_free();await get_tree().process_frame
 # A legacy save still uses its ordinary fields and no manual-slot route.
 GameManager.manual_resume={};GameManager.total_score=77;GameManager.save_session();GameManager.total_score=0
 check("legacy/no-manual save remains compatible",GameManager.load_session() and GameManager.total_score==77 and GameManager.manual_resume.is_empty())
 GameManager.write_session({})
 check("an empty legacy object still loads its defaults",GameManager.load_session() and GameManager.total_score==0)
 if existed:
  var backup:=FileAccess.open(GameManager.SAVE_PATH,FileAccess.WRITE)
  backup.store_string(original);backup.close()
 else:DirAccess.remove_absolute(GameManager.SAVE_PATH)
 print("MANUAL_CHECKPOINT: ",checks," checks, ",failures," failed")
 get_tree().quit(0 if failures==0 else 1)
