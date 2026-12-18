# TASKS.md — Development Backlog

Status legend: `[ ]` todo, `[~]` in progress, `[x]` done, `[!]` blocked.

## Phase 0 — Foundations

- [x] T0.1 Inspect workspace, install tooling (Godot 4.3 headless binary, GUT 9.3.0 addon).
- [x] T0.2 Create project scaffold: `project.godot`, directory structure, icon, `.gitignore`.
- [x] T0.3 Documentation set (AGENTS, GAME_DESIGN, ARCHITECTURE, CODING_STANDARDS, TASKS, TESTING, CHANGELOG).
- [x] T0.4 CI workflow (GitHub Actions): headless import + GUT test run (+ working-directory fix for `game/`).
- [x] T0.5 Smoke test suite (GUT) proving the test pipeline works end-to-end.
- [x] T0.6 Headless validation of scaffold (import + tests green).
- [x] T0.7 Game concept **ACCEPTED**: The Epic of Little Babak — The Ledger of Kings (see GAME_DESIGN.md).

## Phase 1 — Core framework (concept-independent)

- [x] T1.1 `GameStateManager` autoload: run state enum, score, rooms/floors, signals `state_changed`, `score_changed`. Unit tested.
- [x] T1.2 `SaveManager` autoload: JSON save/load to `user://`, schema versioning, backup on corruption/mismatch. Unit tested (round-trip, corrupt, version mismatch, delete).
- [x] T1.3 InputMap: `move_*`, `action_primary`, `action_secondary`, `pause` registered in project.godot. Mouse aim pending until enemy combat exists.
- [x] T1.4 Shared UI theme + `ui/` base widgets (manuscript parchment palette per GAME_DESIGN §1): `ManuscriptTheme` (`ui/manuscript_theme.gd` + shared `ui/manuscript_theme.tres`), `ClayJugHearts` + `CurrencyTicker` widgets, `HUD` layer composed in `scenes/levels/floor.tscn`, bound via the new `FloorController.floor_started` signal.
- [x] T1.5 Pause/menu flow wired to the `pause` action: `PauseMenu` (`scenes/ui/pause_menu.tscn` + `scripts/ui/pause_menu.gd`) pauses the tree, flips GameState PLAYING↔PAUSED, emits `restart_requested`/`menu_requested` for the future run controller; composed in `scenes/levels/floor.tscn`.
- [x] T1.6 Error/log utility (`scripts/util/logger.gd`): `GameLogger` — static level-filtered logging (DEBUG/INFO/WARNING/ERROR) with a bounded 250-line history ring, optional system tag, uptime stamps; WARNING/ERROR additionally surface via `push_warning`/`push_error` for CI. Unit tested (threshold filtering, ring cap, formatting, naming).

## Phase 2 — Gameplay systems

- [x] T2.1 Player actor (CharacterBody2D) + MovementComponent (Resource-tunable) + InputMap + integration test (headless movement via simulated input).
- [x] T2.2a HealthComponent (clay-jug hearts) with unit tests.
- [x] T2.2b HurtboxComponent forwarding damage to HealthComponent, with unit tests.
- [x] T2.3a Tear projectile (pomegranate-seed): direction/speed/damage/range, expiry signal, unit + integration tests.
- [x] T2.3b Player tear firing (`action_primary`, keyboard aim fallback, cooldown) with integration test.
- [x] T2.4 Overlap-based enemy damage: TouchDamage Area2D on Enemy hits player HurtboxComponent via physics overlap (collision-layer scheme defined in ARCHITECTURE.md §10). Projectile-based enemy attacks deferred to specific bosses.
- [x] T2.5 Enemy archetype framework: base `Enemy` (CharacterBody2D, stats-driven chase AI, touch damage, death signal) + `EnemyStats` Resource with `div.tres` and `bureaucratic_imp.tres` examples.
- [x] T2.6 Room system: generic `Room` scene builds walls/doors from `RoomData.room_size`; spawns enemies from `RoomData.spawns`; clears when all enemies die; doors open; reward rolled from weighted `RewardTable` (coin/seed/verse/footnote). Example rooms: `div_ambush.tres`, `quiet_vestibule.tres`.
- [x] T2.7 Floor system: `FloorData` template pools + `FloorMap` cardinal-grid room graph (6–8 rooms, connected by construction, treasure/boss dead ends, seed-deterministic) + `FloorController` (door-walk room transitions, revisit restore, boss-clear floor completion, next-page choice signal).
- [x] T2.8 Tear–enemy collision + enemy death: first kill loop works under headless physics; tear consumed on hit; tears cannot hit the player (layer masks).

## Phase 3 — Content: floors & bosses (from GAME_DESIGN §2)

- [x] T3.0 Prologue floor: The Cracked Manuscript + tutorial text; boss **The Auditor of Form 7-B** (pattern: paperwork waves; unlock tears/dash/first Verses).
- [x] T3.1 Floor 1 **Zahhak's Kitchens**: conveyor-belt hazard (`ConveyorBeltData` + `ConveyorBelt`, positional push, wall-safe); boss **The Twin Serpents** (`SerpentHead` x2 on `SerpentStats` diets — the Hungry Serpent holds the trough, heals per loaf eaten, enrages when starved; the Exempt Serpent chases, spits ration-card forms, takes allergic damage from delivered bread) + brain-bread loaf props riding the belt; real `zahhaks_kitchens.tres` with kitchen rooms, offering the Kaveh's Forge stub as the next page; grants no unlocks per the design table.
- [x] T3.2 Floor 2 **Kaveh's Forge**: boss **The Brain-Tax Collector** (`BrainTaxCollector` on `BrainTaxStats` — periodic **levy assessments**: an immobile telegraph channel with the ledger banner raised, ending in a bracket-spread fan of tax bills; health thresholds advance **tax brackets** that thicken and widen every fan; from the audit bracket each assessment summons bureaucratic-imp **assessors** through the minion contract, so they count toward the room clear); the forge-anvil hazard (`ForgeAnvilData` + `ForgeAnvil` in `RoomData.forge_anvils`) telegraphs and bursts **neutral sparks** (`SparkProjectile`, masks world+player+enemies) that burn Babak and enemies alike — baiting the heavy collector into the blast during its channel is the fight's offensive trick; real `kavehs_forge.tres` (forge gate, Anvil Alley, Assessment Floor) replacing the stub; unlocks **Kaveh's Apron** (`unlocks = ["kavehs_apron"]`, the patron line lands in T4.5).
- [ ] T3.3 Floor 3 **Mount Damavand**: boss **Zahhak Chained**; bull-headed mace item; Fereydun's chain-trap.
- [ ] T3.4 Floor 4 **The Simurgh's Nest**: boss **The Decree of Exposure** (document-summoning pattern); unlock **Simurgh's Wing** (dash/heal/revive feather).
- [ ] T3.5 Floor 5 **Rostam and Sohrab** (narrative-trap floor): boss **Sohrab**; non-lethal disarm via bracelet; torn-page consequence on kill.
- [ ] T3.6 Floor 6 **The Haft Khan**: seven-room gauntlet (lion, desert thirst, dragon, witch-feast, Olad) + boss **The White Demon**; unlock **Rostam's Rage**.
- [ ] T3.7 Floor 7 **Arash's Border**: boss **The Border Div**; unlock **Arash's Arrow** (costs a heart + permanent max-health notch).
- [ ] T3.8 Floor 8 **The Ledger of Kings**: final boss **The Unwritten King / Auditor of Ages**; ending sequence; unlock **Oral Tradition** meta-progression.

## Phase 4 — Systems around content

- [ ] T4.1 Verse item framework: `resources/verses/*.tres`, pickup, synergy evaluation, the two canonical gag items (Rostam's Mace, Kaveh's Apron Scrap).
- [ ] T4.2 Economy: coins, bazaar shop rooms.
- [ ] T4.3 Shrines: Div shrine (risk/reward) and Simurgh shrine (heal/bless).
- [ ] T4.4 Footnotes: next-floor modifiers + room-clear reward table.
- [ ] T4.5 Oral Tradition meta-progression: patrons, Verses, floors, starting jokes persisted via SaveManager.
- [ ] T4.6 Torn-page death flow + Book of Kings unlock screen.
- [ ] T4.7 Audio: santur/tombak/daf music beds, boss choir; SFX bus layout.
- [ ] T4.8 Visual identity pass: miniature-painting sprites, illuminated borders, tilework tiles.

## Phase 5 — Playable-slice glue (human-testable build)

- [x] T5.1 Run controller & main scene (`scenes/main.tscn` + `scripts/main/run_controller.gd`): title screen ("Begin the Run", Oral Tradition blurb, controls line), full session flow against the real content chain (prologue → Zahhak's Kitchens → Kaveh's Forge stub), "Turn the Page" choice overlay, torn-page game over with run stats, "The Ledger Accepts" victory screen, restart/quit wired to the PauseMenu contract, `GameState` flips MENU/PLAYING/PAUSED/GAME_OVER/VICTORY; `run/main_scene` set so **F5 in the editor plays the game**. Includes a floor-transition race fix in `FloorController` (player is now placed before the new room's door triggers register; two-physics-step transition guard) — rooms stack at the origin, so the old entry spot could sit inside the new room's trigger bands and bounce the player into a wrong room.
- [x] T5.2 Aim & fire feel patch: mouse aim (`Player.aim_at`, steered by mouse motion with movement-direction fallback) + hold-to-fire on `action_primary`; InputMap gains Left Mouse on `action_primary` and Right Mouse on `action_secondary` (Space/Shift unchanged).
- [x] T5.3 Camera & room presentation fix: the project had **no Camera2D** — rooms build centred on the world origin and stack there, so the window rendered the world from (0,0) and the play space sat tiny in the window's top-left corner, partially cut off. New `CameraRig` (`scripts/levels/camera_rig.gd`): fixed-room camera owned by `FloorController` (public `camera`), re-framed at the room centre on every `_enter_room` with `zoom_for_room(room_size, viewport_size)` — fits room + 60 px backdrop margin into the viewport on both axes, clamped 1.0–3.0. Rooms now draw a parchment `FloorSlab` and ink wall-band visuals (`ManuscriptTheme` placeholders); deep-ink `default_clear_color` frames the void beyond walls. CI fix: job-level `working-directory: game` so headless import/syntax/test steps run against the actual project (they previously ran at the repo root and could never pass). 11 new tests (252 total passing, 3,087 asserts).
- [x] T5.4 **Room geometry renders** (user report: walls/doors/floor/objects invisible while actors showed): every code-built polygon — `FloorSlab`, wall/door `Visual` bands, conveyor slab + chevrons — was constructed as `PackedVector2Array(raw_floats)`, which GDScript converts into degenerate zero-area points at the origin (8 collapsed points per polygon); only scene-authored sprites escaped. All constructions now pass explicit `Vector2` points; regression tests assert real shoelace areas for the slab, all wall/door visuals and belt cosmetics. Also: player `z_index = 1` (the slab drew over Babak once it actually rendered), tutorial label wraps inside the room, uses ink for contrast on parchment, sits clear of the south door.
- [x] T5.5 Twin-stick input split: **WASD moves, arrow keys aim and fire** (hold-to-fire, Isaac-style; diagonals supported; arrow aim overrides the movement fallback), Space keeps the fallback shot along the last aim, all mouse bindings removed from `action_primary`/`action_secondary`; controls line updated. New `shoot_left/right/up/down` InputMap actions.
- [x] T5.6 Tear momentum: tears inherit a slice of Babak's current velocity at launch (`tear_inherit_factor` 0.35 — faster shots while running, slight lateral drift on diagonal runs) and **accelerate along the shot** (`tear_acceleration` 720 px/s² up to `max_speed`), so held fire punches forward like a seed volley. `TearProjectile.setup` gains an optional `inherited_velocity`; `acceleration` defaults to 0 so enemy forms and the linear-seed tests stay untouched.
- [x] T5.7 **Minimap**: `Minimap` HUD widget (`ui/widgets/minimap.gd`) drawn over the `FloorMap` graph — start room always known, visited rooms + unvisited neighbours as mysteries, current room gold-framed, cleared tiles brighten, boss/treasure/start pips, soft-ink connectors. `FloorController.floor_room_cleared(index)` re-emits the clear moment for presentation; HUD binds on `floor_started`, repaints on `room_entered`.
- [x] T5.8 **Soft enemy push**: enemies no longer hard-trap Babak — player/enemy body masks dropped each other's layers; `SoftPush` static math (`scripts/components/soft_push.gd`) splits the circle overlap by relative weight each physics tick. `EnemyStats.weight` (Div 1.2 stocky, Bureaucratic Imp 0.6 wispy; default 1.0 = Babak's weight) tunes per-archetype crowd feel in data: light enemies get shoved aside, heavy ones crowd him and barely budge.
- [x] T5.9 **God mode**: G toggles a testing switch — `HurtboxComponent.invulnerable` drops every hit (no damage, no `hit_received`), player emits `god_mode_toggled`, HUD mirrors it with a gold GOD MODE badge under the hearts.
- [x] T5.10 **v1.0 visual resource list**: `docs/ART_ASSETS.md` rewritten as the complete v1.0 art backlog (42 numbered assets) — actors incl. Babak's per-direction fire frames, world tilesets per shipped floor, the full UI set (hearts, ticker icons, **minimap set**, god badge), a new effects section (tear trail/impact, hit flash, room-clear stamp, dash streak, god aura), and per-floor art blocks for T3.2–T3.8 + bazaar/shrines; mouse crosshair removed from the backlog (arrow-key aim since T5.5).
- [x] T5.11 **Repository migration to `AliGhamar/babak`**: all future work is published to the new `babak` repo (user-created, starts empty) through the established text-only snapshot path — full commit history and the vendored `game/addons/gut/` stay in the working repo; CI restores GUT 9.3.0 from upstream on every run. Fixed along the way: the CI workflow lived at `game/.github/workflows/ci.yml`, which GitHub Actions can never see (workflows are only discovered under the **repo-root** `.github/workflows/`) — it is now at the root, badge added to the README; stale duplicates `game/README.md` (241-test era) and `game/RESTORE-GUT-ADDON.md` (228-test era) deleted, root docs consolidated (correct 285-test expectations, one-shot restore command, current controls table: WASD move / arrow-key fire / Shift dash / G god mode).

## Definition of done (every task)

1. Implementation matches ARCHITECTURE.md and CODING_STANDARDS.md.
2. GUT tests written and passing headlessly.
3. `tools/godot --path game --headless --import` produces no script errors.
4. Documentation updated where behavior changed.
5. Task Completion Report posted.
