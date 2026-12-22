package main

import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

BELT_WIDTH :: 1.0
MARK_LENGTH :: 1.2
MARK_WIDTH :: 0.3
MARK_SPACING :: 3.5

// An open belt goes around the pulleys number a and b.
Belt :: struct {
	a, b: int,
}

// The path goes around pulley a, along one side, around pulley b and back.
Belt_Path :: struct {
	a, b:               Point,
	radius_a, radius_b: f64,
	// Angle of the line from a to b.
	direction:          f64,
	// Angle from that line to the point where the belt leaves a pulley.
	side_angle:         f64,
	arc_a, arc_b, side: f64,
	length:             f64,
}

make_belt_path :: proc(a, b: Wheel) -> Belt_Path {
	line := b.position - a.position
	distance := linalg.length(line)
	difference := a.radius - b.radius

	path := Belt_Path {
		a          = a.position,
		b          = b.position,
		radius_a   = a.radius,
		radius_b   = b.radius,
		direction  = math.atan2(line.y, line.x),
		side_angle = math.acos(clamp(difference / max(distance, 0.001), -1, 1)),
	}
	path.arc_a = a.radius * (math.TAU - 2 * path.side_angle)
	path.arc_b = b.radius * 2 * path.side_angle
	path.side = math.sqrt(max(distance * distance - difference * difference, 0))
	path.length = path.arc_a + path.arc_b + 2 * path.side
	return path
}

belt_point :: proc(path: Belt_Path, distance: f64) -> Point {
	out_angle := path.direction - path.side_angle
	back_angle := path.direction + path.side_angle
	left := distance - path.length * math.floor(distance / path.length)

	if left < path.arc_a {
		return path.a + path.radius_a * unit_vector(back_angle + left / path.radius_a)
	}
	left -= path.arc_a
	if left < path.side {
		start := path.a + path.radius_a * unit_vector(out_angle)
		return start + left * unit_vector(out_angle + math.PI / 2)
	}
	left -= path.side
	if left < path.arc_b {
		return path.b + path.radius_b * unit_vector(out_angle + left / path.radius_b)
	}
	left -= path.arc_b
	start := path.b + path.radius_b * unit_vector(back_angle)
	return start + left * unit_vector(back_angle + math.PI / 2)
}

unit_vector :: proc(angle: f64) -> Point {
	return {math.cos(angle), math.sin(angle)}
}

// White marks move with the belt. Without them the belt looks still.
draw_belt :: proc(view: View, path: Belt_Path, travel: f64) {
	PARTS :: 160
	for i in 0 ..< PARTS {
		start := path.length * f64(i) / PARTS
		draw_belt_part(view, path, start, path.length / PARTS, BELT_WIDTH, INK)
	}
	mark_count := max(math.round(path.length / MARK_SPACING), 1)
	for i in 0 ..< int(mark_count) {
		start := travel + path.length * f64(i) / mark_count
		draw_belt_part(view, path, start, MARK_LENGTH, MARK_WIDTH, PAPER)
	}
}

draw_belt_part :: proc(view: View, path: Belt_Path, start, length, width: f64, color: rl.Color) {
	from := to_vector(to_screen(view, belt_point(path, start)))
	to := to_vector(to_screen(view, belt_point(path, start + length)))
	rl.DrawLineEx(from, to, f32(width * view.scale), color)
}
