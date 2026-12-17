class_name ObjectPool
extends Node

## Lightweight Object Pool for high-frequency nodes (Projectiles, VFX, DamageNumbers)
## to keep mobile frame times stable at 60-120 FPS (e.g. Poco X6 Pro).

@export var pooled_scene: PackedScene
@export var initial_size: int = 24

var _available: Array[Node] = []

func _ready() -> void:
	if pooled_scene:
		prewarm(initial_size)

func prewarm(count: int) -> void:
	for i in range(count):
		var inst := pooled_scene.instantiate()
		inst.set_process(false)
		inst.set_physics_process(false)
		if inst is CanvasItem:
			(inst as CanvasItem).visible = false
		add_child(inst)
		_available.append(inst)

func acquire() -> Node:
	var inst: Node = null
	if _available.is_empty():
		inst = pooled_scene.instantiate()
		add_child(inst)
	else:
		inst = _available.pop_back()
	inst.set_process(true)
	inst.set_physics_process(true)
	if inst is CanvasItem:
		(inst as CanvasItem).visible = true
	return inst

func release(inst: Node) -> void:
	if inst == null:
		return
	inst.set_process(false)
	inst.set_physics_process(false)
	if inst is CanvasItem:
		(inst as CanvasItem).visible = false
	if not _available.has(inst):
		_available.append(inst)
