package main

STEP_SECONDS :: 1.0 / 120.0
DRAG :: 0.5
DRIFT_CORRECTION :: 0.2
SOLVER_PASSES :: 10

Shaft :: struct {
	angle:   f64,
	speed:   f64,
	torque:  f64,
	inertia: f64,
}

Gear_Pair :: struct {
	driver:        int,
	driven:        int,
	driver_radius: f64,
	driven_radius: f64,
	start_offset:  f64,
}

step_physics :: proc(shafts: []Shaft, pairs: []Gear_Pair) {
	for &shaft in shafts {
		apply_torque_and_drag(&shaft)
	}
	for _ in 0 ..< SOLVER_PASSES {
		for pair in pairs {
			keep_teeth_together(&shafts[pair.driver], &shafts[pair.driven], pair)
		}
	}
	for &shaft in shafts {
		shaft.angle += shaft.speed * STEP_SECONDS
	}
}

apply_torque_and_drag :: proc(shaft: ^Shaft) {
	acceleration := shaft.torque / shaft.inertia
	shaft.speed += acceleration * STEP_SECONDS
	shaft.speed /= 1 + DRAG * STEP_SECONDS
}

// The gears push each other with one equal force where the teeth touch.
// The force makes both rims move at the same speed.
keep_teeth_together :: proc(driver, driven: ^Shaft, pair: Gear_Pair) {
	rim_speed_error := pair.driver_radius * driver.speed + pair.driven_radius * driven.speed
	rim_position_error := rim_offset(driver^, driven^, pair) - pair.start_offset
	error := rim_speed_error + DRIFT_CORRECTION * rim_position_error / STEP_SECONDS

	driver_response := pair.driver_radius / driver.inertia
	driven_response := pair.driven_radius / driven.inertia
	push := -error / (pair.driver_radius * driver_response + pair.driven_radius * driven_response)

	driver.speed += push * driver_response
	driven.speed += push * driven_response
}

rim_offset :: proc(driver, driven: Shaft, pair: Gear_Pair) -> f64 {
	return pair.driver_radius * driver.angle + pair.driven_radius * driven.angle
}
