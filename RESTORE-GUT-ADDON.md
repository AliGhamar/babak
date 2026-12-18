# Restoring the GUT test addon (`game/addons/gut/`)

GUT 9.3.0 (Godot Unit Test) is vendored in the working repository under
`game/addons/gut/`, but it is **excluded from the GitHub snapshot** (`babak`):
the addon embeds binary assets (12 font files, 7 icon PNGs, and a scene with
embedded font data) that cannot round-trip through the text-only publishing
path used for the published repository.

Without the addon the game code, docs and scenes are all complete — only the
test runner is missing. **CI restores it automatically** before running the
suite (see `.github/workflows/ci.yml`), so GitHub always tests against the
real GUT 9.3.0.

## Option A — one-shot CI-style restore (recommended)

The same command CI uses:

```bash
curl -sL -o gut.zip https://github.com/bitwes/gut/archive/refs/tags/v9.3.0.zip
unzip -q gut.zip
mkdir -p game/addons
cp -r gut-9.3.0/addons/gut game/addons/gut
```

## Option B — restore from the upstream release page

1. Download the GUT **9.3.0** addon from the upstream releases page:
   <https://github.com/bitwes/gut/releases>
2. Copy the `addons/gut/` folder from the release into `game/addons/gut/`.

## Verify

```bash
godot --path game --headless --import
godot --path game --headless -s addons/gut/gut_cmdln.gd \
       -gdir=res://tests -ginclude_subdirs -gexit
```

Expected: **324 tests / 3,424 assertions, all passing**.
