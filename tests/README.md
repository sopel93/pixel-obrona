# Godot regression tests

The workflow validates the project import and main-scene headless startup before running independent regression scripts.

- `test_enemy_behaviors.gd`: blob split and healer support.
- `test_tower_interactions.gd`: upgrade cost/power, level cap, invalid indexes and sale refund. Runs synchronously from SceneTree initialization.
- `test_tower_panel.gd`: contextual panel visibility, layout, upgrade and sale.
- `test_art_assets.gd`: import dimensions and bounds of character/tower and biome SVG atlases.

All test scripts run through Godot 4.4.1 in headless mode. CI is not a substitute for checking visuals and touch behavior on a physical Android device.