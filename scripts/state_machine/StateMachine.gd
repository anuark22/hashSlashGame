class_name StateMachine
extends Node

## Generic Finite State Machine for Heroes, Enemies, and Bosses.

signal state_changed(from_state: String, to_state: String)

@export var initial_state: State
var current_state: State

func _ready() -> void:
	for child in get_children():
		if child is State:
			child.state_machine = self
	if initial_state:
		current_state = initial_state
		current_state.enter()

func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)

func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)

func transition_to(target_state_name: String, msg: Dictionary = {}) -> void:
	if not has_node(target_state_name):
		return
	var next_state := get_node(target_state_name) as State
	if next_state == null or next_state == current_state:
		return
	var prev_name: String = str(current_state.name) if current_state else ""
	if current_state:
		current_state.exit()
	current_state = next_state
	current_state.enter(msg)
	state_changed.emit(prev_name, next_state.name)
