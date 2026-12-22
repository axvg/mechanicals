package main

import "core:math"
import "core:math/linalg"
import "core:testing"

@(test)
belt_turns_both_pulleys_the_same_way :: proc(t: ^testing.T) {
	machine: Machine
	add_open_belt(&machine)
	run_machine(&machine, seconds = 2)
	testing.expect(t, machine.shafts[0].speed > 0.1)
	testing.expect(t, abs(machine.shafts[0].speed - machine.shafts[1].speed) < 1e-6)
}

@(test)
belt_path_is_closed_and_even :: proc(t: ^testing.T) {
	PARTS :: 1000
	path := make_belt_path({position = {-20, 5}, radius = 15}, {position = {18, -9}, radius = 9})
	step := path.length / PARTS
	for i in 0 ..< PARTS {
		from, to := belt_point(path, step * f64(i)), belt_point(path, step * f64(i + 1))
		testing.expect(t, abs(linalg.distance(from, to) - step) < 0.001)
	}

	equal := make_belt_path({position = {0, 0}, radius = 9}, {position = {0, 30}, radius = 9})
	testing.expect(t, abs(equal.length - (60 + 18 * math.PI)) < 1e-9)
}

@(test)
new_pulley_gets_a_belt :: proc(t: ^testing.T) {
	machine: Machine
	add_open_belt(&machine)
	editor := Editor{selected = NO_WHEEL}
	view := make_view(1280, 720)

	drag(&editor, &machine, view, toolbox_slot(view, 2), to_screen(view, {33, 15}))
	testing.expect_value(t, machine.belt_count, 2)
	testing.expect_value(t, machine.belts[1], Belt{1, 2})
	run_machine(&machine, seconds = 2)
	testing.expect(t, abs(9 * machine.shafts[0].speed - 15 * machine.shafts[2].speed) < 0.01)

	// The last pulley takes number 0 here, so its belt must follow.
	drag(&editor, &machine, view, to_screen(view, {0, -15}), toolbox_slot(view, 0))
	testing.expect_value(t, machine.wheel_count, 2)
	testing.expect_value(t, machine.belt_count, 1)
	testing.expect_value(t, machine.belts[0], Belt{1, 0})
}
