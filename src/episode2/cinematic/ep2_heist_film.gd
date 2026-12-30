class_name Ep2HeistFilm
extends RefCounted
const FILE := "ep2_heist_film.ogv"
## path() for a browser that plays the H.264 film itself (the .ogv serves the ones that cannot, and desktop runs).
const NATIVE := "native"
const LOCAL := "/tmp/ep2_heist_film.ogv"
const DEV_REL := "film/ep2_heist_film.ogv"        # the source copy beside the project (desktop / editor runs)
const SECONDS := 65.1
## Where "Hammer's Men" starts in the film (film seconds): measured by cross-correlating the song against the film's soundtrack.
const SONG_AT := 11.13
## The film starts once he is this far past the hall's front wall (metres): his first step through the doors.
const STEP_IN := 0.6
## How long the visit holds for a film still downloading once he has stepped in, before it plays without it (seconds).
const WAIT_MAX := 30.0
## Seconds between a failed download and the next try; the last one repeats until the film is in.
const RETRY_AFTER := [1.0, 2.0, 4.0, 8.0, 15.0]

static var _state: String = ""                    # "", "loading" (on its way, pauses between tries included), "ready"
static var _tries: int = 0
static var _native: int = -1                      # -1 not asked yet, else 0 / 1
## Tests point this at a file to drive the film's cue without a browser or a screen.
static var force_path: String = ""


## Begin the background download (web), once: it waits for the Episode 2 art pack, then tries until the film is in. Desktop runs read the
## source file in place.
static func start_fetch(from: Node) -> void:
	if _state != "" or not OS.has_feature("web") or from == null or not from.is_inside_tree():
		return
	_state = "loading"
	_download(from.get_tree())


static func native() -> bool:
	if _native < 0:
		_native = 1 if Ep2HtmlVideo.supported() else 0
	return _native == 1


## Set the film up on `film`: the browser's player for the H.264 copy, the engine's for the .ogv.
static func prepare(film: Ep2VideoFilm, file_path: String) -> bool:
	if file_path != NATIVE:
		return film.prepare_file(file_path, SECONDS)
	return film.prepare_html(_native_source(), SECONDS)


## The downloaded copy, or (not all here yet) the file itself, streamed: the download is then dropped so it does not compete.
static func _native_source() -> String:
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if _state != "ready":
		_state = "streaming"
		win.set("__ep2f_tag", GameManager.BUILD_TAG)
		JavaScriptBridge.eval("(function(){if(window.__ep2f_abort){window.__ep2f_abort.abort();}var base=window.location.href.substring(0,window.location.href.lastIndexOf('/')+1);window.__ep2f_url=base+'ep2_heist_film.mp4?v='+encodeURIComponent(window.__ep2f_tag||'');})();", true)
	return str(JavaScriptBridge.eval("window.__ep2f_url", true))


static func retry_delay(tries: int) -> float:
	return RETRY_AFTER[clampi(tries - 1, 0, RETRY_AFTER.size() - 1)]


static func _download(tree: SceneTree) -> void:
	while Ep2Extras.state() == "loading":
		await tree.create_timer(0.5).timeout
	while _state == "loading":
		_tries += 1
		_request()
		var st: String = "loading"
		while st == "loading":
			await tree.create_timer(0.25).timeout
			st = str(JavaScriptBridge.eval("window.__ep2f_state", true))
		if _state != "loading":
			return                                    # the film is being streamed instead
		if st == "fetched":
			st = _write_fetched()
		if st == "ready" and (native() or FileAccess.file_exists(LOCAL)):
			_state = "ready"
			print("[EP2] heist film ready, try ", _tries)
			return
		print("[EP2] heist film not here yet (", st, "), try ", _tries, ", again in ", retry_delay(_tries), " s")
		await tree.create_timer(retry_delay(_tries)).timeout


## One request, given up after 3 minutes. A retry goes past the browser's cache, which can hold the failed answer.
static func _request() -> void:
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	win.set("__ep2f_state", "loading")
	win.set("__ep2f_tag", GameManager.BUILD_TAG)
	win.set("__ep2f_cache", "force-cache" if _tries == 1 else "reload")
	win.set("__ep2f_file", "ep2_heist_film.mp4" if native() else FILE)
	# Pure literal (security-sentinel INJ-003 form (a)): page base + file name + values read from window, never interpolated.
	JavaScriptBridge.eval("(function(){var base=window.location.href.substring(0,window.location.href.lastIndexOf('/')+1);var c=new AbortController();window.__ep2f_abort=c;var t=setTimeout(function(){c.abort();},180000);fetch(base+window.__ep2f_file+'?v='+encodeURIComponent(window.__ep2f_tag||''),{cache:window.__ep2f_cache,signal:c.signal}).then(function(r){if(!r.ok){throw new Error('HTTP '+r.status);}return r.arrayBuffer();}).then(function(b){clearTimeout(t);window.__ep2f_buf=new Uint8Array(b);window.__ep2f_state='fetched';}).catch(function(e){clearTimeout(t);window.__ep2f_state='failed: '+e;});})();", true)


## Write the fetched bytes into the engine's file system (9 MB: a few milliseconds) and free the browser's copy.
static func _write_fetched() -> String:
	if native():
		JavaScriptBridge.eval("(function(){window.__ep2f_url=URL.createObjectURL(new Blob([window.__ep2f_buf],{type:'video/mp4'}));window.__ep2f_buf=null;window.__ep2f_state='ready';})();", true)
		return "ready"
	JavaScriptBridge.eval("(function(){try{engine.copyToFS('/tmp/ep2_heist_film.ogv',window.__ep2f_buf);window.__ep2f_state='ready';}catch(e){window.__ep2f_state='failed: '+e;}window.__ep2f_buf=null;})();", true)
	return str(JavaScriptBridge.eval("window.__ep2f_state", true))


## True while the web download is still on its way (the hall can wait a moment for it).
static func pending() -> bool:
	return _state == "loading" and not native()     # the browser's player streams what has not arrived: nothing to wait for


## The playable file, or "" when there is none yet (the theft then plays in the engine).
static func path() -> String:
	if force_path != "":
		return force_path
	if DisplayServer.get_name() == "headless":
		return ""                                     # gates and probes drive the theft in the engine (no decoder clock to wait for)
	if OS.has_feature("web"):
		if native():
			return NATIVE
		return LOCAL if _state == "ready" else ""
	var dev: String = ProjectSettings.globalize_path("res://").path_join(DEV_REL)
	return dev if FileAccess.file_exists(dev) else ""
