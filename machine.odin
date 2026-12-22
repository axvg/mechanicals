package main

import "core:math"
import "core:math/linalg"

MAX_GEARS :: 24
MAX_PAIRS :: MAX_GEARS * (MAX_GEARS - 1) / 2
NO_GEAR :: -1
MOTOR_TORQUE :: 200
TOUCH_TOLERANCE :: 0.01

// Teeth stick out by 1 unit on each gear.
TOOTH_CLEARANCE :: 2

Point :: [2]f64

Gear :: struct {
	position:  Point,
	teeth:     int,
	has_motor: bool,
}

// Gear number i turns with shaft number i.
Machine :: struct {
	gears:      [MAX_GEARS]Gear,
	shafts:     [MAX_GEARS]Shaft,
	gear_count: int,
	pairs:      [MAX_PAIRS]Gear_Pair,
	pair_count: int,
}

step_machine :: proc(machine: ^Machine, motors_on: bool, loose_gear := NO_GEAR) {
	for gear, i in machine.gears[:machine.gear_count] {
		powered := gear.has_motor && motors_on && i != loose_gear
		machine.shafts[i].torque = powered ? MOTOR_TORQUE : 0
	}
	step_physics(machine.shafts[:machine.gear_count], machine.pairs[:machine.pair_count])
}

add_gear :: proc(machine: ^Machine, gear: Gear) -> (index: int, added: bool) {
	if machine.gear_count == MAX_GEARS {
		return NO_GEAR, false
	}
	index = machine.gear_count
	machine.gears[index] = gear
	machine.shafts[index] = {inertia = disc_inertia(gear_radius(gear.teeth))}
	machine.gear_count += 1
	return index, true
}

// The last gear takes the place of the removed gear.
remove_gear :: proc(machine: ^Machine, index: int) {
	machine.gear_count -= 1
	machine.gears[index] = machine.gears[machine.gear_count]
	machine.shafts[index] = machine.shafts[machine.gear_count]
	connect_gears(machine)
}

// Finds all gears that touch. A loose gear is in the hand and touches nothing.
connect_gears :: proc(machine: ^Machine, loose_gear := NO_GEAR) {
	machine.pair_count = 0
	for a in 0 ..< machine.gear_count {
		for b in a + 1 ..< machine.gear_count {
			if a == loose_gear || b == loose_gear || !gears_touch(machine.gears[a], machine.gears[b]) {
				continue
			}
			pair := Gear_Pair {
				driver        = a,
				driven        = b,
				driver_radius = gear_radius(machine.gears[a].teeth),
				driven_radius = gear_radius(machine.gears[b].teeth),
			}
			pair.start_offset = rim_offset(machine.shafts[a], machine.shafts[b], pair)
			machine.pairs[machine.pair_count] = pair
			machine.pair_count += 1
		}
	}
}

// Connects a gear after a move and turns its neighbors until the teeth fit.
place_gear :: proc(machine: ^Machine, placed: int) {
	turn_to_fit_neighbor(machine, placed)

	reached: [MAX_GEARS]bool
	queue: [MAX_GEARS]int
	queue[0] = placed
	reached[placed] = true
	queue_length := 1
	for i := 0; i < queue_length; i += 1 {
		current := queue[i]
		for next in 0 ..< machine.gear_count {
			if reached[next] || !gears_touch(machine.gears[current], machine.gears[next]) {
				continue
			}
			turn_to_fit(machine, current, next)
			reached[next] = true
			queue[queue_length] = next
			queue_length += 1
		}
	}
	connect_gears(machine)
}

turn_to_fit_neighbor :: proc(machine: ^Machine, index: int) {
	for other in 0 ..< machine.gear_count {
		if other != index && gears_touch(machine.gears[index], machine.gears[other]) {
			turn_to_fit(machine, other, index)
			return
		}
	}
}

// Turns one gear by less than one tooth, so its gap meets a tooth of the fixed gear.
turn_to_fit :: proc(machine: ^Machine, fixed, moving: int) {
	error := tooth_fit_error(machine^, fixed, moving)
	machine.shafts[moving].angle += error * math.TAU / f64(machine.gears[moving].teeth)
}

// Zero is a perfect fit. The unit is one tooth, from -0.5 to 0.5.
tooth_fit_error :: proc(machine: Machine, a, b: int) -> f64 {
	line := machine.gears[b].position - machine.gears[a].position
	direction := math.atan2(line.y, line.x)
	teeth_a := (direction - machine.shafts[a].angle) * f64(machine.gears[a].teeth) / math.TAU
	teeth_b := (direction + math.PI - machine.shafts[b].angle) * f64(machine.gears[b].teeth) / math.TAU
	error := teeth_a + teeth_b - 0.5
	return error - math.round(error)
}

gears_touch :: proc(a, b: Gear) -> bool {
	return abs(gap_between(a, b)) < TOUCH_TOLERANCE
}

gap_between :: proc(a, b: Gear) -> f64 {
	return linalg.distance(a.position, b.position) - gear_radius(a.teeth) - gear_radius(b.teeth)
}

// A gear is blocked when its teeth hit another gear in the wrong place.
gear_is_blocked :: proc(machine: Machine, index: int) -> bool {
	gears := machine.gears
	for other in 0 ..< machine.gear_count {
		if other == index || gears_touch(gears[index], gears[other]) {
			continue
		}
		if gap_between(gears[index], gears[other]) < TOOTH_CLEARANCE - TOUCH_TOLERANCE {
			return true
		}
	}
	return false
}

disc_inertia :: proc(radius: f64) -> f64 {
	DENSITY :: 0.01
	mass := DENSITY * radius * radius
	return mass * radius * radius / 2
}
