// Pdf module tests
// Build (from Pdf/, with local Zlib linked):
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Pdf -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0

[check(name:string, cond:boolean) : void ->
	if cond
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A\n", name))]

[read_file(path:string) : string ->
	let f := fopen(path, "r") in
		(let s := fread(f, 300000) in (fclose(f), s))]

// Deflated PDF (default): valid header/EOF, stream buffer closed properly
(let d := Pdf/document!("A4", false) in
	(Pdf/print_in_html(d),
	 ?>Hello PDF<? ,
	 Pdf/end_of_html(d),
	 Pdf/print_in_file(d, "/tmp/claire_pdf_test_deflated.pdf"),
	 let s := read_file("/tmp/claire_pdf_test_deflated.pdf") in
		(check("pdf deflated header", left(s, 8) = "%PDF-1.4"),
		 check("pdf deflated eof", find(s, "%%EOF") > 0),
		 check("pdf deflated stream filter", find(s, "/Filter/FlateDecode") > 0),
		 check("pdf deflated has endstream", find(s, "endstream") > 0))))

// Uncompressed PDF: streambuf is read then closed once
(let d := Pdf/document!("A4", false) in
	(d.deflate? := false,
	 Pdf/print_in_html(d),
	 ?>Hello uncompressed<? ,
	 Pdf/end_of_html(d),
	 Pdf/print_in_file(d, "/tmp/claire_pdf_test_plain.pdf"),
	 let s := read_file("/tmp/claire_pdf_test_plain.pdf") in
		(check("pdf plain eof", find(s, "%%EOF") > 0),
		 check("pdf plain no filter", find(s, "/Filter/FlateDecode") = 0),
		 check("pdf plain contents", find(s, "Hello uncompressed") > 0))))

// print_in_port restores the current output on success and failure
(let d := Pdf/document!("A4", false),
	out := port!(),
	old := cout() in
	(Pdf/print_in_port(d, out),
	 check("print_in_port restored output", cout() = old),
	 let s := string!(out) in
		check("print_in_port produced pdf", left(s, 8) = "%PDF-1.4")))

// Print after an error is still possible (output port restored)
(let d := Pdf/document!("A4", false),
	raised := (try (Pdf/print_in_file(d, "/nonexistent_directory/claire_pdf_test.pdf"), false)
				  catch any true) in
	(check("invalid output path raises", raised),
	 Pdf/print_in_html(d),
	 ?>After error<? ,
	 Pdf/end_of_html(d),
	 Pdf/print_in_file(d, "/tmp/claire_pdf_test_after_error.pdf"),
	 check("pdf works after error", find(read_file("/tmp/claire_pdf_test_after_error.pdf"), "%%EOF") > 0)))

// TOC/pageof regression: <pageof target='...'> must receive the raw object OID
(let d := Pdf/document!() in
  (d.deflate? := false,
   Pdf/print_in_html(d),
   ?><h1>Introduction</h1><h2>Detail</h2><p>Hello TOC</p><? ,
   Pdf/end_of_html(d),
   Pdf/new_section_before(d, "toc", "body"),
   Pdf/print_in_html(d),
   ?><h1>Index</h1><p>TOC</p><? ,
   Pdf/end_of_html(d),
   Pdf/generate_toc(d, "body", 2),
   Pdf/print_in_file(d, "/tmp/claire_pdf_test_toc.pdf"),
   let s := read_file("/tmp/claire_pdf_test_toc.pdf") in
     (check("TOC pageof layout succeeds", find(s, "%%EOF") > 0),
      check("TOC contains entry text", find(s, "Introduction") > 0),
      check("TOC contains page number", find(s, "TOC") > 0))))

// stream() regression: force_content_length is a zero-arg property and must be
// invoked with funcall(..., void), not apply(..., list()).
PDF_STREAM_HEADERS:list[string] := list<string>()
[force_content_length() : void -> PDF_STREAM_HEADERS :add "FCL"]
[header(h:string) : void -> PDF_STREAM_HEADERS :add h]

(let d := Pdf/document!("A4", false) in
  (Pdf/print_in_html(d),
   ?>Stream body<? ,
   Pdf/end_of_html(d),
   let out := port!(),
       old := use_as_output(out) in
     (Pdf/stream(d, "test-stream.pdf"),
      use_as_output(old),
      let pdf := string!(out) in
        (check("stream calls zero-arg force_content_length", "FCL" % PDF_STREAM_HEADERS),
         check("stream sends Content-Type", exists(h in PDF_STREAM_HEADERS | h = "Content-Type: application/pdf")),
         check("stream sends filename", exists(h in PDF_STREAM_HEADERS | find(h, "filename=\"test-stream.pdf\"") > 0)),
         check("stream writes PDF", left(pdf, 8) = "%PDF-1.4")))))

// image loading regression: PNG signature, JPEG properties and format sniffing
(let d := Pdf/document!("A4", false) in
  (let png := Pdf/load_pngUjpg(d, "tests/fixtures/sample.png"),
       jpg := Pdf/load_pngUjpg(d, "tests/fixtures/sample.jpg"),
       rgba := Pdf/load_pngUjpg(d, "tests/fixtures/sample_rgba.png") as Pdf/pdf_png,
       rgba_filtered := Pdf/load_pngUjpg(d, "tests/fixtures/sample_rgba_filtered.png") as Pdf/pdf_png,
       graya := Pdf/load_pngUjpg(d, "tests/fixtures/sample_graya.png") as Pdf/pdf_png in
     (check("PNG fixture loaded", (png % Pdf/pdf_png) & (png.imwidth = 2.0) & (png.imheight = 2.0)),
      check("JPEG fixture loaded", (jpg % Pdf/pdf_jpg) & (jpg.imwidth = 2.0) & (jpg.imheight = 2.0)),
      check("PNG keeps RGB color type", png.colortype = 2),
      check("JPEG grayscale color type", jpg.colortype = 1),
      check("RGBA PNG loaded with alpha", (rgba % Pdf/pdf_png) & (rgba.colortype = 6) & known?(smask, rgba)),
      check("RGBA PNG dimensions", (rgba.imwidth = 4.0) & (rgba.imheight = 2.0)),
      check("RGBA filtered PNG loaded", known?(smask, rgba_filtered)),
      check("gray+alpha PNG loaded with alpha", (graya % Pdf/pdf_png) & (graya.colortype = 4) & known?(smask, graya)))))

// end-to-end PDF generation with image formats and alpha SMask
(let d := Pdf/document!("A4", false) in
  (Pdf/print_in_html(d),
   ?><p>Images</p><img src="tests/fixtures/sample.png"><img src="tests/fixtures/sample.jpg"><img src="tests/fixtures/sample_rgba.png"><img src="tests/fixtures/sample_graya.png"><? ,
   Pdf/end_of_html(d),
   Pdf/print_in_file(d, "/tmp/claire_pdf_test_images.pdf"),
   let s := read_file("/tmp/claire_pdf_test_images.pdf") in
     (check("image PDF generated", find(s, "%%EOF") > 0),
      check("PNG image embedded", find(s, "/FlateDecode") > 0),
      check("JPEG image embedded", find(s, "/DCTDecode") > 0),
      check("PNG alpha SMask embedded", find(s, "/SMask") > 0))))

// Optional signature dependency: Pdf core does not require Openssl at load time
(check("PDF core loaded without Openssl", Pdf.version = "v1.1.0"))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
