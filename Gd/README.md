# Gd

Binding CLAIRE de `libgd` : création d'images, couleurs, primitives, texte,
polices, import/export PNG/JPEG et transformations.

## Dépendances

- `Core` et `libgd`.
- `init.cl` interroge `pkg-config gdlib` ; surcharge possible avec
  `GD_INCLUDE_DIR` et `GD_LIB_DIR`.

## API principale

- `Gd/imageCreate(w, h)`, `Gd/imageDestroy(im)`.
- `Gd/imageColorAllocate`, `Gd/imageColorResolve`, `imageGetPixel`/`imageSetPixel`.
- `Gd/imageFilledRectangle`, `imageFilledSmoothRectangle`, `imageArc`, `imageLine`.
- `Gd/imageStringFT`, `Gd/imageChar`, `Gd/imagePngFile`,
  `Gd/imageCreateFromPng`, `Gd/imageCreateFromJpeg`.
- Transformations : `imageRotate90+`, `imageFlipHorizontal`, etc.

## Exemple

```claire
(let im := Gd/imageCreate(100, 40) in
  (let c := Gd/imageColorAllocate(im, 0, 0, 0) in
     Gd/imageString(im, Gd/xlFontSmall(), 2, 20, c, "Hello"),
   Gd/imagePngFile(im, "/tmp/hello.png"),
   Gd/imageDestroy(im)))
```

## Build et tests

```sh
./scripts/run-tests.sh Gd
```

La suite couvre 9 checks : dimensions, couleurs, rectangles, pixels, PNG,
rechargement, rotation et erreurs de fichier.
