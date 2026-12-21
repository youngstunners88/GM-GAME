class_name LoungeVideoHD
extends RefCounted
## The Smoke Lounge's high-quality brand video. It ships as a plain file next to the
## game (too big for index.pck), is fetched in the background when the lounge opens,
## and replaces the small packed clip once it is in. Desktop gets 1080p, touch 720p.

const FILE_1080 := "smoke_lounge_hd.ogv"
const FILE_720 := "smoke_lounge_hd720.ogv"
const LOCAL := "/tmp/smoke_lounge_hd.ogv"
const DEV_DIR := "film"                         # the source copies beside the project (desktop / editor runs)

static var _state: String = ""                  # "", "loading", "ready", "failed"
## Tests point this at a file to drive the swap without a browser.
static var force_path: String = ""


## The variant this device should play: 720p on touch devices, 1080p elsewhere.
static func variant() -> String:
	return FILE_720 if TouchMetrics.is_touch_capable() else FILE_1080


## Begin the background download (web) once per run. Desktop runs read the file in place.
static func start_fetch() -> void:
	if _state != "" or not OS.has_feature("web"):
		return
	_state = "loading"
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	win.set("__slhd_state", "loading")
	win.set("__slhd_tag", GameManager.BUILD_TAG)
	win.set("__slhd_touch", TouchMetrics.is_touch_capable())
	# Pure literal (security-sentinel INJ-003 form (a)): page base + one of two fixed names + the tag read from window.
	JavaScriptBridge.eval("(function(){var base=window.location.href.substring(0,window.location.href.lastIndexOf('/')+1);var name=window.__slhd_touch?'smoke_lounge_hd720.ogv':'smoke_lounge_hd.ogv';fetch(base+name+'?v='+encodeURIComponent(window.__slhd_tag||''),{cache:'force-cache'}).then(function(r){if(!r.ok){throw new Error('HTTP '+r.status);}return r.arrayBuffer();}).then(function(b){window.__slhd_buf=new Uint8Array(b);window.__slhd_state='fetched';}).catch(function(e){window.__slhd_state='failed: '+e;});})();", true)


## Called each frame in the lounge: once the bytes are in, write them into the engine's file system.
static func poll() -> void:
	if _state != "loading" or not OS.has_feature("web"):
		return
	var st: String = str(JavaScriptBridge.eval("window.__slhd_state", true))
	if st == "loading":
		return
	if st == "fetched":
		JavaScriptBridge.eval("(function(){try{engine.copyToFS('/tmp/smoke_lounge_hd.ogv',window.__slhd_buf);window.__slhd_state='ready';}catch(e){window.__slhd_state='failed: '+e;}window.__slhd_buf=null;})();", true)
		st = str(JavaScriptBridge.eval("window.__slhd_state", true))
	_state = "ready" if st == "ready" and FileAccess.file_exists(LOCAL) else "failed"
	print("[LOUNGE] hd video ", _state, " (", st, ")")


## The playable HD file, or "" while there is none (the packed clip keeps playing).
static func path() -> String:
	if force_path != "":
		return force_path
	if DisplayServer.get_name() == "headless":
		return ""
	if OS.has_feature("web"):
		return LOCAL if _state == "ready" else ""
	var dev: String = ProjectSettings.globalize_path("res://").path_join(DEV_DIR).path_join(variant())
	return dev if FileAccess.file_exists(dev) else ""


## A Theora stream for the HD file, or null while there is none.
static func stream() -> VideoStreamTheora:
	var p: String = path()
	if p == "" or not FileAccess.file_exists(p):
		return null
	var s := VideoStreamTheora.new()
	s.file = p
	return s
