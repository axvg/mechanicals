package main

import "core:math"
import rl "vendor:raylib"

PRESSURE_ANGLE: f64 : 20 * math.RAD_PER_DEG
POINTS_PER_SIDE :: 8
POINTS_PER_TOOTH :: 2 * POINTS_PER_SIDE

// Teeth on all gears have the same size, so a larger gear has more teeth.
gear_teeth :: proc(radius: f64) -> int {
	return int(math.round(2 * radius))
}

draw_teeth :: proc(gear: Wheel_Drawing, line_width: f32) {
	point_count := gear_teeth(gear.radius) * POINTS_PER_TOOTH
	for i in 0 ..< point_count {
		rl.DrawTriangle(gear.center, outline_point(gear, i + 1), outline_point(gear, i), gear.color)
	}
	for i in 0 ..< point_count {
		start, end := outline_point(gear, i), outline_point(gear, i + 1)
		rl.DrawLineEx(start, end, line_width, INK)
		rl.DrawCircleV(start, line_width / 2, INK)
	}
}

// Each tooth goes up one side and down the other side.
outline_point :: proc(gear: Wheel_Drawing, index: int) -> rl.Vector2 {
	tooth := index / POINTS_PER_TOOTH
	point := index % POINTS_PER_TOOTH
	going_up := point < POINTS_PER_SIDE
	height := going_up ? point : POINTS_PER_TOOTH - 1 - point

	bottom := gear.radius - 1.25
	top := gear.radius + 1
	radius := math.lerp(bottom, top, f64(height) / (POINTS_PER_SIDE - 1))

	tooth_center := gear.angle + f64(tooth) * math.TAU / f64(gear_teeth(gear.radius))
	half_width := half_tooth_angle(gear.radius, radius)
	angle := going_up ? tooth_center - half_width : tooth_center + half_width
	return point_on_circle(gear.center, angle, f32(radius * gear.scale))
}

// Tooth sides are involute curves, so the teeth roll and do not overlap.
// https://en.wikipedia.org/wiki/Involute_gear
half_tooth_angle :: proc(middle_radius, radius: f64) -> f64 {
	GAP_FACTOR :: 0.96
	base_radius := middle_radius * math.cos(PRESSURE_ANGLE)
	half_width_at_middle := GAP_FACTOR * math.PI / f64(2 * gear_teeth(middle_radius))
	return half_width_at_middle + involute(base_radius, middle_radius) - involute(base_radius, radius)
}

involute :: proc(base_radius, radius: f64) -> f64 {
	angle := math.acos(min(base_radius / radius, 1))
	return math.tan(angle) - angle
}
