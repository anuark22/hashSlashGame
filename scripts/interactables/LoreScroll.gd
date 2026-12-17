class_name LoreScroll
extends Area2D

## Collectible lore scroll hidden behind secret walls.

signal collected()

@export var soul_reward: int = 35

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameManager.add_souls(soul_reward)
		collected.emit()
		queue_free()
