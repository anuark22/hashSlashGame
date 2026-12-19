class_name PortalGate
extends Area2D

## Activated when a map's Boss is defeated; teleports player to the next map.

@export_file("*.tscn") var target_scene: String = ""

@onready var glow_poly: CanvasItem = $Polygon2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D

var is_active: bool = false
var _pulse_t: float = 0.0

func _ready() -> void:
	visible = false
	col_shape.disabled = true
	body_entered.connect(_on_body_entered)

func activate() -> void:
	is_active = true
	visible = true
	col_shape.set_deferred("disabled", false)

func _process(delta: float) -> void:
	if is_active:
		_pulse_t += delta * 4.0
		var p := 0.92 + sin(_pulse_t) * 0.08
		glow_poly.modulate = Color(p + 0.15, p + 0.08, 1.18, 1.0)

func _on_body_entered(body: Node2D) -> void:
	if is_active and body.is_in_group("player") and not target_scene.is_empty():
		get_tree().change_scene_to_file(target_scene)
