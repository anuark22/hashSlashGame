class_name PortalGate
extends Area2D

## Activated when a map's Boss is defeated; teleports player to the next map.

@export_file("*.tscn") var target_scene: String = ""

@onready var glow_poly: CanvasItem = $Polygon2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D

var is_active: bool = false
var _pulse_t: float = 0.0
var _transitioning: bool = false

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
	if is_active and not _transitioning and body.is_in_group("player") and not target_scene.is_empty():
		_transitioning = true
		AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.04, 1.0)
		var layer := CanvasLayer.new()
		layer.layer = 100
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.color = Color(0.03, 0.02, 0.04, 0.0)
		layer.add_child(rect)
		get_tree().root.add_child(layer)
		var tw := rect.create_tween()
		tw.tween_property(rect, "color:a", 1.0, 0.42)
		tw.chain().tween_callback(func():
			get_tree().change_scene_to_file(target_scene)
			var tw2 := rect.create_tween()
			tw2.tween_property(rect, "color:a", 0.0, 0.42)
			tw2.chain().tween_callback(layer.queue_free)
		)
