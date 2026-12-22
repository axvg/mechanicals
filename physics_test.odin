package main

import "core:math"
import "core:testing"

@(test)
driven_gear_follows_the_driver :: proc(t: ^testing.T) {
	shafts, _ := run_two_gears(seconds = 2)
	driver, driven := shafts[0], shafts[1]

	// The driven gear is two times larger, so it turns at half speed.
	testing.expect(t, driver.speed > 0)
	testing.expect(t, abs(driver.speed + 2 * driven.speed) < 1e-6)
	testing.expect(t, abs(driver.angle + 2 * driven.angle) < 1e-6)
}

@(test)
motor_speed_matches_the_formula :: proc(t: ^testing.T) {
	seconds := 2.0
	shafts, torque := run_two_gears(seconds)

	// The motor also feels the driven gear: 2 + 8 / 2^2 = 4.
	total_inertia := 4.0
	top_speed := torque / (total_inertia * DRAG)
	expected := top_speed * (1 - math.exp(-DRAG * seconds))

	testing.expectf(t, abs(shafts[0].speed - expected) < 0.01 * expected, "speed is %v, expected %v", shafts[0].speed, expected)
}

run_two_gears :: proc(seconds: f64) -> (shafts: [2]Shaft, torque: f64) {
	torque = 10
	shafts = {{torque = torque, inertia = 2}, {inertia = 8}}
	pairs := [1]Gear_Pair{{driver = 0, driven = 1, driver_radius = 1, driven_radius = 2}}
	for _ in 0 ..< int(seconds / STEP_SECONDS) {
		step_physics(shafts[:], pairs[:])
	}
	return
}
