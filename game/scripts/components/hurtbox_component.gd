class_name HurtboxComponent
extends Area2D

## Receives hits and forwards them to a HealthComponent.
## The health component can be assigned:
##   1. via `health_path` (NodePath export, resolved in _ready), or
##   2. directly in code (tests, runtime wiring).
## Note: typed Node exports can only reference descendants, so a sibling
## HealthComponent must be wired through the NodePath export instead.

signal hit_received(amount: float, source: Node)

@export var health_path: NodePath

## God-mode switch (TASKS.md T5.9): while true, take_hit is a no-op — no
## damage, no hit_received. Presentation (HUD) mirrors the flag.
@export var invulnerable: bool = false

var health_component: HealthComponent


func _ready() -> void:
	if health_component == null and not health_path.is_empty():
		health_component = get_node_or_null(health_path) as HealthComponent
	if health_component == null:
		push_warning("HurtboxComponent has no HealthComponent; hits will be ignored.")


func take_hit(amount: float, source: Node = null) -> void:
	if invulnerable:
		return
	hit_received.emit(amount, source)
	if health_component != null:
		health_component.apply_damage(amount)
