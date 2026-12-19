class_name TorchProp
extends Node2D

## Medieval torch prop with flickering 2D PointLight2D.

@onready var light: PointLight2D = $PointLight2D
@onready var flame: CanvasItem = $Flame

var _t: float = 0.0

func _ready() -> void:
	_t = randf() * 10.0

func _process(delta: float) -> void:
	_t += delta * 9.0
	var flicker := 0.88 + sin(_t) * 0.08 + cos(_t * 1.7) * 0.05
	light.energy = flicker
