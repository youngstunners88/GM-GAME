extends Node

## Event names are whitelisted to this shape before they reach JS. See
## _capture_js() for why this matters.
const _SAFE_NAME := "^[a-z0-9_]+$"

var _enabled: bool = false
var _token: String = ""
var _host: String = "https://us.i.posthog.com"
var _loaded: bool = false
var _name_re: RegEx

func _ready() -> void:
	_name_re = RegEx.new()
	_name_re.compile(_SAFE_NAME)
	_load_config()
	if _enabled:
		_boot()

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
	var cfg: Dictionary = parsed
	var a: Dictionary = cfg.get("analytics", {})
	_token = str(a.get("posthog_token", ""))
	_host = str(a.get("posthog_host", _host))
	# Every condition must hold: switched on, a token present, and actually on
	# the web export (JavaScriptBridge only exists there).
	_enabled = bool(a.get("enabled", false)) and _token != "" and OS.has_feature("web")

func _boot() -> void:
	if _loaded:
		return
	# Fixed template with only the two config values interpolated, both of
	# which are validated below. No event data flows through this string.
	if not _looks_like_token(_token) or not _looks_like_host(_host):
		push_warning("Analytics: token or host failed validation — disabled.")
		_enabled = false
		return
	var js := """
	(function(){
	  if (window.__lbPH) return;
	  window.__lbPH = {ready:false, q:[]};
	  var s = document.createElement('script');
	  s.src = '%s/static/array.js';
	  s.async = true;
	  s.onload = function(){
	    try {
	      window.posthog.init('%s', {
	        api_host: '%s',
	        person_profiles: 'identified_only',
	        autocapture: false,
	        capture_pageview: false,
	        disable_session_recording: true
	      });
	      window.__lbPH.ready = true;
	      var q = window.__lbPH.q; window.__lbPH.q = [];
	      for (var i=0;i<q.length;i++) { try { window.posthog.capture(q[i].e, q[i].p); } catch(_){} }
	    } catch(_){}
	  };
	  s.onerror = function(){ window.__lbPH.blocked = true; };
	  document.head.appendChild(s);
	  window.__lbCapture = function(name, props){
	    try {
	      if (window.__lbPH.blocked) return;
	      if (window.__lbPH.ready && window.posthog) window.posthog.capture(name, props);
	      else if (window.__lbPH.q.length < 100) window.__lbPH.q.push({e:name, p:props});
	    } catch(_){}
	  };
	})();
	""" % [_js_config(_host), _js_config(_token), _js_config(_host)]
	JavaScriptBridge.eval(js, true)
	_loaded = true

## `phc_` + base64url-ish body. Anything else is not a PostHog project key and
## must not be pasted into a <script> context.
func _looks_like_token(t: String) -> bool:
	var re := RegEx.new()
	re.compile("^phc_[A-Za-z0-9]{20,80}$")
	return re.search(t) != null

func _looks_like_host(h: String) -> bool:
	var re := RegEx.new()
	re.compile("^https://[A-Za-z0-9.-]+$")
	return re.search(h) != null


const _DENY_KEYS := [
	"wallet", "wallet_address", "address", "email", "name", "username",
	"player_name", "signature", "private_key", "seed", "ip",
]

func _strip_identifiers(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d.keys():
		var key := str(k)
		if key.to_lower() in _DENY_KEYS:
			continue
		var v: Variant = d[k]
		out[key] = _strip_identifiers(v) if typeof(v) == TYPE_DICTIONARY else v
	return out

func _analytics_id() -> String:
	var raw := "lil-blunt-posthog-v1|" + Web3Bridge.player_id()
	return raw.sha256_text().substr(0, 32)


## Whitelist an identifier to [a-z0-9_]. Cannot contain a quote, backslash,
## semicolon, angle bracket, or whitespace, so it is safe inside '...'.
func _js_ident(name: String) -> String:
	return name if _name_re.search(name) != null else ""

func _js_json(d: Dictionary) -> String:
	var out := JSON.stringify(d)
	return out.replace(String.chr(0x2028), "").replace(String.chr(0x2029), "")

func _js_config(v: String) -> String:
	if _looks_like_token(v) or _looks_like_host(v):
		return v
	return ""

func capture(event_name: String, props: Dictionary = {}) -> void:
	if not _enabled or not _loaded:
		return
	if _name_re.search(event_name) == null:
		return
	var payload := _strip_identifiers(props.duplicate(true))
	# Pseudonymous only — see the privacy note at the top of this file.
	payload["distinct_id"] = _analytics_id()
	JavaScriptBridge.eval(
		"window.__lbCapture && window.__lbCapture('%s', %s);"
		% [_js_ident(event_name), _js_json(payload)], true)
