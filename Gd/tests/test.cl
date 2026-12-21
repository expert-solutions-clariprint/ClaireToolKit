// Gd module tests
// Build: claire -os 3 -cm
// Run:   ./Darwin-arm-g++21.0.0/Gd -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0
[check(name:string, cond:boolean) : void ->
	if cond (PASSED :+ 1, printf("ok - ~A\n", name))
	else (FAILED :+ 1, printf("FAIL - ~A\n", name))]

(let im := Gd/imageCreate(8, 6) in
	(check("image size", (Gd/imageSX(im) = 8) & (Gd/imageSY(im) = 6)),
	 let c := Gd/imageColorAllocate(im, 10, 20, 30),
		bg := Gd/imageColorAllocate(im, 200, 210, 220) in
		(check("color channels", (Gd/imageRed(im,c) = 10) & (Gd/imageGreen(im,c) = 20) & (Gd/imageBlue(im,c) = 30)),
		 Gd/imageFilledSmoothRectangle(im, 0, 0, 7, 5, c, bg),
		 check("smooth rectangle fill", Gd/imageGetPixel(im, 4, 3) = c),
		 check("smooth rectangle border differs", Gd/imageGetPixel(im, 0, 0) != c),
		 Gd/imageSetPixel(im, 1, 1, bg),
		 check("set pixel", Gd/imageGetPixel(im, 1, 1) = bg),
		 Gd/imagePngFile(im, "/tmp/claire_gd_test.png"),
		 check("png file written", isfile?("/tmp/claire_gd_test.png")),
		 let im2 := Gd/imageCreateFromPng("/tmp/claire_gd_test.png") in
			(check("png reload size", (Gd/imageSX(im2) = 8) & (Gd/imageSY(im2) = 6)),
			 let rot := Gd/imageRotate90+(im2) in
				(check("rotate dimensions", (Gd/imageSX(rot) = 6) & (Gd/imageSY(rot) = 8)),
				 Gd/imageDestroy(rot)),
			 let raised := (try (Gd/imageCreateFromPng("/tmp/claire_gd_missing.png"), false) catch any true) in
				check("missing png raises", raised),
			 Gd/imageDestroy(im2)),
		 Gd/imageDestroy(im))))
(shell("rm -f /tmp/claire_gd_test.png"))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
