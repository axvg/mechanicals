#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

odin_root=$(odin root)
mkdir -p build

# emcc links raylib later, so Odin gets a dummy library name here.
odin build . -target:js_wasm32 -build-mode:obj -out:build/app.wasm.o \
	-define:RAYLIB_WASM_LIB=env.o -vet -strict-style

emcc build/app.wasm.o "$odin_root/vendor/raylib/wasm/libraylib.a" \
	-o build/machine.html --shell-file web/shell.html \
	-sUSE_GLFW=3 -sWASM_BIGINT -sWARN_ON_UNDEFINED_SYMBOLS=0 \
	-sEXPORTED_RUNTIME_METHODS=HEAPF32

cp "$odin_root/core/sys/wasm/js/odin.js" build/
cp -r web/index.html web/gifs build/
rm build/app.wasm.o
