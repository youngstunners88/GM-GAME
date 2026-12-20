class_name SaveSafe
extends RefCounted

## Untrusted value -> int. Non-finite floats also fall back to `default`.
static func to_int(v: Variant, default: int = 0) -> int:
	match typeof(v):
		TYPE_INT, TYPE_BOOL, TYPE_STRING:
			return int(v)
		TYPE_FLOAT:
			return int(v) if is_finite(v) else default
	return default

## Untrusted value -> float. Non-finite values fall back to `default`.
static func to_float(v: Variant, default: float = 0.0) -> float:
	match typeof(v):
		TYPE_INT, TYPE_BOOL, TYPE_STRING:
			return float(v)
		TYPE_FLOAT:
			return float(v) if is_finite(v) else default
	return default

## Untrusted value -> Dictionary (empty when it is anything else).
static func to_dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}

## Untrusted value -> String (empty unless it really is a String).
static func to_str(v: Variant) -> String:
	return v if typeof(v) == TYPE_STRING else ""
