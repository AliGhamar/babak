class_name SparkProjectile
extends Area2D

## A forge spark struck by a ForgeAnvil (GAME_DESIGN.md §2 floor 2). A
## NEUTRAL hazard: masks world (1) + player (2) + enemies (4), so sparks
## fizz out against walls and burn taxman and taxpayer alike. Mirrors
## FormProjectile's headless-safe pattern: deterministic `step()` math,
## `_consumed` guard, deferred `monitoring` shutdown.
##
## Layer 0: nothing needs to detect a spark; the spark detects everyone.

signal expired
signal hit_target(target: Node)
signal crumpled

@export var speed: float = 190.0
@export var damage: float = 1.0
@export var max_range: float = 130.0

var direction: Vector2 = Vector2.RIGHT

var _traveled: float = 0.0
var _consumed := false


func setup(dir: Vector2, p_damage: float = -1.0, p_speed: float = -1.0,
                p_range: float = -1.0) -> void:
        direction = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
        if p_damage >= 0.0:
                damage = p_damage
        if p_speed >= 0.0:
                speed = p_speed
        if p_range >= 0.0:
                max_range = p_range
        rotation = direction.angle()


## Advances the spark by one physics tick. Returns false when expired.
func step(delta: float) -> bool:
        var dist := speed * delta
        position += direction * dist
        _traveled += dist
        if _traveled >= max_range:
                expired.emit()
                return false
        return true


func _ready() -> void:
        add_to_group("sparks")
        area_entered.connect(_on_area_entered)
        body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
        if not step(delta):
                _retire()


func _on_area_entered(area: Area2D) -> void:
        if _consumed or not (area is HurtboxComponent):
                return
        _consumed = true
        area.take_hit(damage, self)
        hit_target.emit(area)
        _retire()


## Iron does not pass through walls or closed doors. Enemy/player BODIES
## are deliberately ignored here — their HurtboxComponents (also on the
## masked layers) are what take the hit, so the hurtbox always resolves
## first (it out-radiuses every body shape).
func _on_body_entered(body: Node2D) -> void:
        if _consumed or not (body is StaticBody2D):
                return
        _consumed = true
        crumpled.emit()
        _retire()


## Headless-safe shutdown: disable monitoring first, free next frame, so
## overlap callbacks flushed during the same physics tick never touch a
## dying area (same doctrine as FormProjectile and the dying-enemy path).
func _retire() -> void:
        set_deferred("monitoring", false)
        queue_free()
