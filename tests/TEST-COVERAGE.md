# Regression coverage note

Tower upgrade and sale behavior is covered in two layers:

- `test_tower_panel.gd` exercises the production UI buttons, selected tower state, level cap, upgrade spending and sale refund. It also checks negative/out-of-range indexes and insufficient gold.
- `test_tower_interactions.gd` remains as a focused standalone regression script, but is not part of the CI sequence because its headless process did not terminate reliably in the runner. The equivalent edge cases are included in the panel test that is run by CI.

Do not remove the panel test's edge-case assertions when changing the test layout.