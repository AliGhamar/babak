class_name ForgeAnvil
extends Node2D

## A forge-anvil hazard (GAME_DESIGN.md §2 floor 2, Kaveh's Forge). Built
## in code by Room from a ForgeAnvilData (there is no anvil scene) and
## registered in the "forge_anvils" group so bosses/tests can find it.
##
## Cadence: after `first_strike_delay` the anvil telegraphs for
## `telegraph_seconds` (gold glow — the shared dodge window), then strikes
## a radial burst of neutral SparkProjectiles that burn Babak and enemies
## alike. Sparks are children of the anvil, so they die with the room.
##
## `tick(delta)` is public and delta-driven so tests run the cadence
## deterministically; `_physics_process` just forwards to it in game.

signal telegraph_started
signal struck(spark_count: int)

const ANVIL_COLOR := Color(0.216, 0.2, 0.243, 1.0)
const ANVIL_FACE_COLOR := Color(0.294, 0.271, 0.322, 1.0)
const EMBER_COLOR := Color(0.6, 0.165, 0.11, 0.9)
const GLOW_COLOR := Color(0.9, 0.7, 0.25, 0.85)

const SPARK_SCENE := preload("res://scenes/actors/spark.tscn")

var data: ForgeAnvilData

var _accumulator := 0.0
var _telegraphing := false
var _telegraph_remaining := 0.0
var _glow: Polygon2D


## Must be called before the anvil enters the tree.
func setup(anvil_data: ForgeAnvilData) -> void:
        data = anvil_data
        position = data.position
        # The strike clock starts part-way along so the first telegraph
        # arrives early but never in the player's face on entry.
        _accumulator = data.first_strike_delay


func _ready() -> void:
        add_to_group("forge_anvils")
        _build_visual()


func is_telegraphing() -> bool:
        return _telegraphing


## Sparks currently alive as this anvil's children.
func live_spark_count() -> int:
        var count := 0
        for node in get_tree().get_nodes_in_group("sparks"):
                if node.get_parent() == self and not node.is_queued_for_deletion():
                        count += 1
        return count


## Advances the cadence by one tick. Public and delta-driven so tests can
## run the strike pattern deterministically without waiting real seconds.
func tick(delta: float) -> void:
        if data == null:
                return
        if _telegraphing:
                _telegraph_remaining -= delta
                if _telegraph_remaining <= 0.0:
                        _strike()
                return
        _accumulator += delta
        if _accumulator >= data.strike_interval:
                _accumulator = 0.0
                _begin_telegraph()


func _physics_process(delta: float) -> void:
        tick(delta)


func _begin_telegraph() -> void:
        _telegraphing = true
        _telegraph_remaining = data.telegraph_seconds
        if _glow != null:
                _glow.visible = true
        telegraph_started.emit()


func _strike() -> void:
        _telegraphing = false
        if _glow != null:
                _glow.visible = false
        if data.spark_count <= 0:
                struck.emit(0)
                return
        var offset := 0.5 * TAU / float(data.spark_count)
        for i in range(data.spark_count):
                var spark := SPARK_SCENE.instantiate() as SparkProjectile
                var angle := offset + TAU * float(i) / float(data.spark_count)
                spark.setup(Vector2.from_angle(angle), data.spark_damage,
                                data.spark_speed, data.spark_range)
                spark.global_position = global_position
                add_child(spark)
        struck.emit(data.spark_count)


## Code-built visuals (T5.4 doctrine: every polygon point is an explicit
## Vector2 — raw floats collapse into degenerate zero-area points). The
## glow polygon is the telegraph: hidden except while a strike charges.
func _build_visual() -> void:
        var ember := Polygon2D.new()
        ember.name = "Ember"
        ember.color = EMBER_COLOR
        ember.polygon = PackedVector2Array([
                Vector2(-16.0, 6.0), Vector2(16.0, 6.0), Vector2(12.0, 16.0),
                Vector2(-12.0, 16.0)])
        add_child(ember)
        var glow := Polygon2D.new()
        glow.name = "Glow"
        glow.color = GLOW_COLOR
        glow.polygon = PackedVector2Array([
                Vector2(-24.0, -16.0), Vector2(24.0, -16.0), Vector2(28.0, 0.0),
                Vector2(24.0, 12.0), Vector2(-24.0, 12.0), Vector2(-28.0, 0.0)])
        add_child(glow)
        var body := Polygon2D.new()
        body.name = "Anvil"
        body.color = ANVIL_COLOR
        body.polygon = PackedVector2Array([
                Vector2(-18.0, -14.0), Vector2(18.0, -14.0), Vector2(26.0, -6.0),
                Vector2(6.0, -6.0), Vector2(6.0, 6.0), Vector2(16.0, 14.0),
                Vector2(-16.0, 14.0), Vector2(-6.0, 6.0), Vector2(-6.0, -6.0),
                Vector2(-26.0, -6.0)])
        add_child(body)
        var face := Polygon2D.new()
        face.name = "Face"
        face.color = ANVIL_FACE_COLOR
        face.polygon = PackedVector2Array([
                Vector2(-18.0, -14.0), Vector2(18.0, -14.0), Vector2(26.0, -6.0),
                Vector2(-26.0, -6.0)])
        add_child(face)
        _glow = glow
        _glow.visible = false
