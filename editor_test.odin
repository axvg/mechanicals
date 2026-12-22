package main

import "core:math/linalg"
import "core:testing"

@(test)
gear_from_toolbox_turns_with_the_machine :: proc(t: ^testing.T) {
	machine, editor, view := test_machine()
	run_machine(&machine, seconds = 1)

	// Drop close to the driven gear, but not on the exact place.
	drag(&editor, &machine, view, toolbox_slot(view, 0), to_screen(view, {13, -23}))
	testing.expect_value(t, machine.wheel_count, 3)
	testing.expect_value(t, machine.link_count, 2)
	testing.expect(t, abs(tooth_fit_error(machine, 1, 2)) < 1e-6)

	run_machine(&machine, seconds = 2)
	testing.expect(t, machine.shafts[2].speed > 0.1)
	testing.expect(t, abs(tooth_fit_error(machine, 0, 1)) < 1e-3)
	testing.expect(t, abs(tooth_fit_error(machine, 1, 2)) < 1e-3)
}

@(test)
gear_on_a_diagonal_fits :: proc(t: ^testing.T) {
	machine, editor, view := test_machine()
	run_machine(&machine, seconds = 0.7)
	drag(&editor, &machine, view, toolbox_slot(view, 2), to_screen(view, {-33, 20}))
	testing.expect_value(t, machine.link_count, 2)
	testing.expect(t, abs(tooth_fit_error(machine, 0, 2)) < 1e-6)
}

@(test)
gear_over_toolbox_is_removed :: proc(t: ^testing.T) {
	machine, editor, view := test_machine()
	drag(&editor, &machine, view, to_screen(view, {12, 0}), toolbox_slot(view, 0))
	testing.expect_value(t, machine.wheel_count, 1)
	testing.expect_value(t, machine.link_count, 0)
}

@(test)
blocked_gear_goes_back :: proc(t: ^testing.T) {
	machine, editor, view := test_machine()
	drag(&editor, &machine, view, to_screen(view, {12, 0}), to_screen(view, {-13, 0}))
	testing.expect_value(t, machine.wheels[1].position, Point{12, 0})
	testing.expect_value(t, machine.link_count, 1)

	drag(&editor, &machine, view, toolbox_slot(view, 0), to_screen(view, {-13, 0}))
	testing.expect_value(t, machine.wheel_count, 2)
}

@(test)
click_changes_the_motor :: proc(t: ^testing.T) {
	machine, editor, view := test_machine()
	point := to_screen(view, {12, 0})
	drag(&editor, &machine, view, point, point)
	testing.expect(t, machine.wheels[1].has_motor)
	testing.expect_value(t, machine.link_count, 1)
}

@(test)
three_gears_in_a_ring_lock :: proc(t: ^testing.T) {
	machine: Machine
	add_wheel(&machine, {position = {0, 0}, radius = 12, has_motor = true})
	add_wheel(&machine, {position = {24, 0}, radius = 12})
	add_wheel(&machine, {position = {12, 12 * linalg.SQRT_THREE}, radius = 12})
	connect_wheels(&machine)
	testing.expect_value(t, machine.link_count, 3)

	run_machine(&machine, seconds = 3)
	testing.expectf(t, abs(machine.shafts[0].speed) < 0.01, "speed is %v", machine.shafts[0].speed)
}

test_machine :: proc() -> (machine: Machine, editor: Editor, view: View) {
	add_spur_gears(&machine)
	return machine, {selected = NO_WHEEL}, make_view(1280, 720)
}

drag :: proc(editor: ^Editor, machine: ^Machine, view: View, from, to: Point) {
	update_editor(editor, machine, view, {position = from, pressed = true})
	update_editor(editor, machine, view, {position = to})
	update_editor(editor, machine, view, {position = to, released = true})
}

run_machine :: proc(machine: ^Machine, seconds: f64) {
	for _ in 0 ..< int(seconds / STEP_SECONDS) {
		step_machine(machine, motors_on = true)
	}
}
