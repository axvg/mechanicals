package main

import "core:math"
import rl "vendor:raylib"

PAPER :: rl.Color{255, 255, 255, 255}
INK :: rl.Color{17, 17, 17, 255}
DRIVER_COLOR :: rl.Color{224, 60, 49, 255}
DRIVEN_COLOR :: rl.Color{31, 95, 191, 255}

DRIVER_TEETH :: 24
DRIVEN_TEETH :: 30
MOTOR_TORQUE :: 200

// Space around the machine, in the same units as the gears.
VIEW_WIDTH :: 60
VIEW_HEIGHT :: 44

shafts: [2]Shaft
pairs: [1]Gear_Pair
motor_on: bool
unused_time: f64

start_app :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT, .MSAA_4X_HINT, .WINDOW_RESIZABLE})
	rl.InitWindow(1280, 720, "507 Mechanical Movements")

	driver_radius := gear_radius(DRIVER_TEETH)
	driven_radius := gear_radius(DRIVEN_TEETH)
	shafts = {{inertia = disc_inertia(driver_radius)}, {inertia = disc_inertia(driven_radius)}}
	pairs = {{driver = 0, driven = 1, driver_radius = driver_radius, driven_radius = driven_radius}}
	motor_on = true
}

update_app :: proc() {
	if rl.IsKeyPressed(.SPACE) || rl.IsMouseButtonPressed(.LEFT) {
		motor_on = !motor_on
	}
	run_physics(f64(rl.GetFrameTime()))
	draw_app()
}

// Physics runs in small equal steps. The frame rate does not change the result.
run_physics :: proc(frame_time: f64) {
	LONGEST_FRAME :: 0.1
	shafts[0].torque = motor_on ? MOTOR_TORQUE : 0
	unused_time += min(frame_time, LONGEST_FRAME)
	for unused_time >= STEP_SECONDS {
		step_physics(shafts[:], pairs[:])
		unused_time -= STEP_SECONDS
	}
}

draw_app :: proc() {
	width, height := f64(rl.GetScreenWidth()), f64(rl.GetScreenHeight())

	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(PAPER)
	draw_spur_gears(width, height)
	rl.DrawText("24. Spur-gears", 40, 40, 40, INK)
	rl.DrawText(motor_on ? "SPACE or click: stop motor" : "SPACE or click: start motor", 40, i32(height) - 50, 20, INK)
}

draw_spur_gears :: proc(width, height: f64) {
	scale := min(width / VIEW_WIDTH, height / VIEW_HEIGHT)
	driver_radius := gear_radius(DRIVER_TEETH) * scale
	driven_radius := gear_radius(DRIVEN_TEETH) * scale

	left_edge := width / 2 - driver_radius - driven_radius
	driver_x := left_edge + driver_radius
	driven_x := driver_x + driver_radius + driven_radius
	y := height / 2 + 2 * scale

	// Turn the driven gear by half a tooth, so a gap meets the driver tooth.
	half_tooth := math.PI / f64(DRIVEN_TEETH)

	draw_gear({{f32(driver_x), f32(y)}, DRIVER_TEETH, shafts[0].angle, scale, DRIVER_COLOR})
	draw_gear({{f32(driven_x), f32(y)}, DRIVEN_TEETH, shafts[1].angle + half_tooth, scale, DRIVEN_COLOR})
}

disc_inertia :: proc(radius: f64) -> f64 {
	DENSITY :: 0.01
	mass := DENSITY * radius * radius
	return mass * radius * radius / 2
}
