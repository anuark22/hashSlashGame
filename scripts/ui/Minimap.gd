class_name Minimap
extends PanelContainer

## Live level radar showing the player's position, enemies, Checkpoint,
## Secret Chamber, and Boss across the map.

@export var map_min: Vector2 = Vector2(-500, -420)
@export var map_max: Vector2 = Vector2(4500, 420)

@onready var canvas: Control = $Canvas

var _hero: Node2D = null
var _route_points: Array[Vector2] = []

func _ready() -> void:
	canvas.draw.connect(_on_canvas_draw)

func bind_hero(hero: Node2D) -> void:
	_hero = hero

func set_route(points: Array[Vector2], bounds_min: Vector2, bounds_max: Vector2) -> void:
	_route_points = points.duplicate()
	map_min = bounds_min
	map_max = bounds_max
	if canvas != null:
		canvas.queue_redraw()

func _process(_delta: float) -> void:
	canvas.queue_redraw()

func _world_to_map(pos: Vector2) -> Vector2:
	var nx := clampf((pos.x - map_min.x) / maxf(map_max.x - map_min.x, 1.0), 0.0, 1.0)
	var ny := clampf((pos.y - map_min.y) / maxf(map_max.y - map_min.y, 1.0), 0.0, 1.0)
	return Vector2(nx * canvas.size.x, ny * canvas.size.y)

func _on_canvas_draw() -> void:
	var root := get_tree().current_scene
	if root == null:
		return

	# Winding trajectory line
	if _route_points.size() >= 2:
		var mapped := PackedVector2Array()
		for p in _route_points:
			mapped.append(_world_to_map(p))
		canvas.draw_polyline(mapped, Color(0.55, 0.48, 0.36, 0.85), 3.0, true)
		canvas.draw_polyline(mapped, Color(0.82, 0.72, 0.52, 0.55), 1.4, true)

	# Enemies
	for node in root.get_children():
		if node is BaseEnemy:
			var p := _world_to_map(node.global_position)
			var is_boss := (node as BaseEnemy).is_boss_enemy
			canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5) if is_boss else Vector2(2.5, 2.5)), Color(1.0, 0.2, 0.2) if is_boss else Color(0.9, 0.45, 0.25))
		elif node.name.begins_with("Checkpoint"):
			canvas.draw_circle(_world_to_map(node.global_position), 2.5, Color(0.35, 0.95, 0.75))
		elif node.name.begins_with("LoreScroll"):
			canvas.draw_circle(_world_to_map(node.global_position), 2.0, Color(0.95, 0.85, 0.35))

	# Player
	if _hero != null:
		var hp := _world_to_map(_hero.global_position)
		canvas.draw_circle(hp, 3.0, Color(1.0, 1.0, 1.0))
		canvas.draw_circle(hp, 1.8, Color(0.3, 0.85, 1.0))
