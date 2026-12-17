class_name LootDrop
extends Area2D

## World pickup spawned by defeated enemies/bosses, colored by rarity.

@export var item_data: EquipmentData

@onready var orb_poly: Polygon2D = $Polygon2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if item_data:
		orb_poly.color = item_data.get_rarity_color()

func setup(data: EquipmentData) -> void:
	item_data = data
	if orb_poly and item_data:
		orb_poly.color = item_data.get_rarity_color()

func _process(delta: float) -> void:
	orb_poly.rotation += 2.2 * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and item_data != null:
		GameManager.try_equip_loot(item_data)
		queue_free()
