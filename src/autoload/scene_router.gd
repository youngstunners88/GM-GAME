extends Node

# Async scene loading with optional transition + memory tracking.
# Uses ResourceLoader's threaded path so the main thread keeps rendering
# the previous scene (or fade) while the next scene loads.

signal load_progress(progress: float)
signal load_finished(scene_path: String)
signal revealed

enum Transition { INSTANT, FADE, SLIDE, SMOKE, DIAMOND, GOLD }

## Default length of a wipe out / in (SMOKE, DIAMOND, GOLD).
const DEFAULT_WIPE_SECONDS: float = 0.45
## Blaze Rush's shorter wipe. Used ONLY by callers that pass
## blaze_wipe_seconds() next to blaze_transition_for_level(); the global default
## above is never changed (boss-3 / Episode 2 hand-offs, vault doors etc. keep 0.45).
const BLAZE_WIPE_SECONDS: float = 0.30

## Length of the wipe of the load in flight (and of its reveal).
var _wipe_seconds: float = DEFAULT_WIPE_SECONDS
## False from load_scene() until the reveal that follows it has finished.
var _revealed: bool = true
## Bumped by every load_scene(); a reveal that finds a newer load in flight stays quiet.
var _load_gen: int = 0

var _loading_path: String = ""
var _transition_type: Transition = Transition.INSTANT
var _node_count_before: int = 0

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process(false)
    if OS.has_feature("web"):
        _recover_episode2_entry.call_deferred()

## The browser may recreate the game during the mobile unlock handoff. Remember
## the route for this tab only. Episode 2 still checks its own unlock on entry.
func remember_episode2_entry() -> void:
    JavaScriptBridge.eval(
        "try { window.sessionStorage.setItem('smokerealm_ep2_entry', '1'); } catch (e) {}", true)

func clear_episode2_entry() -> void:
    JavaScriptBridge.eval(
        "try { window.sessionStorage.removeItem('smokerealm_ep2_entry'); } catch (e) {}", true)

func _recover_episode2_entry() -> void:
    # On the web, the first frame can run before the boot scene is installed.
    while get_tree().current_scene == null:
        await get_tree().process_frame
    var pending: Variant = JavaScriptBridge.eval(
        "(function(){try{const pending=window.sessionStorage.getItem('smokerealm_ep2_entry')==='1';window.sessionStorage.removeItem('smokerealm_ep2_entry');return pending;}catch(e){return false;}})();", true)
    var current := get_tree().current_scene
    if bool(pending) and current.scene_file_path == GameManager.MENU_SCENE \
            and StateMachine.is_state(StateMachine.State.MENU) and not TransitionDirector.is_busy():
        print("[EP2] recovering password handoff")
        load_scene(GameManager.EPISODE2_SCENE)

static func blaze_transition_for_level(level_index: int) -> Transition:
    match level_index:
        2:
            return Transition.DIAMOND
        3:
            return Transition.GOLD
        _:
            return Transition.SMOKE

static func blaze_wipe_seconds() -> float:
    return BLAZE_WIPE_SECONDS

## True when no load is mid-flight and the last reveal has finished.
func is_revealed() -> bool:
    return _revealed

## `wipe_seconds` <= 0 (the default) keeps DEFAULT_WIPE_SECONDS; it only matters
## for the SMOKE / DIAMOND / GOLD wipes.
func load_scene(path: String, transition_type: Transition = Transition.FADE, wipe_seconds: float = -1.0) -> void:
    if _loading_path != "":
        push_warning("SceneRouter: load already in progress for %s" % _loading_path)
        return

    if _divert_to_director(path):
        return

    Engine.time_scale = 1.0
    get_tree().paused = false

    StateMachine.change_state(StateMachine.State.TRANSITIONING)
    _loading_path = path
    _transition_type = transition_type
    _wipe_seconds = wipe_seconds if wipe_seconds > 0.0 else DEFAULT_WIPE_SECONDS
    _revealed = false
    _load_gen += 1
    _node_count_before = _count_nodes()
    print("[SceneRouter] Loading %s (nodes before: %d)" % [path, _node_count_before])

    match transition_type:
        Transition.FADE:
            SceneTransition.fade_out()
            await get_tree().create_timer(0.3).timeout
        Transition.SMOKE:
            SceneTransition.wipe_out("smoke", _wipe_seconds)
            await get_tree().create_timer(_wipe_seconds).timeout
        Transition.DIAMOND:
            SceneTransition.wipe_out("diamond", _wipe_seconds)
            await get_tree().create_timer(_wipe_seconds).timeout
        Transition.GOLD:
            SceneTransition.wipe_out("gold", _wipe_seconds)
            await get_tree().create_timer(_wipe_seconds).timeout
        _:
            pass

    await _warm_next_episode(_loading_path)
    if _cancel_defeated_boss_reload():
        return

    # Web export: ResourceLoader's threaded path can stall forever (the load
    # starts but never reaches LOADED), leaving the fade overlay on screen.
    # The pck is already in memory on web, so load synchronously instead.
    if OS.has_feature("web"):
        var scene_path := _loading_path
        var err_web := get_tree().change_scene_to_file(scene_path)
        if err_web != OK:
            push_error("SceneRouter: change_scene_to_file failed for %s (err %d)" % [scene_path, err_web])
            # A failed scene change strands the player on a fade overlay — the
            # most player-visible failure this game has.
            ErrorReporter.report("scene_load_failed", {"path": scene_path, "err": err_web, "route": "web"})
            _abort_load()
            return
        await get_tree().process_frame
        # Keep _loading_path set until here so a second load_scene() call
        # cannot race this coroutine through the await window.
        _loading_path = ""
        _play_in_transition()
        print("[SceneRouter] Loaded %s (sync web path)" % scene_path)
        load_finished.emit(scene_path)
        return

    var err := ResourceLoader.load_threaded_request(path)
    if err != OK:
        push_error("SceneRouter: load_threaded_request failed for %s (err %d)" % [path, err])
        ErrorReporter.report("scene_load_failed", {"path": path, "err": err, "route": "threaded_request"})
        _abort_load()
        return
    set_process(true)

## True when the TransitionDirector took this load (Episode 2 only). A hand-off already in flight swallows the
## duplicate request (a second tap on the EPISODE 2 button). A missing scene falls through to the normal route, whose
## failure handling (_abort_load) is the established one.
func _divert_to_director(path: String) -> bool:
    if path != GameManager.EPISODE2_SCENE or not ResourceLoader.exists(path):
        return false
    if TransitionDirector.is_busy():
        return true
    TransitionDirector.go(path)
    return true

## Tests set this: Episode 2 is only read ahead where loading and playing share one thread (the web build).
var warm_ahead_forced: bool = false

## The wipe into the last stage also covers reading Episode 2, so its boss film starts and ends without a wait.
## The earlier stages let go of it again.
func _warm_next_episode(path: String) -> void:
    if not (warm_ahead_forced or OS.has_feature("web")):
        return
    var stage: int = GameManager.LEVEL_SEQUENCE.find(path)
    if stage < 0:
        return
    if stage < GameManager.LEVEL_SEQUENCE.size() - 1:
        TransitionDirector.forget_warm()
        return
    if not TransitionDirector.is_ready_for(GameManager.EPISODE2_SCENE):
        AudioManager.fade_out_music(0.2)
    get_tree().paused = true
    await TransitionDirector.warm_behind_wipe(GameManager.EPISODE2_SCENE)
    get_tree().paused = false

func _abort_load() -> void:
    _loading_path = ""
    set_process(false)
    _play_in_transition()
    StateMachine.recover_from_transition()

## Reveal the freshly loaded (or restored) scene with whatever transition
## covered it — wipes reverse their dissolve, everything else lifts the fade.
func _play_in_transition() -> void:
    # Captured BEFORE the first await: a newer load_scene() may reassign these
    # while this reveal is still running.
    var kind: Transition = _transition_type
    var seconds: float = _wipe_seconds
    var gen: int = _load_gen
    match kind:
        Transition.SMOKE, Transition.DIAMOND, Transition.GOLD:
            await SceneTransition.wipe_in(seconds)
        Transition.FADE:
            await SceneTransition.fade_in()
        _:
            # No cover to lift (INSTANT / SLIDE): the legacy fade_in on a clear
            # overlay, and the scene is revealed right now.
            SceneTransition.fade_in()
    if gen != _load_gen:
        return
    _revealed = true
    revealed.emit()

func _process(_delta: float) -> void:
    if _loading_path == "":
        set_process(false)
        return
    var progress: Array = []
    var status := ResourceLoader.load_threaded_get_status(_loading_path, progress)
    match status:
        ResourceLoader.THREAD_LOAD_IN_PROGRESS:
            if not progress.is_empty():
                load_progress.emit(progress[0])
        ResourceLoader.THREAD_LOAD_LOADED:
            _finalise_load()
        ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            push_error("SceneRouter: failed to load %s" % _loading_path)
            ErrorReporter.report("scene_load_failed", {"path": _loading_path, "route": "threaded_status"})
            _abort_load()

## A final hit can win during the contact fade. Keep the scene that owns the victory film.
func _cancel_defeated_boss_reload() -> bool:
    if not GameManager._boss_restart_pending or _loading_path != GameManager.LEVEL_SEQUENCE[2]:
        return false
    if not StateMachine.is_state(StateMachine.State.LEVEL_COMPLETE):
        return false
    _loading_path = ""
    set_process(false)
    GameManager.reset_boss_restart_flag()
    _play_in_transition()
    print("[SceneRouter] Boss defeated during restart, keeping victory film")
    return true

func _finalise_load() -> void:
    var packed: PackedScene = ResourceLoader.load_threaded_get(_loading_path)
    if _cancel_defeated_boss_reload():
        return
    var path := _loading_path
    _loading_path = ""
    set_process(false)

    # Auto-cleanup previous scene
    var current := get_tree().current_scene
    if current != null:
        current.queue_free()

    var inst := packed.instantiate()
    get_tree().root.add_child(inst)
    get_tree().current_scene = inst

    _play_in_transition()

    var nodes_after := _count_nodes()
    print("[SceneRouter] Loaded %s (nodes after: %d, delta: %+d)" % [
        path, nodes_after, nodes_after - _node_count_before
    ])
    load_finished.emit(path)

func _count_nodes() -> int:
    return get_tree().root.get_child_count() + _count_descendants(get_tree().root)

func _count_descendants(n: Node) -> int:
    var total := 0
    for child in n.get_children():
        total += 1 + _count_descendants(child)
    return total
