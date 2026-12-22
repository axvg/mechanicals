package main

import "core:math"
import rl "vendor:raylib"

PAPER :: rl.Color{255, 255, 255, 255}
INK :: rl.Color{17, 17, 17, 255}
GRID_COLOR :: rl.Color{212, 218, 226, 255}
MOTOR_COLOR :: rl.Color{224, 60, 49, 255}
WHEEL_COLOR :: rl.Color{31, 95, 191, 255}
BLOCKED_COLOR :: rl.Color{190, 190, 190, 255}

movement: Movement
machine: Machine
editor: Editor
motors_on: bool
unused_time: f64
last_pointer: Point

start_app :: proc(number: int) {
	rl.SetConfigFlags({.VSYNC_HINT, .MSAA_4X_HINT, .WINDOW_RESIZABLE})
	rl.InitWindow(1280, 720, "Mechanicals")

	motors_on = true
	open_movement(number)
}

open_movement :: proc(number: int) {
	movement = find_movement(number)
	editor = {selected = NO_WHEEL}
	machine = {}
	movement.build(&machine)
}

update_app :: proc() {
	if rl.IsKeyPressed(.SPACE) {
		motors_on = !motors_on
	}
	update_editor(&editor, &machine, screen_view(), read_pointer())
	run_physics(f64(rl.GetFrameTime()))
	draw_app()
}

// On a touch screen the position is lost at release, so keep the last one.
read_pointer :: proc() -> Pointer {
	released := rl.IsMouseButtonReleased(.LEFT)
	if !released {
		position := rl.GetTouchPointCount() > 0 ? rl.GetTouchPosition(0) : rl.GetMousePosition()
		last_pointer = {f64(position.x), f64(position.y)}
	}
	return {position = last_pointer, pressed = rl.IsMouseButtonPressed(.LEFT), released = released}
}

// Physics runs in small equal steps. The frame rate does not change the result.
run_physics :: proc(frame_time: f64) {
	LONGEST_FRAME :: 0.1
	loose_wheel := editor.dragging ? editor.selected : NO_WHEEL
	unused_time += min(frame_time, LONGEST_FRAME)
	for unused_time >= STEP_SECONDS {
		step_machine(&machine, motors_on, loose_wheel)
		unused_time -= STEP_SECONDS
	}
}

screen_view :: proc() -> View {
	return make_view(f64(rl.GetScreenWidth()), f64(rl.GetScreenHeight()))
}

draw_app :: proc() {
	view := screen_view()

	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(PAPER)
	if editor.selected != NO_WHEEL {
		draw_grid(view)
	}
	draw_toolbox(view)
	draw_help(view)
	draw_machine(view)
}

draw_grid :: proc(view: View) {
	cell := GRID_CELL * view.scale
	bottom := view.height - TOOLBOX_HEIGHT
	for x := math.mod(view.center.x, cell); x < view.width; x += cell {
		rl.DrawLineV({f32(x), 0}, {f32(x), f32(bottom)}, GRID_COLOR)
	}
	for y := math.mod(view.center.y, cell); y < bottom; y += cell {
		rl.DrawLineV({0, f32(y)}, {f32(view.width), f32(y)}, GRID_COLOR)
	}
}

draw_toolbox :: proc(view: View) {
	ICON_SCALE :: 2.2
	top := f32(view.height - TOOLBOX_HEIGHT)
	rl.DrawLineEx({0, top}, {f32(view.width), top}, 3, INK)
	for radius, i in TOOLBOX_RADII {
		draw_wheel({machine.toolbox_kind, to_vector(toolbox_slot(view, i)), radius, 0, ICON_SCALE, WHEEL_COLOR})
	}
}

draw_help :: proc(view: View) {
	// On a phone the title gets smaller to leave room for the link to the list.
	LINK_SPACE :: 120
	free_width := i32(view.width) - LINK_SPACE
	title_size := min(40, 40 * free_width / rl.MeasureText(movement.title, 40))
	rl.DrawText(movement.title, 24, 20, title_size, INK)
	rl.DrawText("Drag a wheel to move it", 24, 70, 20, INK)
	rl.DrawText("Click a wheel for a motor", 24, 94, 20, INK)
	rl.DrawText(motors_on ? "SPACE: stop motors" : "SPACE: start motors", 24, 118, 20, INK)
}

// The selected wheel is drawn after the others, so it stays on top.
draw_machine :: proc(view: View) {
	for i in 0 ..< machine.wheel_count {
		if i != editor.selected {
			draw_machine_wheel(view, i)
		}
	}
	if editor.selected != NO_WHEEL {
		draw_machine_wheel(view, editor.selected)
	}
	for belt in machine.belts[:machine.belt_count] {
		pulley := machine.wheels[belt.a]
		path := make_belt_path(pulley, machine.wheels[belt.b])
		draw_belt(view, path, pulley.radius * machine.shafts[belt.a].angle)
	}
}

draw_machine_wheel :: proc(view: View, index: int) {
	wheel := machine.wheels[index]
	color := wheel.has_motor ? MOTOR_COLOR : WHEEL_COLOR
	if index == editor.selected && wheel_is_blocked(machine, index) {
		color = BLOCKED_COLOR
	}
	center := to_vector(to_screen(view, wheel.position))
	draw_wheel({wheel.kind, center, wheel.radius, machine.shafts[index].angle, view.scale, color})
}
