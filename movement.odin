package main

import "core:math"

// One machine from the book.
// In the GIF, the first wheel rolls loop_distance and the picture looks the same again.
Movement :: struct {
	number:        int,
	title:         cstring,
	build:         proc(machine: ^Machine),
	loop_distance: f64,
	loop_seconds:  f64,
}

MOVEMENTS := [?]Movement {
	{number = 1, title = "1. Pulleys and open belt", build = add_open_belt, loop_distance = 9 * math.PI / 2, loop_seconds = 0.64},
	{number = 24, title = "24. Spur-gears", build = add_spur_gears, loop_distance = 30 * math.PI, loop_seconds = 5.2},
}

// An unknown number gives the first movement.
find_movement :: proc(number: int) -> Movement {
	for movement in MOVEMENTS {
		if movement.number == number {
			return movement
		}
	}
	return MOVEMENTS[0]
}

add_open_belt :: proc(machine: ^Machine) {
	machine.toolbox_kind = .Pulley
	add_wheel(machine, {kind = .Pulley, position = {0, -15}, radius = 9, has_motor = true})
	driven, _ := add_wheel(machine, {kind = .Pulley, position = {0, 15}, radius = 9})
	add_belt(machine, driven)
	connect_wheels(machine)
}

add_spur_gears :: proc(machine: ^Machine) {
	add_wheel(machine, {position = {-15, 0}, radius = 12, has_motor = true})
	driven, _ := add_wheel(machine, {position = {12, 0}, radius = 15})
	place_wheel(machine, driven)
}
