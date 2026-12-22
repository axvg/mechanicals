#+build js
package main

import "base:runtime"
import rl "vendor:raylib"

main :: proc() {
	start_app(0)
}

@(export)
web_open :: proc "c" (number: i32) {
	context = runtime.default_context()
	open_movement(int(number))
}

@(export)
web_update :: proc "c" () {
	context = runtime.default_context()
	update_app()
}

@(export)
web_resize :: proc "c" (width, height: i32) {
	rl.SetWindowSize(width, height)
}
