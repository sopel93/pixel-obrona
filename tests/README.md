# Godot regression tests

The pull-request workflow performs one validation sequence for the active PR. It imports/parses the project and starts the main scene headlessly before running three independent regression scripts.

- `test_enemy_behaviors.gd`: blob split into two mini enemies and healer support (range and maximum-health boundaries).
- `test_tower_panel.gd`: contextual panel state and layout, localized tower name, upgrade cost, level cap, insufficient gold, invalid indexes and sale.
- `test_art_assets.gd`: imports both SVG atlases, checks dimensions and sprite-region bounds, and verifies runtime sprite aspect ratio.

The former standalone `test_tower_interactions.gd` was removed because it duplicated tower-panel coverage and its headless runner did not terminate reliably. Its useful assertions are retained in `test_tower_panel.gd`.

All scripts run with Godot 4.8-stable in headless mode. CI does not replace visual, touch-control or gameplay checks on a physical Android device.
