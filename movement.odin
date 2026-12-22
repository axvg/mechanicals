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

add_spur_gears :: proc(machine: ^Machine) {
	add_gear(machine, {position = {-15, 0}, teeth = 24, has_motor = true})
	driven, _ := add_gear(machine, {position = {12, 0}, teeth = 30})
	place_gear(machine, driven)
}
