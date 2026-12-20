# Tower interaction regression coverage

The standalone `test_tower_interactions.gd` runner was removed because it duplicated coverage and had unreliable process termination in headless CI. Its meaningful cases are retained in `test_tower_panel.gd`, which instantiates the main PackedScene in the SceneTree and checks upgrade/sale behavior, maximum level, insufficient gold, invalid indexes, panel state and refund behavior.

The CI workflow now applies per-command timeouts and a job-level timeout so a future hang fails visibly instead of occupying a runner indefinitely.