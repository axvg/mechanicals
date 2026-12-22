package main

import "core:math"
import "core:math/linalg"

GRID_CELL :: 3
SNAP_DISTANCE :: 3
DRAG_START_PIXELS :: 8
TOOLBOX_SLOT_WIDTH :: 120

// Each radius is a multiple of the grid cell, so wheels in a row fit the grid.
TOOLBOX_RADII :: [4]f64{9, 12, 15, 18}

Pointer :: struct {
	position: Point,
	pressed:  bool,
	released: bool,
}

Editor :: struct {
	selected:     int,
	dragging:     bool,
	is_new:       bool,
	press_point:  Point,
	grab_offset:  Point,
	old_position: Point,
}

update_editor :: proc(editor: ^Editor, machine: ^Machine, view: View, pointer: Pointer) {
	if pointer.pressed && editor.selected == NO_WHEEL {
		select_wheel(editor, machine, view, pointer.position)
	}
	if editor.selected == NO_WHEEL {
		return
	}
	drag_wheel(editor, machine, view, pointer.position)
	if pointer.released {
		release_wheel(editor, machine, view, pointer.position)
	}
}

select_wheel :: proc(editor: ^Editor, machine: ^Machine, view: View, position: Point) {
	point := to_machine(view, position)
	if radius, found := toolbox_wheel_at(view, position); found {
		if index, added := add_wheel(machine, {kind = machine.toolbox_kind, position = point, radius = radius}); added {
			editor^ = {selected = index, dragging = true, is_new = true}
		}
		return
	}
	for wheel, i in machine.wheels[:machine.wheel_count] {
		if linalg.distance(wheel.position, point) <= wheel.radius + 1 {
			editor^ = {
				selected     = i,
				press_point  = position,
				grab_offset  = wheel.position - point,
				old_position = wheel.position,
			}
			return
		}
	}
}

drag_wheel :: proc(editor: ^Editor, machine: ^Machine, view: View, position: Point) {
	if !editor.dragging {
		if linalg.distance(position, editor.press_point) < DRAG_START_PIXELS {
			return
		}
		editor.dragging = true
		machine.shafts[editor.selected].speed = 0
		connect_wheels(machine, loose_wheel = editor.selected)
	}
	wanted := to_machine(view, position) + editor.grab_offset
	machine.wheels[editor.selected].position = snap_position(machine, editor.selected, wanted)
	turn_to_fit_neighbor(machine, editor.selected)
}

release_wheel :: proc(editor: ^Editor, machine: ^Machine, view: View, position: Point) {
	index := editor.selected
	wheel := &machine.wheels[index]
	blocked := wheel_is_blocked(machine^, index)

	if !editor.dragging {
		wheel.has_motor = !wheel.has_motor
	} else if over_toolbox(view, position) || (blocked && editor.is_new) {
		remove_wheel(machine, index)
	} else {
		if blocked {
			wheel.position = editor.old_position
		}
		if editor.is_new && wheel.kind == .Pulley {
			add_belt(machine, index)
		}
		place_wheel(machine, index)
	}
	editor^ = {selected = NO_WHEEL}
}

// Prefers a grid point. A gear near another gear moves to where the teeth meet.
snap_position :: proc(machine: ^Machine, index: int, wanted: Point) -> Point {
	gear := machine.wheels[index]
	gear.position = {math.round(wanted.x / GRID_CELL), math.round(wanted.y / GRID_CELL)} * GRID_CELL
	grid_position := gear.position

	best_position := grid_position
	best_gap := f64(SNAP_DISTANCE)
	for other, i in machine.wheels[:machine.wheel_count] {
		if i == index || gear.kind != .Gear || other.kind != .Gear {
			continue
		}
		gear.position = grid_position
		if gears_touch(gear, other) {
			return grid_position
		}
		gear.position = wanted
		gap := gap_between(gear, other)
		if abs(gap) < best_gap {
			best_gap = abs(gap)
			direction := linalg.normalize0(wanted - other.position)
			best_position = wanted - direction * gap
		}
	}
	return best_position
}

toolbox_slot :: proc(view: View, slot: int) -> Point {
	slot_count := f64(len(TOOLBOX_RADII))
	slot_width := min(TOOLBOX_SLOT_WIDTH, view.width / slot_count)
	left := view.width / 2 - slot_width * slot_count / 2
	return {left + slot_width * (f64(slot) + 0.5), view.height - TOOLBOX_HEIGHT / 2}
}

toolbox_wheel_at :: proc(view: View, position: Point) -> (radius: f64, found: bool) {
	half_width := (toolbox_slot(view, 1).x - toolbox_slot(view, 0).x) / 2
	for slot_radius, i in TOOLBOX_RADII {
		if over_toolbox(view, position) && abs(position.x - toolbox_slot(view, i).x) < half_width {
			return slot_radius, true
		}
	}
	return 0, false
}

over_toolbox :: proc(view: View, position: Point) -> bool {
	return position.y > view.height - TOOLBOX_HEIGHT
}
