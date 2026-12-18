class_name Dir
extends RefCounted

## Shared cardinal-side vocabulary for rooms and floor maps. Room doors,
## FloorMap links and FloorController transitions all agree on these
## indices, so sides never drift between systems.

enum Side { NORTH, SOUTH, EAST, WEST }

const VECTORS := {
	Side.NORTH: Vector2i(0, -1),
	Side.SOUTH: Vector2i(0, 1),
	Side.EAST: Vector2i(1, 0),
	Side.WEST: Vector2i(-1, 0),
}

const OPPOSITE := {
	Side.NORTH: Side.SOUTH,
	Side.SOUTH: Side.NORTH,
	Side.EAST: Side.WEST,
	Side.WEST: Side.EAST,
}

const NAMES := {
	Side.NORTH: "north",
	Side.SOUTH: "south",
	Side.EAST: "east",
	Side.WEST: "west",
}


static func all_sides() -> Array[int]:
	return [Side.NORTH, Side.SOUTH, Side.EAST, Side.WEST]


static func opposite(side: int) -> int:
	return OPPOSITE[side]
