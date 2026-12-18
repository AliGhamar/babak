class_name ForgeAnvilData
extends Resource

## Data for a forge-anvil hazard (GAME_DESIGN.md §2 floor 2, Kaveh's Forge).
## Mirrors ConveyorBeltData: positions/sizes are room-local, and the Room
## builds the hazard in code — there is no anvil scene.
##
## The anvil periodically telegraphs (`telegraph_seconds`) and then strikes
## a radial burst of sparks. Sparks are NEUTRAL: they damage Babak and
## enemies alike, so the anvil is the floor's shared weapon — the fight's
## offensive trick is baiting the heavy Brain-Tax Collector into standing
## in the blast during its immobile assessment channel.

@export_group("Placement")
## Room-local position of the anvil block.
@export var position: Vector2 = Vector2.ZERO

@export_group("Strike Cadence")
## Seconds between strike attempts (strike to next telegraph start).
@export var strike_interval: float = 4.6
## The strike clock starts this far along, so the first telegraph comes
## early but never before the player has had a moment to look around.
@export var first_strike_delay: float = 2.4
## Telegraph duration before the burst — the dodge window for both sides.
@export var telegraph_seconds: float = 0.8

@export_group("Sparks")
## Sparks per radial burst.
@export var spark_count: int = 8
@export var spark_speed: float = 190.0
## Sparks are neutral: they hurt Babak AND enemies (collision masks 1+2+4).
@export var spark_damage: float = 1.0
## Flight distance before a spark fizzles out.
@export var spark_range: float = 130.0
