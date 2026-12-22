package main

import "core:math"
import rl "vendor:raylib"

PAPER :: rl.Color{255, 255, 255, 255}
INK :: rl.Color{17, 17, 17, 255}
GRID_COLOR :: rl.Color{212, 218, 226, 255}
MOTOR_COLOR :: rl.Color{224, 60, 49, 255}
GEAR_COLOR :: rl.Color{31, 95, 191, 255}
BLOCKED_COLOR :: rl.Color{190, 190, 190, 255}

machine: Machine
editor: Editor
motors_on: bool
unused_time: f64
last_pointer: Point

start_app :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT, .MSAA_4X_HINT, .WINDOW_RESIZABLE})
	rl.InitWindow(1280, 720, "507 Mechanical Movements")

	editor.selected = NO_GEAR
	motors_on = true
	add_spur_gears(&machine)
}

// Movement 24 in the book.
add_spur_gears :: proc(machine: ^Machine) {
	add_gear(machine, {position = {-15, 0}, teeth = 24, has_motor = true})
	driven, _ := add_gear(machine, {position = {12, 0}, teeth = 30})
	place_gear(machine, driven)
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
	loose_gear := editor.dragging ? editor.selected : NO_GEAR
	unused_time += min(frame_time, LONGEST_FRAME)
	for unused_time >= STEP_SECONDS {
		step_machine(&machine, motors_on, loose_gear)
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
	if editor.selected != NO_GEAR {
		draw_grid(view)
	}
	draw_toolbox(view)
	draw_help()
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
	for teeth, i in TOOLBOX_TEETH {
		draw_gear({to_vector(toolbox_slot(view, i)), teeth, 0, ICON_SCALE, GEAR_COLOR})
	}
}

draw_help :: proc() {
	rl.DrawText("24. Spur-gears", 24, 20, 40, INK)
	rl.DrawText("Drag a gear to move it", 24, 70, 20, INK)
	rl.DrawText("Click a gear for a motor", 24, 94, 20, INK)
	rl.DrawText(motors_on ? "SPACE: stop motors" : "SPACE: start motors", 24, 118, 20, INK)
}

// The selected gear is drawn last, so it stays on top.
draw_machine :: proc(view: View) {
	for i in 0 ..< machine.gear_count {
		if i != editor.selected {
			draw_machine_gear(view, i)
		}
	}
	if editor.selected != NO_GEAR {
		draw_machine_gear(view, editor.selected)
	}
}

draw_machine_gear :: proc(view: View, index: int) {
	gear := machine.gears[index]
	color := gear.has_motor ? MOTOR_COLOR : GEAR_COLOR
	if index == editor.selected && gear_is_blocked(machine, index) {
		color = BLOCKED_COLOR
	}
	center := to_vector(to_screen(view, gear.position))
	draw_gear({center, gear.teeth, machine.shafts[index].angle, view.scale, color})
}
