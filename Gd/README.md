# Gd

CLAIRE binding for `libgd`: image creation, colors, primitives, text, fonts,
PNG/JPEG import and export, and transformations.

## Requirements

- `Core` and `libgd`.
- `init.cl` queries `pkg-config gdlib`; the paths can be overridden with
  `GD_INCLUDE_DIR` and `GD_LIB_DIR`.

## API

- `Gd/imageCreate(w, h)`, `Gd/imageDestroy(im)`.
- `Gd/imageColorAllocate`, `Gd/imageColorResolve`, `imageGetPixel`/`imageSetPixel`.
- `Gd/imageFilledRectangle`, `imageFilledSmoothRectangle`, `imageArc`, `imageLine`.
- `Gd/imageStringFT`, `Gd/imageChar`, `Gd/imagePngFile`,
  `Gd/imageCreateFromPng`, `Gd/imageCreateFromJpeg`.
- Transformations: `imageRotate90+`, `imageFlipHorizontal`, etc.

## Examples

```claire
(let im := Gd/imageCreate(100, 40) in
  (let c := Gd/imageColorAllocate(im, 0, 0, 0) in
     Gd/imageString(im, Gd/xlFontSmall(), 2, 20, c, "Hello"),
   Gd/imagePngFile(im, "/tmp/hello.png"),
   Gd/imageDestroy(im)))
```

## Build and Tests

```sh
./scripts/run-tests.sh Gd
```

The test suite covers 9 checks: dimensions, colors, rectangles, pixels, PNG,
reloading, rotation, and file errors.
