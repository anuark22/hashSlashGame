class_name LootDrop
extends Area2D

## World pickup spawned by defeated enemies/bosses, using slot sprites and rarity glow.

const TEX_WEAPON := preload("res://assets/sprites/props/loot_weapon.png")
const TEX_WEAPON_RARE := preload("res://assets/sprites/props/weapon_hell_greatsword.png")
const TEX_ARMOR := preload("res://assets/sprites/props/loot_armor.png")
const TEX_ARMOR_RARE := preload("res://assets/sprites/props/relic_spectral_shield.png")
const TEX_ACCESSORY := preload("res://assets/sprites/props/loot_accessory.png")
const TEX_ACCESSORY_RARE := preload("res://assets/sprites/props/relic_cursed_crown.png")

@export var item_data: EquipmentData

@onready var glow_spr: Sprite2D = $Glow
@onready var item_spr: Sprite2D = $Sprite2D

var _bob_timer: float = 0.0
var _beam: Polygon2D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_visual()

func setup(data: EquipmentData) -> void:
	item_data = data
	if is_node_ready():
		_apply_visual()

func _apply_visual() -> void:
	if item_data == null:
		return
	var col := item_data.get_rarity_color()
	glow_spr.modulate = Color(col.r, col.g, col.b, 0.72 if item_data.rarity >= EquipmentData.Rarity.RARE else 0.58)
	var is_rare := item_data.rarity >= EquipmentData.Rarity.RARE
	match item_data.slot:
		EquipmentData.Slot.WEAPON:
			item_spr.texture = TEX_WEAPON_RARE if is_rare else TEX_WEAPON
		EquipmentData.Slot.ARMOR:
			item_spr.texture = TEX_ARMOR_RARE if is_rare else TEX_ARMOR
		EquipmentData.Slot.ACCESSORY:
			item_spr.texture = TEX_ACCESSORY_RARE if is_rare else TEX_ACCESSORY
	item_spr.scale = Vector2(0.55, 0.55) if is_rare else Vector2(0.75, 0.75)

	# Vertical rarity light beam for Rare / Epic / Legendary drops
	if is_rare and _beam == null:
		_beam = Polygon2D.new()
		_beam.z_index = -1
		var beam_h := 56.0 + float(item_data.rarity) * 18.0
		_beam.polygon = PackedVector2Array([
			Vector2(-7.0, 4.0), Vector2(7.0, 4.0),
			Vector2(14.0, -beam_h), Vector2(-14.0, -beam_h)
		])
		_beam.color = Color(col.r, col.g, col.b, 0.24)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_beam.material = mat
		add_child(_beam)

func _process(delta: float) -> void:
	_bob_timer += delta * 4.0
	item_spr.position.y = sin(_bob_timer) * 3.0
	glow_spr.scale = Vector2(0.28 + sin(_bob_timer * 1.3) * 0.03, 0.28 + sin(_bob_timer * 1.3) * 0.03)
	if _beam != null:
		_beam.color.a = 0.20 + sin(_bob_timer * 1.5) * 0.08

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and item_data != null:
		AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.08, -1.0)
		GameManager.try_equip_loot(item_data)
		queue_free()
