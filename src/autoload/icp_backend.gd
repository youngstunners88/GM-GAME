extends Node

signal leaderboard_ready(entries: Array, source: String)
## Emitted after a price fetch resolves, whatever the source. `source` is
## "icp" | "worker" | "offline" so the HUD can show provenance honestly.
signal prices_ready(prices: Dictionary, source: String)

## Populated from config.json → icp.leaderboard_canister_id.
var canister_id: String = ""
var price_feed_canister_id: String = ""
## nft_ledger canister (NFT issuance + on-chain date/time). config.json -> icp.nft_canister_id. Empty = inert.
var nft_canister_id: String = ""
var gateway: String = "icp0.io"
## "https" on mainnet, "http" against a local replica.
var scheme: String = "https"
## 0 = default port for the scheme. A local replica listens on 4943.
var port: int = 0
## false = https://<id>.icp0.io (mainnet). true = <gateway>/path?canisterId=<id>
## (local replica, and anywhere wildcard DNS for *.localhost is unavailable).
var path_style: bool = false
var icp_online: bool = true

const REQUEST_TIMEOUT := 6.0

func _ready() -> void:
	_load_config()

func _load_config() -> void:
	if not FileAccess.file_exists("res://config.json"):
		return
	var f := FileAccess.open("res://config.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var icp: Variant = (parsed as Dictionary).get("icp", {})
	if typeof(icp) != TYPE_DICTIONARY:
		return
	var cfg: Dictionary = icp
	canister_id = str(cfg.get("leaderboard_canister_id", ""))
	price_feed_canister_id = str(cfg.get("price_feed_canister_id", ""))
	nft_canister_id = str(cfg.get("nft_canister_id", ""))
	gateway = str(cfg.get("gateway", "icp0.io"))
	# Only http/https are permitted. config.json is shipped in the export, so a
	# tampered file must not be able to point the client at an arbitrary scheme.
	var want_scheme := str(cfg.get("scheme", "https"))
	scheme = want_scheme if want_scheme in ["http", "https"] else "https"
	port = int(cfg.get("port", 0))
	path_style = bool(cfg.get("path_style", false))

## True only when a canister id is actually configured. Mirrors
## Web3Bridge.has_backend() so callers can branch the same way.
func has_canister() -> bool:
	return canister_id.strip_edges() != "" and _is_valid_canister_id(canister_id)

## Canister IDs are base32-with-dashes (e.g. "ryjl3-tyaaa-aaaaa-aaaba-cai").
## Validating before interpolating into a URL keeps a malformed/hostile config
## value from building a request to somewhere else entirely.
func _is_valid_canister_id(id: String) -> bool:
	var stripped := id.strip_edges()
	if stripped.length() < 10 or stripped.length() > 63:
		return false
	for c in stripped:
		if not ((c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "-"):
			return false
	return true

func base_url() -> String:
	return canister_url(canister_id)

func canister_url(id: String) -> String:
	return endpoint(id, "", {})

func endpoint(id: String, path: String, query: Dictionary = {}) -> String:
	var params := query.duplicate()
	var host := ""
	if path_style:
		host = gateway
		params["canisterId"] = id
	else:
		host = "%s.%s" % [id, gateway]
	var authority := "%s://%s" % [scheme, host]
	if port > 0:
		authority += ":%d" % port
	var url := authority + path
	if params.is_empty():
		return url
	var parts: PackedStringArray = []
	for k in params.keys():
		parts.append("%s=%s" % [
			String(k).uri_encode(), String(str(params[k])).uri_encode()])
	return url + "?" + "&".join(parts)

## True only when the nft_ledger canister id is configured and well-formed (NftIssuer then POSTs /issue).
func has_nft_ledger() -> bool:
	return _is_valid_canister_id(nft_canister_id)

func has_price_feed() -> bool:
	return _is_valid_canister_id(price_feed_canister_id)

func fetch_prices() -> void:
	if not has_price_feed() or not icp_online or GameManager.offline_mode:
		_fallback_prices()
		return

	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)
	http.request_completed.connect(
		func(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			http.queue_free()
			if code != 200:
				icp_online = false
				_fallback_prices()
				return
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			if typeof(parsed) != TYPE_DICTIONARY:
				icp_online = false
				_fallback_prices()
				return
			var prices: Variant = (parsed as Dictionary).get("prices", {})
			if typeof(prices) != TYPE_DICTIONARY:
				icp_online = false
				_fallback_prices()
				return
			_publish_prices(prices, "icp")
	)
	if http.request(endpoint(price_feed_canister_id, "/prices")) != OK:
		http.queue_free()
		icp_online = false
		_fallback_prices()

## Push into GameManager's crypto_state so every listener updates by signal
## rather than polling this node (systems architecture §3.3).
func _publish_prices(prices: Dictionary, source: String) -> void:
	for symbol in prices.keys():
		GameManager.set_crypto_price(str(symbol).to_lower(), float(prices[symbol]))
	prices_ready.emit(prices, source)

func _fallback_prices() -> void:
	var cached := {
		"eth": GameManager.get_crypto("eth_price"),
		"btc": GameManager.get_crypto("btc_price"),
		"titanx": GameManager.get_crypto("titanx_price"),
	}
	prices_ready.emit(cached, "offline")

## Fetch the top scores. `level` 0 means "all levels".
## Always calls back — with ICP data, Worker data, or an empty list.
func fetch_leaderboard(level: int = 0, limit: int = 25) -> void:
	if not has_canister() or not icp_online or GameManager.offline_mode:
		_fallback_leaderboard(level, limit)
		return

	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)
	var url := endpoint(canister_id, "/top", {"level": level, "limit": limit})
	http.request_completed.connect(
		func(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			http.queue_free()
			if code != 200:
				icp_online = false
				_fallback_leaderboard(level, limit)
				return
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			if typeof(parsed) != TYPE_DICTIONARY:
				icp_online = false
				_fallback_leaderboard(level, limit)
				return
			var entries: Variant = (parsed as Dictionary).get("entries", [])
			leaderboard_ready.emit(
				entries if typeof(entries) == TYPE_ARRAY else [], "icp")
	)
	var err := http.request(url)
	if err != OK:
		http.queue_free()
		icp_online = false
		_fallback_leaderboard(level, limit)

func _fallback_leaderboard(_level: int, _limit: int) -> void:
	if not Web3Bridge.has_backend():
		leaderboard_ready.emit([], "offline")
		return
	# Web3Bridge.get_leaderboard already handles its own offline cache, so this
	# path stays useful even with no network at all.
	Web3Bridge.get_leaderboard(func(entries: Array) -> void:
		leaderboard_ready.emit(entries, "worker"))

## Liveness probe for the canister. Used by docs/tools and the settings screen;
## deliberately not called on the hot path.
func check_health(on_done: Callable) -> void:
	if not has_canister():
		on_done.call(false, "no canister configured")
		return
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)
	http.request_completed.connect(
		func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
			http.queue_free()
			on_done.call(code == 200, body.get_string_from_utf8())
	)
	if http.request(endpoint(canister_id, "/health")) != OK:
		http.queue_free()
		on_done.call(false, "request failed")

func submit_score(score: int, level: int, on_done: Callable) -> void:
	Web3Bridge.submit_score(score, level, on_done)

## True once scores are actually going on-chain. Anything user-facing that
## claims "verified on ICP" must check this first rather than assuming.
func writes_are_onchain() -> bool:
	return false
