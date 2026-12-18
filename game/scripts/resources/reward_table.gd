class_name RewardTable
extends Resource

## Weight-based drop table rolled when a room is cleared.
## Pure logic: takes an injected RandomNumberGenerator so rolls are
## deterministic and unit-testable.

@export var entries: Array[RewardEntry] = []


## Returns {"type": String, "amount": int}, or {} when the table is empty
## or has no positive weight.
func roll(rng: RandomNumberGenerator) -> Dictionary:
	if entries.is_empty():
		return {}
	var total := 0.0
	for entry in entries:
		total += maxf(entry.weight, 0.0)
	if total <= 0.0:
		return {}
	var pick := rng.randf() * total
	var acc := 0.0
	var chosen := entries[0]
	for entry in entries:
		acc += maxf(entry.weight, 0.0)
		if pick <= acc:
			chosen = entry
			break
	var amount := chosen.min_amount
	if chosen.max_amount > chosen.min_amount:
		amount = rng.randi_range(chosen.min_amount, chosen.max_amount)
	return {"type": chosen.type, "amount": amount}
