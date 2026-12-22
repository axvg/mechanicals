package main

import "core:math"
import "core:math/linalg"

MAX_WHEELS :: 24
MAX_LINKS :: MAX_WHEELS * (MAX_WHEELS - 1) / 2 + MAX_WHEELS
NO_WHEEL :: -1
MOTOR_TORQUE :: 200
TOUCH_TOLERANCE :: 0.01

// Teeth and belts stick out by up to 1 unit on each wheel.
WHEEL_CLEARANCE :: 2

Point :: [2]f64

Wheel_Kind :: enum {
	Gear,
	Pulley,
}

Wheel :: struct {
	kind:      Wheel_Kind,
	position:  Point,
	radius:    f64,
	has_motor: bool,
}

// Wheel number i turns with shaft number i.
Machine :: struct {
	wheels:       [MAX_WHEELS]Wheel,
	shafts:       [MAX_WHEELS]Shaft,
	wheel_count:  int,
	links:        [MAX_LINKS]Rim_Link,
	link_count:   int,
	belts:        [MAX_WHEELS]Belt,
	belt_count:   int,
	toolbox_kind: Wheel_Kind,
}

step_machine :: proc(machine: ^Machine, motors_on: bool, loose_wheel := NO_WHEEL) {
	for wheel, i in machine.wheels[:machine.wheel_count] {
		powered := wheel.has_motor && motors_on && i != loose_wheel
		machine.shafts[i].torque = powered ? MOTOR_TORQUE : 0
	}
	step_physics(machine.shafts[:machine.wheel_count], machine.links[:machine.link_count])
}

add_wheel :: proc(machine: ^Machine, wheel: Wheel) -> (index: int, added: bool) {
	if machine.wheel_count == MAX_WHEELS {
		return NO_WHEEL, false
	}
	index = machine.wheel_count
	machine.wheels[index] = wheel
	machine.shafts[index] = {inertia = disc_inertia(wheel.radius)}
	machine.wheel_count += 1
	return index, true
}

// Joins a pulley to the nearest other pulley.
add_belt :: proc(machine: ^Machine, pulley: int) {
	nearest := NO_WHEEL
	for wheel, i in machine.wheels[:machine.wheel_count] {
		if i == pulley || wheel.kind != .Pulley {
			continue
		}
		if nearest == NO_WHEEL ||
		   gap_between(machine.wheels[pulley], wheel) < gap_between(machine.wheels[pulley], machine.wheels[nearest]) {
			nearest = i
		}
	}
	if nearest != NO_WHEEL {
		machine.belts[machine.belt_count] = {nearest, pulley}
		machine.belt_count += 1
	}
}

// The last wheel takes the place of the removed wheel. Its belts are removed too.
remove_wheel :: proc(machine: ^Machine, index: int) {
	machine.wheel_count -= 1
	kept := 0
	for belt in machine.belts[:machine.belt_count] {
		if belt.a == index || belt.b == index {
			continue
		}
		machine.belts[kept] = {
			belt.a == machine.wheel_count ? index : belt.a,
			belt.b == machine.wheel_count ? index : belt.b,
		}
		kept += 1
	}
	machine.belt_count = kept
	machine.wheels[index] = machine.wheels[machine.wheel_count]
	machine.shafts[index] = machine.shafts[machine.wheel_count]
	connect_wheels(machine)
}

// Links gears that touch and pulleys with a belt.
// A loose wheel is in the hand and has no links.
connect_wheels :: proc(machine: ^Machine, loose_wheel := NO_WHEEL) {
	machine.link_count = 0
	for a in 0 ..< machine.wheel_count {
		for b in a + 1 ..< machine.wheel_count {
			if a == loose_wheel || b == loose_wheel || !gears_touch(machine.wheels[a], machine.wheels[b]) {
				continue
			}
			add_link(machine, a, b, machine.wheels[b].radius)
		}
	}
	for belt in machine.belts[:machine.belt_count] {
		if belt.a != loose_wheel && belt.b != loose_wheel {
			add_link(machine, belt.a, belt.b, -machine.wheels[belt.b].radius)
		}
	}
}

add_link :: proc(machine: ^Machine, driver, driven: int, driven_radius: f64) {
	link := Rim_Link {
		driver        = driver,
		driven        = driven,
		driver_radius = machine.wheels[driver].radius,
		driven_radius = driven_radius,
	}
	link.start_offset = rim_offset(machine.shafts[driver], machine.shafts[driven], link)
	machine.links[machine.link_count] = link
	machine.link_count += 1
}

// Connects a wheel after a move and turns its neighbors until the teeth fit.
place_wheel :: proc(machine: ^Machine, placed: int) {
	turn_to_fit_neighbor(machine, placed)

	reached: [MAX_WHEELS]bool
	queue: [MAX_WHEELS]int
	queue[0] = placed
	reached[placed] = true
	queue_length := 1
	for i := 0; i < queue_length; i += 1 {
		current := queue[i]
		for next in 0 ..< machine.wheel_count {
			if reached[next] || !gears_touch(machine.wheels[current], machine.wheels[next]) {
				continue
			}
			turn_to_fit(machine, current, next)
			reached[next] = true
			queue[queue_length] = next
			queue_length += 1
		}
	}
	connect_wheels(machine)
}

turn_to_fit_neighbor :: proc(machine: ^Machine, index: int) {
	for other in 0 ..< machine.wheel_count {
		if other != index && gears_touch(machine.wheels[index], machine.wheels[other]) {
			turn_to_fit(machine, other, index)
			return
		}
	}
}

// Turns one gear by less than one tooth, so its gap meets a tooth of the fixed gear.
turn_to_fit :: proc(machine: ^Machine, fixed, moving: int) {
	error := tooth_fit_error(machine^, fixed, moving)
	machine.shafts[moving].angle += error * math.TAU / f64(gear_teeth(machine.wheels[moving].radius))
}

// Zero is a perfect fit. The unit is one tooth, from -0.5 to 0.5.
tooth_fit_error :: proc(machine: Machine, a, b: int) -> f64 {
	line := machine.wheels[b].position - machine.wheels[a].position
	direction := math.atan2(line.y, line.x)
	teeth_a := (direction - machine.shafts[a].angle) * f64(gear_teeth(machine.wheels[a].radius)) / math.TAU
	teeth_b := (direction + math.PI - machine.shafts[b].angle) * f64(gear_teeth(machine.wheels[b].radius)) / math.TAU
	error := teeth_a + teeth_b - 0.5
	return error - math.round(error)
}

gears_touch :: proc(a, b: Wheel) -> bool {
	return a.kind == .Gear && b.kind == .Gear && abs(gap_between(a, b)) < TOUCH_TOLERANCE
}

gap_between :: proc(a, b: Wheel) -> f64 {
	return linalg.distance(a.position, b.position) - a.radius - b.radius
}

// A wheel is blocked when it hits another wheel in the wrong place.
wheel_is_blocked :: proc(machine: Machine, index: int) -> bool {
	wheels := machine.wheels
	for other in 0 ..< machine.wheel_count {
		if other == index || gears_touch(wheels[index], wheels[other]) {
			continue
		}
		if gap_between(wheels[index], wheels[other]) < WHEEL_CLEARANCE - TOUCH_TOLERANCE {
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
