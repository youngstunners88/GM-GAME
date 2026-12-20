class_name Ep2Pendulum
extends Node3D

@export var period: float = 1.38
@export var amplitude: float = 0.07          # radians (~4 degrees)
var _t: float = 0.0


func _ready() -> void:
	_t = fposmod(position.x * 0.37 + position.z * 0.11, period)    # two clocks in town do not beat in step


func _process(delta: float) -> void:
	_t += delta
	rotation.z = sin(_t * TAU / period) * amplitude
