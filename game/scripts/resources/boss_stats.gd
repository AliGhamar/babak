class_name BossStats
extends EnemyStats

## Stats for a boss archetype, extending EnemyStats with the attack-pattern
## numbers for "paperwork waves" (GAME_DESIGN.md §2: The Auditor of Form 7-B).
## All tunable numbers live here per ARCHITECTURE.md — never in boss scripts.

@export_group("Paperwork Waves")
## Seconds between paperwork waves at phase 0.
@export var paperwork_wave_interval: float = 2.2
## Forms fired per wave at phase 0 (one phase step adds paperwork_bonus_per_phase).
@export var paperwork_per_wave: int = 5
@export var paperwork_speed: float = 130.0
@export var paperwork_damage: float = 0.5
## Total angular width of one wave's fan, in degrees, centred on the player.
@export var paperwork_spread_degrees: float = 70.0
## Flight distance before a form expires (the stamp dries out).
@export var paperwork_range: float = 460.0

@export_group("Phases")
## Health fractions (descending) at which the auditor escalates.
## Crossing below thresholds[phase] advances the phase.
@export var phase_thresholds: Array[float] = [0.66, 0.33]
## Wave-interval multiplier applied once per phase step (< 1.0 = faster).
@export var interval_scale_per_phase: float = 0.8
## Extra forms added to every wave once per phase step.
@export var paperwork_bonus_per_phase: int = 1

@export_group("Intern Summons")
## Seconds between intern-summon attempts.
@export var summon_interval: float = 7.0
## Archetype summoned when the auditor calls for more hands.
@export var intern_stats: EnemyStats
## Interns requested per summon attempt.
@export var interns_per_summon: int = 1
## Never summon while this many interns are alive.
@export var max_live_interns: int = 3

@export_group("Presentation")
@export var intro_text: String = ""
