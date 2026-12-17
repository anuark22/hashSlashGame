class_name DamageNumber
extends Node2D

## Floating combat text for normal hits and golden/red CRITS.

@onready var label: Label = $Label

func setup(amount: float, is_crit: bool) -> void:
	label.text = "%d!" % int(round(amount)) if is_crit else str(int(round(amount)))
	label.modulate = Color(1.0, 0.85, 0.18) if is_crit else Color(1.0, 1.0, 1.0)
	if is_crit:
		scale = Vector2(1.3, 1.3)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 24.0, 0.55)
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
	tw.finished.connect(queue_free)
