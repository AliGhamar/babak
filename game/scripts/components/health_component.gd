class_name HealthComponent
extends Node

## Clay-jug hearts. A hit cracks the jug; some items will repair it, some spill it.
## Emits decoupled signals; presentation (HUD, jugs, effects) listens, never computes.

signal damaged(amount: float, current: float)
signal healed(amount: float, current: float)
signal died
signal max_health_changed(new_max: float)

@export var max_health: float = 4.0

var health: float = -1.0  # sentinel: uninitialized until _ready


func _ready() -> void:
	if health < 0.0:
		health = max_health


func apply_damage(amount: float) -> void:
	if health <= 0.0:
		return
	if amount <= 0.0:
		push_warning("HealthComponent.apply_damage called with non-positive amount: %f" % amount)
		return
	health = maxf(health - amount, 0.0)
	damaged.emit(amount, health)
	if health <= 0.0:
		died.emit()


func heal(amount: float) -> void:
	if amount <= 0.0:
		push_warning("HealthComponent.heal called with non-positive amount: %f" % amount)
		return
	if health <= 0.0:
		return  # dead is dead; revive logic belongs to patrons/items
	var before := health
	health = minf(health + amount, max_health)
	if health > before:
		healed.emit(health - before, health)


func repair_full() -> void:
	var before := health
	health = max_health
	if health > before:
		healed.emit(health - before, health)


func set_max_health(new_max: float, heal_to_full: bool = true) -> void:
	max_health = maxf(new_max, 1.0)
	if heal_to_full:
		health = max_health
	max_health_changed.emit(max_health)


func is_dead() -> bool:
	return health <= 0.0
