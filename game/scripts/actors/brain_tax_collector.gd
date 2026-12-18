class_name BrainTaxCollector
extends Enemy

## The Brain-Tax Collector (GAME_DESIGN.md §2 floor 2, Kaveh's Forge). A
## heavy bureaucrat-div sent to repossess Kaveh's rebellion — he audits
## Babak's memories of it as taxable events. Pattern, all numbers from a
## BrainTaxStats resource:
##
##  - **Levy assessments** (signature): every `levy_interval` seconds the
##    collector PLANTS ITS FEET — immobile for `assessment_channel` seconds,
##    ledger banner raised as the telegraph — then fires one fan of tax
##    bills (FormProjectile reuse, like the Exempt Serpent's ration cards)
##    aimed at Babak. The immobile channel is both his weakness and the
##    bait window for the anvil sparks.
##  - **Tax brackets**: health thresholds advance `current_bracket`; each
##    bracket thickens (`extra_bills_per_bracket`) and widens
##    (`extra_spread_per_bracket`) the fan. From `audit_bracket` on — the
##    "full audit" — each assessment ALSO summons assessors.
##  - **Assessor summons** ride the base Enemy `minion_requested` contract:
##    the owning Room does the spawning, so room-clear bookkeeping counts
##    every assessor (killing the collector alone never opens the doors).
##
## Movement mirrors SerpentHead: the base chase is re-implemented with a
## bracket-aware `_movement_direction()` that returns ZERO while assessing,
## because the base Enemy `_physics_process` offers no immobile hook.

signal assessment_started(bracket: int)
signal assessment_ended(bracket: int)
signal tax_fired(count: int)

const FORM_SCENE := preload("res://scenes/actors/form.tscn")
## Where summoned assessors appear, relative to the collector (rotated per
## request), matching AuditorBoss's summon geometry.
const SUMMON_OFFSETS := [Vector2(40, 0), Vector2(0, 40), Vector2(-40, 0), Vector2(0, -40)]

var current_bracket := 0

var _levy_accumulator := 0.0
var _channel_remaining := 0.0
var _assessing := false
var _summon_index := 0

@onready var _ledger: Polygon2D = $LedgerBanner
@onready var _ledger_trim: Polygon2D = $LedgerTrim
@onready var _ledger_line: Polygon2D = $LedgerLine


func _ready() -> void:
        super._ready()
        _ledger.visible = false
        if health != null:
                health.damaged.connect(_on_health_damaged)


func _physics_process(delta: float) -> void:
        # Lazy (re-)acquisition, as the base Enemy does: Babak may spawn
        # after this boss, die, or respawn.
        if not _is_valid_target():
                _target = get_tree().get_first_node_in_group("player")
        tick_patterns(delta)
        movement.max_speed = _effective_speed()
        velocity = movement.apply_movement(velocity, _movement_direction(), delta)
        move_and_slide()


## Advances the levy pattern by one tick. Public and delta-driven so tests
## can run the fight deterministically without waiting real seconds.
func tick_patterns(delta: float) -> void:
        var bs := _tax_stats()
        if bs == null:
                return
        if _assessing:
                _channel_remaining -= delta
                if _channel_remaining <= 0.0:
                        _fire_bracket_fan()
                        _end_assessment()
                return
        _levy_accumulator += delta
        if _levy_accumulator >= bs.levy_interval:
                _levy_accumulator = 0.0
                _begin_assessment()


func is_assessing() -> bool:
        return _assessing


func ledger_is_raised() -> bool:
        return _ledger.visible


## Bills the next fan will carry at the current bracket.
func next_fan_size() -> int:
        var bs := _tax_stats()
        if bs == null:
                return 0
        return bs.bills_per_bracket + current_bracket * bs.extra_bills_per_bracket


## Total angular width of the next fan, in radians.
func next_fan_spread_rad() -> float:
        var bs := _tax_stats()
        if bs == null:
                return 0.0
        var degrees := bs.bill_spread_degrees \
                        + current_bracket * bs.extra_spread_per_bracket
        return deg_to_rad(degrees)


## Living assessors tracked through the shared "enemies" group so the cap
## stays correct regardless of who spawned them or where they die.
func live_assessor_count() -> int:
        var bs := _tax_stats()
        if bs == null or bs.assessor_stats == null:
                return 0
        var count := 0
        for enemy in get_tree().get_nodes_in_group("enemies"):
                if enemy is Enemy and enemy != self and not enemy.is_queued_for_deletion() \
                                and enemy.stats == bs.assessor_stats:
                        count += 1
        return count


func _effective_speed() -> float:
        return stats.speed if stats != null else 60.0


func _movement_direction() -> Vector2:
        if _assessing:
                return Vector2.ZERO  # the ledger demands stillness
        if _is_valid_target():
                var to_target := _target.global_position - global_position
                if to_target.length() <= _aggro_range():
                        return to_target.normalized()
        return Vector2.ZERO


func _set_ledger(raised: bool) -> void:
        _ledger.visible = raised
        _ledger_trim.visible = raised
        _ledger_line.visible = raised


func _begin_assessment() -> void:
        var bs := _tax_stats()
        if bs == null or health == null or health.is_dead():
                return
        _assessing = true
        _channel_remaining = bs.assessment_channel
        _set_ledger(true)
        if current_bracket >= bs.audit_bracket:
                _request_assessors()
        assessment_started.emit(current_bracket)


func _end_assessment() -> void:
        _assessing = false
        _set_ledger(false)
        assessment_ended.emit(current_bracket)


func _fire_bracket_fan() -> void:
        var bs := _tax_stats()
        if bs == null or not _is_valid_target():
                return
        var count := next_fan_size()
        var spread := next_fan_spread_rad()
        var base_angle := (_target.global_position - global_position).angle()
        for i in range(count):
                var t := 0.5 if count == 1 else float(i) / float(count - 1)
                var angle := base_angle + lerpf(-spread / 2.0, spread / 2.0, t)
                var form := FORM_SCENE.instantiate() as FormProjectile
                form.setup(Vector2.from_angle(angle), bs.bill_damage, bs.bill_speed)
                form.max_range = bs.bill_range
                form.global_position = global_position
                var container := get_parent()
                if container == null:
                        container = get_tree().current_scene
                if container != null:
                        container.add_child(form)
        tax_fired.emit(count)


func _request_assessors() -> void:
        var bs := _tax_stats()
        if bs == null or bs.assessor_stats == null:
                return
        var room_left := bs.max_live_assessors - live_assessor_count()
        if room_left <= 0:
                return
        var to_request := mini(bs.assessors_per_assessment, room_left)
        for i in range(to_request):
                var offset: Vector2 = SUMMON_OFFSETS[_summon_index % SUMMON_OFFSETS.size()]
                _summon_index += 1
                minion_requested.emit(bs.assessor_stats, global_position + offset)


func _tax_stats() -> BrainTaxStats:
        return stats as BrainTaxStats


func _on_health_damaged(_amount: float, _current: float) -> void:
        var bs := _tax_stats()
        if bs == null or health == null:
                return
        var fraction := health.health / maxf(health.max_health, 1.0)
        while current_bracket < bs.phase_thresholds.size() \
                        and fraction <= bs.phase_thresholds[current_bracket]:
                current_bracket += 1
                # Escalation re-raises the ledger mid-channel visuals-free:
                # the next fan simply carries the new bracket's numbers.


func _on_health_died() -> void:
        # No phantom assessments from a dying taxman.
        _assessing = false
        _set_ledger(false)
        super._on_health_died()
