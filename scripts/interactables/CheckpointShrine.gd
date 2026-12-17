class_name CheckpointShrine
extends Area2D

## Sanctuary Checkpoint Shrine: heals hero and auto-saves run progress.

signal checkpoint_reached()

@onready var orb: Polygon2D = $Orb

var _used: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	orb.rotation += (1.2 if not _used else 3.0) * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is BaseHero:
		var hero := body as BaseHero
		hero.health_component.heal(hero.health_component.max_hp * 0.45)
		var scene_path := get_tree().current_scene.scene_file_path
		if not scene_path.is_empty():
			GameManager.save_checkpoint(scene_path, global_position)
		if not _used:
			_used = true
			orb.color = Color(0.35, 0.95, 0.65, 1.0)
			GameManager.loot_notification.emit(tr("UI_CHECKPOINT_SAVED"))
			checkpoint_reached.emit()
