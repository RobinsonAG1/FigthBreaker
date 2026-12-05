class_name FighterState
extends Node

## Base class for every child node of FighterStateMachine. States never change
## themselves directly: they request a transition, which is applied once at the
## end of the tick by FighterStateMachine.

var fighter: Fighter = null

func setup(owner_fighter: Fighter) -> void:
	fighter = owner_fighter

func get_state_id() -> int:
	return -1

func enter(_payload: Dictionary) -> void:
	pass

func tick(_input: InputBuffer) -> void:
	pass

func exit() -> void:
	pass

## Called by Fighter after the integration step detects a landing. It is also
## called on the launch tick? No: only when the feet reach the floor.
func on_landed() -> void:
	pass

func allows_facing_turn() -> bool:
	return false

func allows_guard() -> bool:
	return false

func display_name() -> String:
	return FighterStateId.get_name_for(get_state_id())
