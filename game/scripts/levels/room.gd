class_name Room
extends Node2D

## A generic, data-driven dungeon room (GAME_DESIGN.md §3).
## Builds walls and doors from RoomData.room_size, spawns enemies from
## RoomData.spawns, detects room clear, opens the doors, and rolls the
## reward table. Each door has a trigger area just outside the doorway;
## once the door is open and the player crosses it, `door_entered` fires so
## the floor controller can move on. The room emits signals only — it never
## touches managers or HUD directly.

signal room_cleared(room: Room)
signal reward_rolled(reward: Dictionary)
signal enemies_spawned(count: int)
signal door_entered(side: int)

const ENEMY_SCENE := preload("res://scenes/actors/enemy.tscn")
const WALL_THICKNESS := 16.0
const DOOR_WIDTH := 48.0
const DOOR_PROTRUSION := 20.0
const SPAWN_MARGIN := 34.0
const SPAWN_MIN_DIST_FROM_CENTER := 120.0

@export var room_data: RoomData
@export var auto_start := true

var _started := false
var _cleared := false
var _pending_enemies := 0
var _doors_by_side := {}  # Dir.Side -> StaticBody2D
var _rng := RandomNumberGenerator.new()

## Sides whose doors may open when the room clears. Sealed sides (no floor
## connection) stay shut. Defaults to all four so standalone rooms behave
## like plain four-door rooms.
var open_sides: Array[int] = Dir.all_sides()


func _ready() -> void:
        _rng.randomize()
        if room_data == null:
                room_data = RoomData.new()
        _build_floor()
        _build_walls()
        _build_doors()
        _build_conveyor_belts()
        _build_forge_anvils()
        _build_tutorial_label()
        if auto_start:
                start_room.call_deferred()


## Deterministic seeding helper for tests.
func set_rng_seed(seed_value: int) -> void:
        _rng.seed = seed_value


func start_room() -> void:
        if _started:
                return
        _started = true
        if room_data != null:
                for entry in room_data.spawns:
                        for i in range(entry.count):
                                _spawn_enemy(entry.stats, entry.at, entry.scene)
        enemies_spawned.emit(_pending_enemies)
        if _pending_enemies == 0 and not _cleared:
                _on_room_cleared()


func is_cleared() -> bool:
        return _cleared


## Restores a previously cleared room on a floor revisit: doors open, no
## enemy respawn, no reward re-roll, no room_cleared emission. Must be
## called after the room is inside the tree (geometry built).
func restore_cleared() -> void:
        _started = true
        _cleared = true
        _open_doors()


func is_door_open(side: int) -> bool:
        if not _doors_by_side.has(side):
                return false
        var door: StaticBody2D = _doors_by_side[side]
        return door.get_node("CollisionShape2D").disabled


func _spawn_enemy(stats: EnemyStats, at := Vector2.INF, packed_scene: PackedScene = null) -> void:
        var scene: PackedScene = packed_scene if packed_scene != null else ENEMY_SCENE
        var enemy := scene.instantiate() as Enemy
        enemy.stats = stats
        enemy.global_position = _clamp_to_room(at) if at != Vector2.INF else _random_spawn_position()
        enemy.died.connect(_on_enemy_died)
        # Summoner contract: bosses emit minion_requested and the room does the
        # actual spawning, so room-clear bookkeeping counts every minion.
        enemy.minion_requested.connect(_on_minion_requested)
        # Prop contract: bosses may also request scenery props (brain-bread
        # loaves); those spawn outside the clear bookkeeping entirely.
        enemy.prop_requested.connect(_on_prop_requested)
        add_child(enemy)
        _pending_enemies += 1


func _on_minion_requested(stats: EnemyStats, at: Vector2) -> void:
        _spawn_enemy(stats, at)


func _on_prop_requested(scene: PackedScene, at: Vector2) -> void:
        if scene == null:
                return
        var node := scene.instantiate() as Node2D
        if node == null:
                return
        node.global_position = _clamp_to_room(at)
        add_child(node)


## Instantiates the RoomData's conveyor-belt hazards (GAME_DESIGN.md §2
## floor 1). Belts are plain Area2D children; they push bodies, never spawn
## or count anything.
func _build_conveyor_belts() -> void:
        for i in range(room_data.conveyor_belts.size()):
                var data: ConveyorBeltData = room_data.conveyor_belts[i]
                var belt := ConveyorBelt.new()
                belt.name = "ConveyorBelt%d" % i
                belt.setup(data)
                add_child(belt)


## Instantiates the RoomData's forge-anvil hazards (GAME_DESIGN.md §2 floor
## 2). Anvils are plain Node2D children; their sparks are neutral hazards
## (they damage player and enemies alike) and never touch clear bookkeeping.
func _build_forge_anvils() -> void:
        for i in range(room_data.forge_anvils.size()):
                var data: ForgeAnvilData = room_data.forge_anvils[i]
                var anvil := ForgeAnvil.new()
                anvil.name = "ForgeAnvil%d" % i
                anvil.setup(data)
                add_child(anvil)


func _clamp_to_room(pos: Vector2) -> Vector2:
        var half := room_data.room_size / 2.0
        var margin := SPAWN_MARGIN
        return Vector2(
                        clampf(pos.x, -half.x + margin, half.x - margin),
                        clampf(pos.y, -half.y + margin, half.y - margin))


func _random_spawn_position() -> Vector2:
        var half := room_data.room_size / 2.0
        for _attempt in range(24):
                var pos := Vector2(
                        _rng.randf_range(-half.x + SPAWN_MARGIN, half.x - SPAWN_MARGIN),
                        _rng.randf_range(-half.y + SPAWN_MARGIN, half.y - SPAWN_MARGIN)
                )
                if pos.length() >= SPAWN_MIN_DIST_FROM_CENTER:
                        return pos
        return Vector2(0, -half.y + SPAWN_MARGIN * 2.0)


## Optional one-line tutorial hint (prologue, GAME_DESIGN.md §2 floor 0):
## parchment text near the south wall, present only when RoomData sets it.
func _build_tutorial_label() -> void:
        var text := room_data.tutorial_text
        if text.is_empty():
                return
        var label := Label.new()
        label.name = "TutorialLabel"
        label.text = text
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        # Dark ink for contrast: the parchment slab now actually renders.
        label.add_theme_color_override("font_color", ManuscriptTheme.INK_SOFT)
        var half := room_data.room_size / 2.0
        label.position = Vector2(-half.x + 24.0, half.y - 64.0)
        label.size = Vector2(room_data.room_size.x - 48.0, 44.0)
        add_child(label)


func _on_enemy_died(_enemy: Enemy) -> void:
        _pending_enemies -= 1
        if _started and _pending_enemies <= 0 and not _cleared:
                _on_room_cleared()


func _on_room_cleared() -> void:
        if _cleared:
                return
        _cleared = true
        _open_doors()
        room_cleared.emit(self)
        if room_data != null and room_data.reward_table != null:
                var reward := room_data.reward_table.roll(_rng)
                if not reward.is_empty():
                        reward_rolled.emit(reward)


func _open_doors() -> void:
        for side in _doors_by_side:
                if not open_sides.has(side):
                        continue  # sealed side: no room behind this door on this floor
                var door: StaticBody2D = _doors_by_side[side]
                var shape: CollisionShape2D = door.get_node("CollisionShape2D")
                shape.set_deferred("disabled", true)
                var visual: Polygon2D = door.get_node("Visual")
                visual.color = Color(0.83, 0.69, 0.41, 0.55)  # opened parchment gap


# --- geometry -------------------------------------------------------------

## Presentation slab: a parchment ground that visually separates the play
## space from the void beyond the walls (placeholder for the T4.8 tilework
## pass). Added first so walls, doors and actors draw on top of it.
func _build_floor() -> void:
        var half := room_data.room_size / 2.0
        var slab := Polygon2D.new()
        slab.name = "FloorSlab"
        slab.color = ManuscriptTheme.PARCHMENT_DARK
        slab.polygon = PackedVector2Array([
                Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
                Vector2(half.x, half.y), Vector2(-half.x, half.y),
        ])
        add_child(slab)


func _build_walls() -> void:
        var half := room_data.room_size / 2.0
        var gap := DOOR_WIDTH / 2.0
        # Every wall band is split around a DOOR_WIDTH gap so all four sides can
        # host a real passage; sealed sides simply keep their door shut forever.
        var vert_len := half.y + WALL_THICKNESS / 2.0 - gap
        var vert_center := gap + vert_len / 2.0
        for x in [-half.x, half.x]:
                _add_wall(Vector2(x, -vert_center), Vector2(WALL_THICKNESS, vert_len))
                _add_wall(Vector2(x, vert_center), Vector2(WALL_THICKNESS, vert_len))
        var horiz_len := half.x + WALL_THICKNESS / 2.0 - gap
        var horiz_center := gap + horiz_len / 2.0
        for y in [-half.y, half.y]:
                _add_wall(Vector2(-horiz_center, y), Vector2(horiz_len, WALL_THICKNESS))
                _add_wall(Vector2(horiz_center, y), Vector2(horiz_len, WALL_THICKNESS))


func _build_doors() -> void:
        var half := room_data.room_size / 2.0
        var vertical_size := Vector2(WALL_THICKNESS + DOOR_PROTRUSION, DOOR_WIDTH)
        var horizontal_size := Vector2(DOOR_WIDTH, WALL_THICKNESS + DOOR_PROTRUSION)
        # Doors fill the wall gaps and protrude slightly into the room so that
        # a closed door is visibly and physically different from an open one.
        _doors_by_side[Dir.Side.EAST] = _add_door(Vector2(half.x - DOOR_PROTRUSION / 2.0, 0), vertical_size)
        _doors_by_side[Dir.Side.WEST] = _add_door(Vector2(-half.x + DOOR_PROTRUSION / 2.0, 0), vertical_size)
        _doors_by_side[Dir.Side.NORTH] = _add_door(Vector2(0, -half.y + DOOR_PROTRUSION / 2.0), horizontal_size)
        _doors_by_side[Dir.Side.SOUTH] = _add_door(Vector2(0, half.y - DOOR_PROTRUSION / 2.0), horizontal_size)
        for side in _doors_by_side:
                _add_door_trigger(side, half)


func _add_wall(center: Vector2, size: Vector2) -> void:
        var body := StaticBody2D.new()
        body.name = "Wall"
        body.collision_layer = 1
        body.collision_mask = 0
        var shape := CollisionShape2D.new()
        shape.name = "CollisionShape2D"
        var rect := RectangleShape2D.new()
        rect.size = size
        shape.shape = rect
        body.add_child(shape)
        # Ink-band visual so the wall reads as the manuscript's illuminated
        # frame (placeholder for the T4.8 wall tiles).
        var visual := Polygon2D.new()
        visual.name = "Visual"
        visual.color = ManuscriptTheme.INK
        visual.polygon = PackedVector2Array([
                Vector2(-size.x / 2.0, -size.y / 2.0), Vector2(size.x / 2.0, -size.y / 2.0),
                Vector2(size.x / 2.0, size.y / 2.0), Vector2(-size.x / 2.0, size.y / 2.0),
        ])
        body.add_child(visual)
        body.position = center
        add_child(body)


func _add_door(center: Vector2, size: Vector2) -> StaticBody2D:
        var body := StaticBody2D.new()
        body.name = "Door"
        body.collision_layer = 1
        body.collision_mask = 0
        var shape := CollisionShape2D.new()
        shape.name = "CollisionShape2D"
        var rect := RectangleShape2D.new()
        rect.size = size
        shape.shape = rect
        body.add_child(shape)
        var visual := Polygon2D.new()
        visual.name = "Visual"
        visual.color = Color(0.62, 0.35, 0.29)  # closed door: clay brown
        visual.polygon = PackedVector2Array([
                Vector2(-size.x / 2.0, -size.y / 2.0), Vector2(size.x / 2.0, -size.y / 2.0),
                Vector2(size.x / 2.0, size.y / 2.0), Vector2(-size.x / 2.0, size.y / 2.0),
        ])
        body.add_child(visual)
        body.position = center
        add_child(body)
        return body


## Trigger zone sitting just outside the outer wall edge on the given side.
## Closed doors block the player long before this area, so the trigger only
## becomes reachable once the door opens. Mask 2 = player layer.
func _add_door_trigger(side: int, half: Vector2) -> void:
        var area := Area2D.new()
        area.name = "DoorTrigger"
        area.collision_layer = 0
        area.collision_mask = 2
        var shape := CollisionShape2D.new()
        shape.name = "CollisionShape2D"
        var rect := RectangleShape2D.new()
        var vertical := side == Dir.Side.EAST or side == Dir.Side.WEST
        rect.size = Vector2(WALL_THICKNESS, DOOR_WIDTH) if vertical else Vector2(DOOR_WIDTH, WALL_THICKNESS)
        shape.shape = rect
        area.add_child(shape)
        var offset := Vector2(WALL_THICKNESS, 0) if vertical else Vector2(0, WALL_THICKNESS)
        var outward := Vector2(Dir.VECTORS[side].x, Dir.VECTORS[side].y)  # Vector2i -> Vector2
        area.position = Vector2(outward.x * half.x, outward.y * half.y) + Vector2(outward.x * offset.x, outward.y * offset.y)
        area.body_entered.connect(_on_door_trigger_body_entered.bind(side))
        add_child(area)


func _on_door_trigger_body_entered(body: Node2D, side: int) -> void:
        if body.is_in_group("player"):
                door_entered.emit(side)
