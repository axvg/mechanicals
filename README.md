# Mechanicals

Animations of the machines in *507 Mechanical Movements* by Henry T. Brown
(1868). Made with [Odin](https://odin-lang.org) and raylib.

See it in the browser: https://axvg.github.io/mechanicals/

## Run

You need Odin and the Visual Studio C++ build tools. Raylib comes with Odin.

```sh
odin run . -out:mechanicals.exe -- 24
```

The number is the movement number in the book.

## Controls

- Drag a gear from the toolbox to add it.
- Drag a gear to move it. It snaps to the grid or to a gear near it.
- Drop a gear on the toolbox to remove it.
- Click a gear to add or remove its motor. Red gears have a motor.
- Press space to stop or start all motors.

## Files

| File | Content |
|---|---|
| `main.odin` | Start on the desktop |
| `web.odin` | Start in the browser |
| `movement.odin` | List of movements from the book |
| `app.odin` | Window, input and screen |
| `editor.odin` | Drag and drop, grid and toolbox |
| `machine.odin` | Gears and how they connect |
| `view.odin` | Machine position on the screen |
| `gear.odin` | Gear shape and drawing |
| `gif.odin` | Pictures for the GIFs |
| `physics.odin` | Shafts, torque and gear contact |

## Check

This command tests the physics and the editor.

```sh
odin test . -out:test.exe -vet -strict-style
```

This command drags a gear, saves `shot-drag.png` and `shot.png`, and closes.

```sh
odin run . -out:mechanicals.exe -vet -strict-style -define:SMOKE=true
```

## Add a movement

1. Add it to `MOVEMENTS` in `movement.odin`.
2. Make its GIF with `sh web/make-gif.sh 24`. This needs ffmpeg.
3. Add it to the list in `web/index.html`.

## Web

Each push to `main` tests the code and publishes the page. To build the page
on your computer, install emscripten and run `sh web/build.sh`.
