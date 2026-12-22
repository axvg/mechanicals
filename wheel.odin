package main

import "core:math"
import rl "vendor:raylib"

SPOKES :: 4

Wheel_Drawing :: struct {
	kind:   Wheel_Kind,
	center: rl.Vector2,
	radius: f64,
	angle:  f64,
	scale:  f64,
	color:  rl.Color,
}

draw_wheel :: proc(wheel: Wheel_Drawing) {
	line_width := f32(0.22 * wheel.scale)
	switch wheel.kind {
	case .Gear:
		draw_teeth(wheel, line_width)
	case .Pulley:
		draw_disc(wheel.center, f32(wheel.radius * wheel.scale), INK)
		draw_disc(wheel.center, f32((wheel.radius - 0.7) * wheel.scale), wheel.color)
	}
	draw_spokes(wheel, line_width)
}

draw_spokes :: proc(wheel: Wheel_Drawing, line_width: f32) {
	radius := f32(wheel.radius * wheel.scale)
	rim := radius * 0.7
	hub := radius * 0.25
	axle := radius * 0.1

	draw_disc(wheel.center, radius * 0.85, wheel.color)
	draw_disc(wheel.center, rim + line_width, INK)
	draw_disc(wheel.center, rim, PAPER)
	for spoke in 0 ..< SPOKES {
		angle := wheel.angle + f64(spoke) * math.TAU / SPOKES
		rl.DrawLineEx(wheel.center, point_on_circle(wheel.center, angle, rim + line_width / 2), axle, INK)
	}
	draw_disc(wheel.center, hub + line_width, INK)
	draw_disc(wheel.center, hub, wheel.color)
	draw_disc(wheel.center, axle, INK)
}

point_on_circle :: proc(center: rl.Vector2, angle: f64, radius: f32) -> rl.Vector2 {
	return center + radius * rl.Vector2{f32(math.cos(angle)), f32(math.sin(angle))}
}

draw_disc :: proc(center: rl.Vector2, radius: f32, color: rl.Color) {
	rl.DrawPoly(center, 128, radius, 0, color)
}
