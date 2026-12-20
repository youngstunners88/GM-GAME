extends Node

signal wallet_connected(address: String)
signal wallet_failed(reason: String)
signal balances_refreshed()
## Offline mode (Video-Game Layer): fires on every online<->offline flip.
signal connectivity_changed(online: bool)

var config: Dictionary = {}
var wallet_address: String = ""
var token_balances: Dictionary = {}   # "smoke"/"diamonds"/"goldmine" -> float
var _js_ready := false
var _bridge = null

var backend_online: bool = false
var _health_checked_once: bool = false
const ANALYTICS_QUEUE_PATH := "user://analytics_queue.json"
const LEADERBOARD_CACHE_PATH := "user://leaderboard_cache.json"
const HEALTH_TIMEOUT := 5.0
const RECONNECT_INTERVAL := 30.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_config()
	_init_js()
	_start_health_loop()

## Boot health check (5s timeout) + 30s reconnect probes while offline.
## No backend configured -> permanently offline-quiet (no banner nagging:
## that's the pre-deploy state, not a network failure).
func _start_health_loop() -> void:
	if not has_backend():
		return
	_probe_health()
	var t := Timer.new()
	t.wait_time = RECONNECT_INTERVAL
	t.autostart = true
	add_child(t)
	t.timeout.connect(func() -> void:
		if not backend_online:
			_probe_health())

func _probe_health() -> void:
	var http := HTTPRequest.new()
	http.timeout = HEALTH_TIMEOUT
	add_child(http)
	http.request_completed.connect(func(_r, code, _h, _d) -> void:
		_on_health_result(code >= 200 and code < 300)
		http.queue_free())
	var err := http.request(config["backend_base_url"].rstrip("/") + "/health")
	if err != OK:
		_on_health_result(false)
		http.queue_free()

func _on_health_result(ok: bool) -> void:
	var was := backend_online
	backend_online = ok
	var first := not _health_checked_once
	_health_checked_once = true
	if was != ok or first:
		connectivity_changed.emit(ok)
	if ok and (first or not was):
		_flush_analytics_queue()

## True when calls should actually hit the network.
func is_online() -> bool:
	return has_backend() and backend_online

# ---- Analytics offline queue ---------------------------------------------

## Queue one analytics payload for later delivery (bounded at 200 entries).
func _queue_analytics(path: String, body: Dictionary) -> void:
	var q: Array = []
	if FileAccess.file_exists(ANALYTICS_QUEUE_PATH):
		var f := FileAccess.open(ANALYTICS_QUEUE_PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_ARRAY:
				q = parsed
	q.append({"path": path, "body": body})
	if q.size() > 200:
		q = q.slice(q.size() - 200)
	var w := FileAccess.open(ANALYTICS_QUEUE_PATH, FileAccess.WRITE)
	if w:
		w.store_string(JSON.stringify(q))

## Silent sync on reconnect: replay the queue, then clear it.
func _flush_analytics_queue() -> void:
	if not FileAccess.file_exists(ANALYTICS_QUEUE_PATH):
		return
	var f := FileAccess.open(ANALYTICS_QUEUE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	DirAccess.remove_absolute(ANALYTICS_QUEUE_PATH)
	if typeof(parsed) != TYPE_ARRAY:
		return
	for item in (parsed as Array):
		if typeof(item) == TYPE_DICTIONARY:
			_backend("POST", str(item.get("path", "/event")), item.get("body", {}), func(_x): pass)
	track("offline_sync_completed")

func _load_config() -> void:
	if not FileAccess.file_exists("res://config.json"):
		return
	var f := FileAccess.open("res://config.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		config = parsed

## Load web/web3.js into the page and grab a handle. Web export only.
func _init_js() -> void:
	if not OS.has_feature("web"):
		return
	if not Engine.has_singleton("JavaScriptBridge") and not ClassDB.class_exists("JavaScriptBridge"):
		return
	# JavaScriptBridge is a global in web builds.
	_bridge = Engine.get_singleton("JavaScriptBridge") if Engine.has_singleton("JavaScriptBridge") else null
	var has: Variant = JavaScriptBridge.eval("typeof window.LilBluntWeb3 !== 'undefined'", true)
	_js_ready = bool(has)

func _hex(s: String) -> String:
	var re := RegEx.new()
	re.compile("^0x[0-9a-fA-F]{1,64}$")
	return s if re.search(s) != null else ""

func has_backend() -> bool:
	return config.get("backend_base_url", "") != ""

func is_web3_available() -> bool:
	return _js_ready and OS.has_feature("web")

# ---- Wallet -------------------------------------------------------------

## Ask the browser wallet (window.ethereum) to connect. Fills wallet_address
## and emits wallet_connected, or wallet_failed. No-op off-web.
func connect_wallet() -> void:
	if not is_web3_available():
		wallet_failed.emit("No wallet available (play on the web build with a wallet extension).")
		return
	JavaScriptBridge.eval("window.LilBluntWeb3.connect();", true)
	var deadline := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < deadline:
		var addr := str(JavaScriptBridge.eval("window.LilBluntWeb3.addr || ''", true))
		if addr.begins_with("0x") and addr.length() == 42:
			wallet_address = addr
			wallet_connected.emit(addr)
			await _refresh_token_balances()
			return
		var err := str(JavaScriptBridge.eval("window.LilBluntWeb3.connectError || ''", true))
		if err != "":
			wallet_failed.emit("Wallet connection was declined.")
			return
		await get_tree().create_timer(0.25).timeout
	wallet_failed.emit("Wallet connection timed out.")

func short_address(addr: String = "") -> String:
	var a := addr if addr != "" else wallet_address
	if a.length() < 12:
		return a
	return a.substr(0, 6) + "..." + a.substr(a.length() - 4, 4)

# ---- Token-gated perks (Movie Layer) -----------------------------------

func _refresh_token_balances() -> void:
	token_balances = {"smoke": 0.0, "diamonds": 0.0, "goldmine": 0.0}
	var owner: String = _hex(wallet_address)
	if owner == "":
		balances_refreshed.emit()
		return
	if is_online():
		_backend("GET", "/balances?owner=" + owner, {}, func(res: Variant) -> void:
			if typeof(res) == TYPE_DICTIONARY and (res as Dictionary).get("ok", false):
				var b: Dictionary = (res as Dictionary).get("balances", {})
				for key in ["smoke", "diamonds", "goldmine"]:
					token_balances[key] = 1.0 if str(b.get(key, "0")) not in ["0", ""] else 0.0
			balances_refreshed.emit())
		return
	if not is_web3_available():
		balances_refreshed.emit()
		return
	var contracts: Dictionary = config.get("contracts", {})
	# Phase 1 — kick each async eth_call (result caches into web3.js on resolve).
	for key in ["smoke", "diamonds", "goldmine"]:
		var addr: String = _hex(contracts.get(key + "_erc20", ""))
		if addr != "":
			JavaScriptBridge.eval(
				"window.LilBluntWeb3.balanceOf('%s','%s')" % [_hex(addr), _hex(owner)], true)
	# Let the promises resolve before reading the cache back.
	await get_tree().create_timer(0.8).timeout
	# Phase 2 — read the now-populated cache (balanceOf returns cached value).
	for key in ["smoke", "diamonds", "goldmine"]:
		var addr: String = _hex(contracts.get(key + "_erc20", ""))
		if addr == "":
			continue
		var raw := str(JavaScriptBridge.eval(
			"window.LilBluntWeb3.balanceOf('%s','%s')" % [_hex(addr), _hex(owner)], true))
		token_balances[key] = raw.to_float() if raw.is_valid_float() else 0.0
	balances_refreshed.emit()

## Public re-check: refresh balances for the connected wallet and return when
## populated. Call (awaited) before a run so perks reflect latest holdings.
func refresh_balances() -> void:
	await _refresh_token_balances()

func holds(token: String) -> bool:
	return token_balances.get(token, 0.0) > 0.0

# ---- On-chain badge (Movie Layer) --------------------------------------

## Fire the mint tx for the SmokeRing Survivor badge. Returns immediately;
## the wallet handles confirmation. Inert (returns false) until the badge
## contract address is set in config.json.
func mint_survivor_badge() -> bool:
	var contract: String = _hex(config.get("contracts", {}).get("survivor_badge_erc721", ""))
	if not is_web3_available() or wallet_address == "" or contract == "":
		return false
	JavaScriptBridge.eval("window.LilBluntWeb3.mintBadge('%s');" % _hex(contract), true)
	track("badge_mint_initiated")
	return true

func badge_explorer_url() -> String:
	var base: String = config.get("explorer_base_url", "")
	var contract: String = config.get("contracts", {}).get("survivor_badge_erc721", "")
	if base == "" or contract == "":
		return ""
	return "%s/token/%s" % [base, contract]

# ---- Backend: leaderboard / oracle / lore / analytics (Video Game Layer)

## POST/GET the backend proxy. Returns parsed JSON (Dictionary/Array) or an
## empty result on any failure — callers must handle empties. The proxy holds
## the Mistral key; the client never sees it.
func _backend(method: String, path: String, body: Dictionary, on_done: Callable) -> void:
	if not has_backend():
		on_done.call({})
		return
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_r, code, _h, data):
		var out: Variant = {}
		if code >= 200 and code < 300:
			var parsed: Variant = JSON.parse_string(data.get_string_from_utf8())
			if typeof(parsed) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				out = parsed
		if on_done.is_valid():
			on_done.call(out)
		http.queue_free())
	var url: String = config["backend_base_url"].rstrip("/") + path
	var headers := ["Content-Type: application/json"]
	var err := http.request(url, headers,
		HTTPClient.METHOD_POST if method == "POST" else HTTPClient.METHOD_GET,
		JSON.stringify(body) if method == "POST" else "")
	if err != OK:
		if on_done.is_valid():
			on_done.call({})
		http.queue_free()

func ask_oracle(question: String, on_answer: Callable) -> void:
	_backend("POST", "/oracle", {"question": question, "wallet_address": wallet_address}, on_answer)

func ask_companion(question: String, state: Dictionary, on_answer: Callable) -> void:
	_backend("POST", "/companion", {"question": question, "state": state}, on_answer)

func submit_score(score: int, level: int, on_done: Callable) -> void:
	_backend("POST", "/score", {
		"score": score, "level": level, "wallet_address": wallet_address}, on_done)

func get_leaderboard(on_list: Callable) -> void:
	# Offline mode: serve the last good board from local cache; online fetches
	# refresh that cache so the next outage still shows real standings.
	if has_backend() and _health_checked_once and not backend_online:
		on_list.call(_read_leaderboard_cache())
		return
	_backend("GET", "/leaderboard", {}, func(res: Variant) -> void:
		if typeof(res) == TYPE_ARRAY and not (res as Array).is_empty():
			var w := FileAccess.open(LEADERBOARD_CACHE_PATH, FileAccess.WRITE)
			if w:
				w.store_string(JSON.stringify(res))
		on_list.call(res))

func _read_leaderboard_cache() -> Array:
	if not FileAccess.file_exists(LEADERBOARD_CACHE_PATH):
		return []
	var f := FileAccess.open(LEADERBOARD_CACHE_PATH, FileAccess.READ)
	if f == null:
		return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return (parsed as Array) if typeof(parsed) == TYPE_ARRAY else []

func submit_lore(text: String, on_done: Callable) -> void:
	_backend("POST", "/lore", {"text": text.substr(0, 200), "wallet_address": wallet_address}, on_done)

## Fire-and-forget anonymous funnel analytics (which buttons get clicked).
## Offline: queued to user://analytics_queue.json, flushed on reconnect.
func track(event: String) -> void:
	Analytics.capture("ui_" + event)
	if not has_backend():
		return
	if _health_checked_once and not backend_online:
		_queue_analytics("/track", {"event": event})
		return
	_backend("POST", "/track", {"event": event}, func(_x): pass)


const PLAYER_ID_PATH := "user://player_id.txt"
var _player_id: String = ""

## Persistent random player id (created on first call).
func player_id() -> String:
	if _player_id != "":
		return _player_id
	if FileAccess.file_exists(PLAYER_ID_PATH):
		var f := FileAccess.open(PLAYER_ID_PATH, FileAccess.READ)
		if f:
			_player_id = f.get_as_text().strip_edges()
	if _player_id == "":
		var crypto := Crypto.new()
		_player_id = crypto.generate_random_bytes(16).hex_encode()
		var w := FileAccess.open(PLAYER_ID_PATH, FileAccess.WRITE)
		if w:
			w.store_string(_player_id)
	return _player_id

## TASK 1: opt-in email signup (consent is explicit; validated server-side too).
func signup_email(email: String, consent: bool, name: String, on_done: Callable) -> void:
	_backend("POST", "/email/signup", {
		"player_id": player_id(),
		"email": email.strip_edges().substr(0, 254),
		"consent": consent,
		"name": name.substr(0, 40),
		"wallet_address": wallet_address,
	}, on_done)

## TASK 5: invite a friend by email (referral engine).
func invite_friend(friend_email: String, on_done: Callable) -> void:
	_backend("POST", "/referral", {
		"player_id": player_id(),
		"friend_email": friend_email.strip_edges().substr(0, 254),
		"player_name": short_address() if wallet_address != "" else "a Smoke Realm player",
	}, on_done)

## Game events that power the weekly digest + milestone emails
## (play_start / death {boss} / boss_defeat {boss, score, first_time} /
## wallet_connect). Fire-and-forget; no-ops without a backend.
func report_event(event: String, data: Dictionary = {}) -> void:
	Analytics.capture(event, data)
	if not has_backend():
		return
	var body := {"player_id": player_id(), "event": event}
	body.merge(data)
	if _health_checked_once and not backend_online:
		_queue_analytics("/events", body)
		return
	_backend("POST", "/events", body, func(_x): pass)


func report_metric(event_type: String, event_data: Dictionary = {}) -> void:
	Analytics.capture(event_type, event_data)
	if not has_backend():
		return
	var body := {"player_id": player_id(), "event_type": event_type, "event_data": event_data}
	if _health_checked_once and not backend_online:
		_queue_analytics("/event", body)
		return
	_backend("POST", "/event", body, func(_x): pass)

## Death heatmap + pacing stats for DifficultyManager.
func get_player_analytics(on_done: Callable) -> void:
	_backend("GET", "/player-analytics?player_id=" + player_id().uri_encode(), {}, on_done)

## One fresh community-lore snippet for a broken secret wall.
func get_community_lore(on_done: Callable) -> void:
	_backend("GET", "/community-lore", {}, on_done)

## Weekly top-10 silhouettes for the Hall of Blaze easter room.
func get_hall_of_blaze(on_done: Callable) -> void:
	_backend("GET", "/hall-of-blaze", {}, on_done)
