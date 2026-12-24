class_name Ep2HeistFilm
extends RefCounted
const FILE := "ep2_heist_film.ogv"
const LOCAL := "/tmp/ep2_heist_film.ogv"
const DEV_REL := "film/ep2_heist_film.ogv"        # the source copy beside the project (desktop / editor runs)
const SECONDS := 65.1
## Where "Hammer's Men" starts in the film (film seconds): measured by cross-correlating the song against the film's soundtrack.
const SONG_AT := 11.13
## The film starts once he is this far past the hall's front wall (metres): his first step through the doors.
const STEP_IN := 0.6
## How long the visit holds for a film still downloading once he has stepped in, before it plays without it (seconds).
const WAIT_MAX := 30.0
## Downloads tried per visit to the road before the film counts as failed.
const TRIES := 3

static var _state: String = ""                    # "", "loading", "ready", "failed"
static var _tries: int = 0
## Tests point this at a file to drive the film's cue without a browser or a screen.
static var force_path: String = ""


## Begin the background download (web); a film already here or on its way is left alone. Desktop runs read the source file in place.
static func start_fetch() -> void:
	if _state in ["loading", "ready"] or not OS.has_feature("web"):
		return
	_tries = 0
	_fetch()


static func _fetch() -> void:
	_tries += 1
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
	print("[EP2] heist film ", _state, " (", st, "), try ", _tries)
	if _state == "failed" and _tries < TRIES:
		_fetch()


## True while the web download is still on its way (the hall can wait a moment for it).
static func pending() -> bool:
	return OS.has_feature("web") and _state == "loading"


## The playable file, or "" when there is none yet (the theft then plays in the engine).
static func path() -> String:
	if force_path != "":
		return force_path
	if DisplayServer.get_name() == "headless":
		return ""                                     # gates and probes drive the theft in the engine (no decoder clock to wait for)
	if OS.has_feature("web"):
		return LOCAL if _state == "ready" else ""
	var dev: String = ProjectSettings.globalize_path("res://").path_join(DEV_REL)
	return dev if FileAccess.file_exists(dev) else ""
