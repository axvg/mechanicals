# Mechanicals

Animations of the machines in *507 Mechanical Movements* by Henry T. Brown
(1868). Made with [Odin](https://odin-lang.org) and raylib.

See it in the browser: https://axvg.github.io/mechanicals/

## Run

You need Odin and the Visual Studio C++ build tools. Raylib comes with Odin.

```sh
odin run . -out:mechanicals.exe
```

Press space or click to stop or start the motor.

## Files

| File | Content |
|---|---|
| `main.odin` | Start on the desktop |
| `web.odin` | Start in the browser |
| `app.odin` | Window, motor and screen |
| `gear.odin` | Gear shape and drawing |
| `physics.odin` | Shafts, torque and gear contact |

## Check

This command tests the physics.

```sh
odin test . -out:test.exe -vet -strict-style
```

This command opens the window, saves `shot.png` and closes.

```sh
odin run . -out:mechanicals.exe -vet -strict-style -define:SMOKE=true
```

## Web

Each push to `main` tests the code and publishes the page. To build the page
on your computer, install emscripten and run `sh web/build.sh`.
