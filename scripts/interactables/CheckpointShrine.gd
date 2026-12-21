class_name CheckpointShrine
extends Area2D

## Sanctuary Checkpoint Shrine: heals hero and auto-saves run progress.

signal checkpoint_reached()

@onready var glow: PointLight2D = $Glow

var _used: bool = false
var _pulse_t: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_pulse_t += delta * (2.6 if not _used else 4.2)
	if glow != null:
		glow.energy = (0.72 if not _used else 1.05) + sin(_pulse_t) * 0.18

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is BaseHero:
		var hero := body as BaseHero
		hero.health_component.heal(hero.health_component.max_hp * 0.45)
		var scene_path := get_tree().current_scene.scene_file_path
		if not scene_path.is_empty():
			GameManager.save_checkpoint(scene_path, global_position)
		if not _used:
			_used = true
			AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.04, 1.2)
			if glow != null:
				glow.color = Color(0.28, 1.0, 0.62, 1.0)
			GameManager.loot_notification.emit(tr("UI_CHECKPOINT_SAVED"))
			checkpoint_reached.emit()
