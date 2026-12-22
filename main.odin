#+build !js
package main

import "core:os"
import "core:strconv"
import rl "vendor:raylib"

SMOKE :: #config(SMOKE, false)
GIF :: #config(GIF, false)

main :: proc() {
	number := 0
	if len(os.args) > 1 {
		number, _ = strconv.parse_int(os.args[1])
	}
	start_app(number)
	defer rl.CloseWindow()

	when SMOKE {
		take_screenshot()
	} else when GIF {
		save_gif_frames()
	} else {
		for !rl.WindowShouldClose() {
			update_app()
		}
	}
}

// Moves a gear with a fake pointer and saves the screen before and after the drop.
take_screenshot :: proc() {
	view := make_view(f64(rl.GetScreenWidth()), f64(rl.GetScreenHeight()))
	start := toolbox_slot(view, 0)
	end := to_screen(view, {12, -24})

	run_physics(1)
	update_editor(&editor, &machine, view, {position = start, pressed = true})
	update_editor(&editor, &machine, view, {position = end})
	save_screen("shot-drag.png")

	update_editor(&editor, &machine, view, {position = end, released = true})
	for _ in 0 ..< 120 {
		run_physics(1.0 / 60.0)
	}
	save_screen("shot.png")
}

save_screen :: proc(file: cstring) {
	// The first frames can be black, so draw more than one.
	for _ in 0 ..< 3 {
		draw_app()
	}
	rl.TakeScreenshot(file)
}
