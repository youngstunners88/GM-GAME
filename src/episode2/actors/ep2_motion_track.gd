class_name Ep2MotionTrack
extends RefCounted
## Smooth keyed motion: keys are [time, value] in order, value a Vector3 or float. Eases through moving keys and stops dead on a
## repeated value, so a planted foot or a gripping hand does not drift.


static func at(keys: Array, t: float) -> Variant:
	if t <= float(keys[0][0]): return keys[0][1]
	var last: int = keys.size() - 1
	if t >= float(keys[last][0]): return keys[last][1]
	var i: int = 0
	while t > float(keys[i + 1][0]): i += 1
	var h: float = float(keys[i + 1][0]) - float(keys[i][0])
	var k: float = (t - float(keys[i][0])) / h
	var a: Variant = keys[i][1]
	var b: Variant = keys[i + 1][1]
	if a == b: return a
	var k2: float = k * k
	var k3: float = k2 * k
	return a * (2.0 * k3 - 3.0 * k2 + 1.0) + _slope(keys, i) * h * (k3 - 2.0 * k2 + k) \
		+ b * (-2.0 * k3 + 3.0 * k2) + _slope(keys, i + 1) * h * (k3 - k2)


static func _slope(keys: Array, i: int) -> Variant:
	if i == 0 or i == keys.size() - 1 or keys[i][1] == keys[i - 1][1] or keys[i][1] == keys[i + 1][1]:
		return keys[i][1] * 0.0
	return (keys[i + 1][1] - keys[i - 1][1]) * (1.0 / (float(keys[i + 1][0]) - float(keys[i - 1][0])))
