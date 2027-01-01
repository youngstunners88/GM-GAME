extends RefCounted

const JAM_PRICE := 1.0 / 888.0
const BATH_PRICE := 1.0 / 88.0
const ENTER := 3.5
const EXIT := 4.5

var committed := false

# One instance per confirmed service. Lock before the purse emits its synchronous signal.
func charge(purse: Object, amount: float, available: bool) -> bool:
	if committed or not available or not is_finite(amount) or amount <= 0.0 or purse.purse_btc_balance() < amount:
		return false
	committed = true
	if not purse.purse_spend_btc(amount):
		committed = false
		return false
	if not purse.save_session():
		purse.purse_add_btc(amount)
		committed = false
		return false
	return true

static func audible(listener: Vector3, a: Vector3, b: Vector3, walls: Array, active: bool) -> bool:
	var reach := EXIT if active else ENTER
	if listener.distance_to(a) > reach or listener.distance_to(b) > reach:
		return false
	var p := Vector2(listener.x, listener.z)
	for wall in walls:
		for q in [Vector2(a.x, a.z), Vector2(b.x, b.z)]:
			if Geometry2D.segment_intersects_segment(p, q, wall[0], wall[1]) != null:
				return false
	return true
