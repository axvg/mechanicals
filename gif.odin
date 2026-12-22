#+build !js
package main

import "core:fmt"
import rl "vendor:raylib"

GIF_FRAMES_PER_SECOND :: 25
GIF_SCALE :: 13.2

// Saves one full loop as pictures. The script web/make-gif.sh joins them.
save_gif_frames :: proc() {
	rl.ClearWindowState({.VSYNC_HINT})
	rl.SetWindowSize(960, 720)
	view := View{width = 960, height = 720, scale = GIF_SCALE, center = {480, 360}}

	for _ in 0 ..< int(30 / STEP_SECONDS) {
		step_machine(&machine, motors_on = true)
	}

	// The speed is constant now, so each frame is an equal part of the loop.
	start := machine.shafts
	loop_time := movement.loop_distance / (gear_radius(machine.gears[0].teeth) * start[0].speed)
	frame_count := int(movement.loop_seconds * GIF_FRAMES_PER_SECOND)
	for frame in 0 ..< frame_count {
		time := loop_time * f64(frame) / f64(frame_count)
		for &shaft, i in machine.shafts {
			shaft.angle = start[i].angle + start[i].speed * time
		}
		save_gif_frame(view, fmt.ctprintf("build/frames/%03d.png", frame))
	}
}

save_gif_frame :: proc(view: View, file: cstring) {
	// The first frames can be black, so draw more than one.
	for _ in 0 ..< 3 {
		rl.BeginDrawing()
		rl.ClearBackground(PAPER)
		draw_machine(view)
		rl.EndDrawing()
	}
	image := rl.LoadImageFromScreen()
	defer rl.UnloadImage(image)
	rl.ExportImage(image, file)
}
