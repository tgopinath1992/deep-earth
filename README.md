# Deep Earth

Dig from the topsoil to the centre of the Earth, 6,371 km down. An incremental game built on the planet's real layers.

![Deep Earth](documentation/cover.webp)

- Tap the rock, hit glowing spots, throw dynamite, then let the rig and its machines dig for you.
- Turn ores into permanent parts. Keep the rig cool below 35 km.
- Fill a museum with 16 finds, each with a true fact.
- Reach the mantle and bring core crystals home to dive again, faster.

Status: [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md). Test builds: Actions tab > Build > Artifacts.

## Controls

| | Touch or mouse | Keyboard |
|---|---|---|
| Dig | Tap or hold the rock | Space |
| Dynamite | Dynamite button | B |
| Tabs | Tap | 1 to 5 |

## Develop

Godot 4.7.2. Everything also runs in GitHub Actions or a Codespace.

    godot --headless --path . --import
    godot --headless --path . -s tests/run_tests.gd        # rules, content and pacing
    godot --headless --path . res://tests/smoke.tscn       # opens every screen
    godot --headless --path . -s tools/balance.gd -- hp_growth=1.14   # try other numbers

- `scripts/game.gd`: all rules, no drawing. `scripts/world.gd`: the shaft. `scripts/main.gd`: panels and saving.
- `configurations/game.json`: every number in the game.
- `addons/bt_engine`: the shared engine, pinned by `engine.lock`. Change it in its own repository.

Branches: `feature/*` and `fix/*` into `develop`, then `main`.
In the game, A switches the autopilot and S changes the speed. Drag to turn the 3D view. The models are made by `tools/build_models.py` (Blender, `-b --factory-startup -P`) into `assets/models.bin`.

