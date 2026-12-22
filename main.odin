#+build !js
package main

import rl "vendor:raylib"

SMOKE :: #config(SMOKE, false)

main :: proc() {
	start_app()
	defer rl.CloseWindow()

	when SMOKE {
		take_screenshot()
	} else {
		for !rl.WindowShouldClose() {
			update_app()
		}
	}
}

take_screenshot :: proc() {
	for _ in 0 ..< 120 {
		run_physics(1.0 / 60.0)
	}
	// The first frames can be black, so draw more than one.
	for _ in 0 ..< 3 {
		draw_app()
	}
	rl.TakeScreenshot("shot.png")
}
