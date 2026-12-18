class_name BrainTaxStats
extends EnemyStats

## Stats for The Brain-Tax Collector (GAME_DESIGN.md §2 floor 2: Kaveh's
## Forge, "apron raised as banner of rebellion"). A heavy bureaucrat-div
## who audits Babak's memories of the rebellion as taxable events. All
## tunable numbers live here per ARCHITECTURE.md — never in boss scripts.
##
## The fight's shape:
##  - **Levy assessments** (signature): every `levy_interval` seconds the
##    collector plants its feet and channels an assessment — immobile while
##    `is_assessing()`, ledger banner raised — then fires one fan of tax
##    bills aimed at Babak. The telegraph is the counterplay window.
##  - **Tax brackets** (phases): health thresholds advance `current_bracket`;
##    every bracket thickens and widens the bill fan. From `audit_bracket`
##    on (the "full audit"), each assessment also summons assessors through
##    the base Enemy minion contract (the Room spawns them, so they count
##    toward the room clear).
##  - **Forge sparks are neutral** (ForgeAnvil): the offensive trick is
##    baiting the slow, heavy collector into standing where the anvil's
##    sparks fall during its immobile channel — taxes burn.

@export_group("Levy Assessments")
## Seconds between assessment attempts (channel start to channel start).
@export var levy_interval: float = 5.5
## Seconds the collector stands immobile with its ledger raised before the
## bill fan fires. The player's dodge window and the bait window.
@export var assessment_channel: float = 1.3

@export_group("Tax Bills")
## Bills per fan at bracket 0.
@export var bills_per_bracket: int = 6
@export var bill_speed: float = 150.0
@export var bill_damage: float = 0.5
## Total angular width of one fan, in degrees, centred on the player.
@export var bill_spread_degrees: float = 80.0
## Flight distance before a bill expires (the invoice goes stale).
@export var bill_range: float = 430.0

@export_group("Tax Brackets")
## Health fractions (descending) at which the collector escalates.
## Crossing below thresholds[bracket] advances the bracket.
@export var phase_thresholds: Array[float] = [0.6, 0.3]
## Extra bills added to every fan once per bracket step.
@export var extra_bills_per_bracket: int = 2
## Extra fan width added once per bracket step, in degrees.
@export var extra_spread_per_bracket: float = 12.0

@export_group("Assessors")
## Assessments summon assessors from this bracket index on (the full audit).
@export var audit_bracket: int = 2
## Archetype summoned when the collector calls for more assessors.
@export var assessor_stats: EnemyStats
## Assessors requested per assessed levy (inside the audit bracket).
@export var assessors_per_assessment: int = 1
## Never request while this many assessors are alive.
@export var max_live_assessors: int = 3

@export_group("Presentation")
@export var intro_text: String = ""
