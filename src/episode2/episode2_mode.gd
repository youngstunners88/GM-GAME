class_name Episode2Mode
extends RefCounted

enum Mode { RUNNER, HIDEOUT, FPS }


static func label(m: int) -> String:
	return Mode.keys()[clampi(m, 0, Mode.size() - 1)]


## Cart health (rail ends, boulders, arrows, pits) only exists in the runner.
static func has_cart_damage(m: int) -> bool:
	return m == Mode.RUNNER


static func is_first_person(m: int) -> bool:
	return m == Mode.FPS


## Mouse look drives the view on foot; in the runner the mouse AIMS the revolver instead.
static func mouse_looks(m: int) -> bool:
	return m != Mode.RUNNER


static func camera_style(m: int) -> String:
	match m:
		Mode.FPS:
			return "first_person"
		Mode.HIDEOUT:
			return "third_person"
		_:
			return "chase"


static func control_hint(m: int) -> String:
	match m:
		Mode.FPS:
			return "WASD / ARROWS move   MOUSE look   LMB fire   RMB aim   R reload   SPACE jump   SHIFT run   ESC menu"
		Mode.HIDEOUT:
			return "WASD / ARROWS move   MOUSE look (click to lock)   SPACE jump   SHIFT run   ESC menu"
		_:
			return "MOUSE aim   LMB fire   R reload   X / RMB axe   A / D hop carts   SPACE jump / grab zipline   S duck"
