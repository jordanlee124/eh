extends SceneTree
## Checks the picture keeps up with the rules, with no screen.
## godot --headless --path . -s view/tests/view_test.gd

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_night()
	var view: SystemView = (load("res://view/system_view.tscn") as PackedScene).instantiate()
	root.add_child(view)
	await process_frame
	for from_seed: int in [1, 5, 7]:
		await _check_life(view, from_seed)
	print("view: all good" if failures == 0 else "view: %d failed" % failures)
	quit(mini(failures, 1))


func _expect(right: bool, what: String) -> void:
	if not right:
		failures += 1
		print("FAILED: ", what)


func _check_night() -> void:
	var keeper := ScreenKeeper.new()
	for hour: int in 24:
		_expect(keeper.is_night(hour) == (hour >= 22 or hour < 7), "night at %d" % hour)
	keeper.night_from = 1
	keeper.night_to = 5
	_expect(keeper.is_night(3) and not keeper.is_night(5) and not keeper.is_night(23), "night inside one day")
	keeper.free()


## Steps, long absences and a comet in flight, always drawing in between as the game does.
func _check_life(view: SystemView, from_seed: int) -> void:
	var universe: Universe = Universe.begin(from_seed, from_seed == 1)
	view.show_universe(universe)
	var before: String = Universe.replay(from_seed, from_seed == 1, [], 1500).digest()
	for i: int in 700:
		universe.step()
		view.draw_at(universe.clock.seconds() + 3.0)
	_match(view, universe, "after steps, seed %d" % from_seed)
	while universe.clock.step < 1500:
		universe.jump(mini(37, 1500 - universe.clock.step), false)
		view.draw_at(universe.clock.seconds())
	_expect(universe.digest() == before, "drawing must not change the universe, seed %d" % from_seed)
	universe.jump(0)
	_match(view, universe, "after an absence, seed %d" % from_seed)
	var target: Planet = universe.worlds()[0]
	_expect(universe.send(Nudge.comet(target.id)), "a comet can be sent")
	universe.step()
	view.draw_at(universe.clock.seconds())
	_expect(view._comets.size() == universe.comets.size() and not universe.comets.is_empty(), "the comet is drawn")
	universe.jump(200, false)
	view.draw_at(universe.clock.seconds())
	universe.jump(0)
	view.focus_on(target.id)
	view.draw_at(universe.clock.seconds() + 0.1)
	await process_frame


func _match(view: SystemView, universe: Universe, when: String) -> void:
	_expect(view.globes().size() == universe.planets.size() + universe.moons.size(), "a globe for every world and moon, " + when)
	for planet: Planet in universe.planets:
		_expect(view.globe(planet.id) != null and view.globe(planet.id).global_position.is_finite(), "planet %d is placed, %s" % [planet.id, when])
