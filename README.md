# eh

A small universe to leave running. Dust becomes a star, planets and moons, and on a few worlds something lives.

Made with Godot 4.8. Open `project.godot` in the editor and press Play.

- `docs/INTERFACE.md`: how the parts fit
- `web/build.sh`: makes the browser version in `out/`

Checks:

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/rules_test.gd    # plays whole universes
godot --headless --path . --script res://tests/life_test.gd     # how life goes, universe by universe
godot --headless --path . --script res://tests/old_saves_test.gd # universes from phase one play on unchanged
godot --headless --path . --script res://tests/species_test.gd  # no creature is told about untruly
node web/same_everywhere.js                                     # same result here and in a browser
```
