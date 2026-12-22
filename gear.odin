package main

import "core:math"
import rl "vendor:raylib"

PRESSURE_ANGLE: f64 : 20 * math.RAD_PER_DEG
POINTS_PER_SIDE :: 8
POINTS_PER_TOOTH :: 2 * POINTS_PER_SIDE
SPOKES :: 4

Gear_Drawing :: struct {
	center: rl.Vector2,
	teeth:  int,
	angle:  f64,
	scale:  f64,
	color:  rl.Color,
}

// Teeth on all gears have the same size, so more teeth make a larger gear.
gear_radius :: proc(teeth: int) -> f64 {
	return f64(teeth) / 2
}

draw_gear :: proc(gear: Gear_Drawing) {
	line_width := f32(0.22 * gear.scale)
	draw_teeth(gear, line_width)
	draw_wheel(gear, line_width)
}

draw_teeth :: proc(gear: Gear_Drawing, line_width: f32) {
	point_count := gear.teeth * POINTS_PER_TOOTH
	for i in 0 ..< point_count {
		rl.DrawTriangle(gear.center, outline_point(gear, i + 1), outline_point(gear, i), gear.color)
	}
	for i in 0 ..< point_count {
		start, end := outline_point(gear, i), outline_point(gear, i + 1)
		rl.DrawLineEx(start, end, line_width, INK)
		rl.DrawCircleV(start, line_width / 2, INK)
	}
}

draw_wheel :: proc(gear: Gear_Drawing, line_width: f32) {
	radius := f32(gear_radius(gear.teeth) * gear.scale)
	rim := radius * 0.7
	hub := radius * 0.25
	axle := radius * 0.1

	draw_disc(gear.center, radius * 0.85, gear.color)
	draw_disc(gear.center, rim + line_width, INK)
	draw_disc(gear.center, rim, PAPER)
	for spoke in 0 ..< SPOKES {
		angle := gear.angle + f64(spoke) * math.TAU / SPOKES
		rl.DrawLineEx(gear.center, point_on_circle(gear.center, angle, rim + line_width / 2), axle, INK)
	}
	draw_disc(gear.center, hub + line_width, INK)
	draw_disc(gear.center, hub, gear.color)
	draw_disc(gear.center, axle, INK)
}

// Each tooth goes up one side and down the other side.
outline_point :: proc(gear: Gear_Drawing, index: int) -> rl.Vector2 {
	tooth := index / POINTS_PER_TOOTH
	point := index % POINTS_PER_TOOTH
	going_up := point < POINTS_PER_SIDE
	height := going_up ? point : POINTS_PER_TOOTH - 1 - point

	bottom := gear_radius(gear.teeth) - 1.25
	top := gear_radius(gear.teeth) + 1
	radius := math.lerp(bottom, top, f64(height) / (POINTS_PER_SIDE - 1))

	tooth_center := gear.angle + f64(tooth) * math.TAU / f64(gear.teeth)
	half_width := half_tooth_angle(gear.teeth, radius)
	angle := going_up ? tooth_center - half_width : tooth_center + half_width
	return point_on_circle(gear.center, angle, f32(radius * gear.scale))
}

// Tooth sides are involute curves, so the teeth roll and do not overlap.
// https://en.wikipedia.org/wiki/Involute_gear
half_tooth_angle :: proc(teeth: int, radius: f64) -> f64 {
	GAP_FACTOR :: 0.96
	middle_radius := gear_radius(teeth)
	base_radius := middle_radius * math.cos(PRESSURE_ANGLE)
	half_width_at_middle := GAP_FACTOR * math.PI / f64(2 * teeth)
	return half_width_at_middle + involute(base_radius, middle_radius) - involute(base_radius, radius)
}

involute :: proc(base_radius, radius: f64) -> f64 {
	angle := math.acos(min(base_radius / radius, 1))
	return math.tan(angle) - angle
}

point_on_circle :: proc(center: rl.Vector2, angle: f64, radius: f32) -> rl.Vector2 {
	return center + radius * rl.Vector2{f32(math.cos(angle)), f32(math.sin(angle))}
}

draw_disc :: proc(center: rl.Vector2, radius: f32, color: rl.Color) {
	rl.DrawPoly(center, 128, radius, 0, color)
}
