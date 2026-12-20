class_name Ep2HeistFilm
extends RefCounted
const FILE := "ep2_heist_film.ogv"
const LOCAL := "/tmp/ep2_heist_film.ogv"
const DEV_REL := "film/ep2_heist_film.ogv"        # the source copy beside the project (desktop / editor runs)
const SECONDS := 30.0
## The pose the film's last frame was rendered from (tools/ep2_film/heist_keys/handoff.json), house-local: play resumes here.
const HANDOFF_EYE := Vector3(-6.4, 0.0, 21.4)
const HANDOFF_AT := Vector3(-11.0, 1.6, 25.9)
## The crew's lead man is "bursting out of the door" once he is this far west (house-local x; the side door's wall is x -11).
const DOOR_X := -10.4

static var _state: String = ""                    # "", "loading", "ready", "failed"


## Begin the background download (web) - once. Desktop runs read the source file in place.
static func start_fetch() -> void:
	if _state != "" or not OS.has_feature("web"):
		return
	_state = "loading"
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	win.set("__ep2f_state", "loading")
	win.set("__ep2f_tag", GameManager.BUILD_TAG)
	# Pure literal (security-sentinel INJ-003 form (a)): page base + file name + the tag read from window, never interpolated.
	JavaScriptBridge.eval("(function(){var base=window.location.href.substring(0,window.location.href.lastIndexOf('/')+1);fetch(base+'ep2_heist_film.ogv?v='+encodeURIComponent(window.__ep2f_tag||''),{cache:'force-cache'}).then(function(r){if(!r.ok){throw new Error('HTTP '+r.status);}return r.arrayBuffer();}).then(function(b){window.__ep2f_buf=new Uint8Array(b);window.__ep2f_state='fetched';}).catch(function(e){window.__ep2f_state='failed: '+e;});})();", true)


## Called each frame on the road: once the bytes are in, write them into the engine's file system (4-5 MB: a few milliseconds).
static func poll() -> void:
	if _state != "loading" or not OS.has_feature("web"):
		return
	var st: String = str(JavaScriptBridge.eval("window.__ep2f_state", true))
	if st == "loading":
		return
	if st == "fetched":
		JavaScriptBridge.eval("(function(){try{engine.copyToFS('/tmp/ep2_heist_film.ogv',window.__ep2f_buf);window.__ep2f_state='ready';}catch(e){window.__ep2f_state='failed: '+e;}window.__ep2f_buf=null;})();", true)
		st = str(JavaScriptBridge.eval("window.__ep2f_state", true))
	_state = "ready" if st == "ready" and FileAccess.file_exists(LOCAL) else "failed"
	print("[EP2] heist film ", _state, " (", st, ")")


## The playable file, or "" when there is none yet (the theft then plays in the engine).
static func path() -> String:
	if DisplayServer.get_name() == "headless":
		return ""                                     # gates and probes drive the theft in the engine (no decoder clock to wait for)
	if OS.has_feature("web"):
		return LOCAL if _state == "ready" else ""
	var dev: String = ProjectSettings.globalize_path("res://").path_join(DEV_REL)
	return dev if FileAccess.file_exists(dev) else ""
