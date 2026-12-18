# The Epic of Little Babak — The Ledger of Kings

[![CI](https://github.com/AliGhamar/babak/actions/workflows/ci.yml/badge.svg)](https://github.com/AliGhamar/babak/actions/workflows/ci.yml)

A room-based roguelike twin-stick shooter built with **Godot 4.3 / GDScript**,
crossed with the *Shahnameh* and a bureaucratic afterlife: the Under-Shahnameh
archive erases the epic's tragedies as "unauthorized content", and village boy
Babak reenacts the stories to restore the pages — before **The Auditor of
Form 7-B** files him under "pending".

> *The Binding of Isaac* meets the *Shahnameh*. Sacred epic, domestic chores,
> tax-form farce.

## Status

Development is milestone-driven with a full GUT test suite running headless
after every feature. Completed so far:

| Milestone | Content |
| --- | --- |
| 0.1–0.2 | Project scaffold, CI, GameStateManager + SaveManager autoloads |
| 0.3 | Player core (movement, clay-jug hearts, hurtbox, pomegranate-seed tears) |
| 0.4 | Enemy framework + first kill loop (tear → Div death) |
| 0.5 | Room system (data-driven rooms, doors, clear detection, reward tables) |
| 0.6 | Floor system (FloorMap generation, door-walk transitions, next-page choice) |
| 0.7 | Prologue: **The Auditor of Form 7-B** boss (paperwork waves), dash, meta-unlocks, first Verses |
| 0.8–0.9 | Manuscript UI theme + HUD, pause flow, `GameLogger` |
| 0.10 | **Floor 1 — Zahhak's Kitchens**: conveyor hazard, brain-bread props, boss **The Twin Serpents**, Forge stub chained |
| 0.11 | **Playable run flow**: title screen, page-turn choice, torn-page game over, victory — F5 plays; mouse aim + hold-to-fire |
| 0.12 | **Camera & readable rooms**: fixed-room CameraRig, parchment floors + ink walls render, CI working-directory fix |
| 0.13 | **Playability polish**: room geometry actually renders (polygon regression fix), WASD + arrow-key twin-stick fire, tear momentum (inherit + acceleration), floor minimap, weight-based soft enemy push (no trapping), god mode (G), v1.0 art backlog |
| 0.13.1 | **Repo migration to `AliGhamar/babak`**: CI workflow moved to the repo-root `.github/workflows/` (GitHub Actions previously never saw it inside `game/`), stale duplicate docs consolidated |
| 0.14 | **Floor 2 — Kaveh's Forge**: forge-anvil hazard (neutral sparks), boss **The Brain-Tax Collector** (levy assessments, tax brackets, assessor summons), **Kaveh's Apron** unlock |

Current test suite: **324 tests / 3,424 assertions, all passing headless**.

## Layout

```
game/                  # the Godot 4.3 project (open this folder in Godot)
  docs/                # AGENTS, GAME_DESIGN, ARCHITECTURE, CODING_STANDARDS, TASKS, TESTING, CHANGELOG
  scripts/             # gameplay logic (components, managers, actors, levels, resources)
  scenes/  resources/  # scenes and data-driven .tres content (rooms, floors, enemies, verses)
  tests/               # GUT unit + integration suites
  addons/gut/          # GUT 9.3.0 testing framework (see RESTORE-GUT-ADDON.md)
.github/               # CI: headless import + full GUT run
```

## Playing

The build is a playable vertical slice: title → prologue (The Cracked
Manuscript, boss **The Auditor of Form 7-B**) → turn the page → Zahhak's
Kitchens (boss **The Twin Serpents** — manage the brain-bread conveyor) →
Kaveh's Forge → victory screen; dying tears the page (game over with
run stats).

1. Open `game/` in **Godot 4.3** (no extra plugins needed to play).
2. Press **F5** (main scene is `scenes/main.tscn`).

Controls:

| Action | Keys |
| --- | --- |
| Move | WASD |
| Fire pomegranate-seed tears | Arrow keys or Space (hold to keep firing; diagonals supported) |
| Dash | Shift |
| God mode (testing) | G |
| Pause | Esc |

## Running the tests

Run the suite headlessly:

```bash
godot --path game --headless --import          # first import
godot --path game --headless -s addons/gut/gut_cmdln.gd \
       -gdir=res://tests/unit,res://tests/integration -ginclude_subdirs -gexit
```

`game/addons/gut/` is vendored in the working repository but excluded from
the published GitHub snapshot `AliGhamar/babak` (it embeds binary font/icon
assets); see [RESTORE-GUT-ADDON.md](RESTORE-GUT-ADDON.md) to restore it in
one step — CI does the same before running the suite.

## Documentation

Start with `game/docs/GAME_DESIGN.md` (the accepted design: 8 floors / 3 acts
+ prologue, patrons, Verses) and `game/docs/ARCHITECTURE.md` (layering rules,
collision scheme, room/floor flow). `game/docs/TASKS.md` tracks the backlog.
