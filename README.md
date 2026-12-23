# eh

A small universe to leave running. Phase one: dust becomes a star, planets and moons.

Made with Godot 4.8. Open `project.godot` in the editor and press Play.

- `docs/INTERFACE.md`: how the parts fit
- `web/build.sh`: makes the browser version in `out/`

Checks:

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/rules_test.gd    # plays whole universes
node web/same_everywhere.js                                     # same result here and in a browser
```
