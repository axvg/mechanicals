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

// Two gears that touch, or two pulleys with a belt that does not slip.
// Gears turn in opposite directions. For a belt, driven_radius is negative.
Rim_Link :: struct {
	driver:        int,
	driven:        int,
	driver_radius: f64,
	driven_radius: f64,
	start_offset:  f64,
}

step_physics :: proc(shafts: []Shaft, links: []Rim_Link) {
	for &shaft in shafts {
		apply_torque_and_drag(&shaft)
	}
	for _ in 0 ..< SOLVER_PASSES {
		for link in links {
			keep_rims_together(&shafts[link.driver], &shafts[link.driven], link)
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

// The wheels push each other with one equal force at the rims.
// The force makes both rims move at the same speed.
keep_rims_together :: proc(driver, driven: ^Shaft, link: Rim_Link) {
	rim_speed_error := link.driver_radius * driver.speed + link.driven_radius * driven.speed
	rim_position_error := rim_offset(driver^, driven^, link) - link.start_offset
	error := rim_speed_error + DRIFT_CORRECTION * rim_position_error / STEP_SECONDS

	driver_response := link.driver_radius / driver.inertia
	driven_response := link.driven_radius / driven.inertia
	push := -error / (link.driver_radius * driver_response + link.driven_radius * driven_response)

	driver.speed += push * driver_response
	driven.speed += push * driven_response
}

rim_offset :: proc(driver, driven: Shaft, link: Rim_Link) -> f64 {
	return link.driver_radius * driver.angle + link.driven_radius * driven.angle
}
