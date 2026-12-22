package main

import rl "vendor:raylib"

// Smallest part of the machine that is always on screen, in gear units.
VIEW_WIDTH :: 96
VIEW_HEIGHT :: 58
TITLE_HEIGHT :: 60
TOOLBOX_HEIGHT :: 120

View :: struct {
	width:  f64,
	height: f64,
	scale:  f64,
	center: Point,
}

make_view :: proc(width, height: f64) -> View {
	free_height := height - TITLE_HEIGHT - TOOLBOX_HEIGHT
	return {
		width = width,
		height = height,
		scale = max(min(width / VIEW_WIDTH, free_height / VIEW_HEIGHT), 1),
		center = {width / 2, TITLE_HEIGHT + free_height / 2},
	}
}

to_screen :: proc(view: View, point: Point) -> Point {
	return view.center + point * view.scale
}

to_machine :: proc(view: View, point: Point) -> Point {
	return (point - view.center) / view.scale
}

to_vector :: proc(point: Point) -> rl.Vector2 {
	return {f32(point.x), f32(point.y)}
}
