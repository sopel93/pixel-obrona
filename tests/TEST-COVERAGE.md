# Regression test coverage

The CI suite intentionally keeps three independent test scripts:

- Enemy behavior tests cover blob splitting and healer support.
- Tower panel tests cover the user-facing upgrade/sale flow and important edge cases.
- Art asset tests cover SVG import, atlas dimensions, region bounds and runtime sprite proportions.

The former standalone tower-interaction test was removed because it duplicated the panel test and its headless runner did not terminate reliably. The meaningful cases were moved into `test_tower_panel.gd`.

The workflow is triggered by pull-request updates only. This avoids launching a second copy of the same Godot validation on every push to the PR branch. A concurrency group keeps the newest PR validation and cancels superseded runs where GitHub Actions permits it. Each command and the overall job have timeouts.

Do not remove the edge-case assertions in `test_tower_panel.gd` when reorganizing the suite.
