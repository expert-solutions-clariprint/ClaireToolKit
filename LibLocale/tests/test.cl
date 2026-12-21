// LibLocale module tests
// Build (from LibLocale/, local Sax linked):
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/LibLocale -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0

[check(name:string, cond:boolean) : void ->
	if cond
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A\n", name))]

[check_eq(name:string, got:string, expected:string) : void ->
	if (got = expected)
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A: expected ~S, got ~S\n", name, expected, got))]

[write_file(path:string, content:string) : void ->
	let f := fopen(path, "w") in (fwrite(content, f), fclose(f))]

[read_file(path:string) : string ->
	let f := fopen(path, "r") in
		(let s := fread(f, 200000) in (fclose(f), s))]

dir:string := "/tmp/claire_liblocale_test"
(shell("rm -rf /tmp/claire_liblocale_test && mkdir -p /tmp/claire_liblocale_test"))
(setenv("WCL_LOCALE_USER_PATH=/tmp/claire_liblocale_test"))

xml1:string := "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<locales>\n<reflang iso=\"EN\"/>\n<lang iso=\"FR\" ref=\"EN\"/>\n<term applicable=\"APP\">\n<reference>Hello</reference>\n<FR>Bonjour</FR>\n</term>\n<term applicable=\"APP\">\n<reference>Quoted &quot;value&quot; \\ path</reference>\n<FR>Valeur &quot;citée&quot; \\ chemin</FR>\n</term>\n</locales>\n"
xml2:string := "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<locales>\n<reflang iso=\"EN\"/>\n<lang iso=\"DE\" ref=\"EN\"/>\n<term applicable=\"APP\">\n<reference>New term</reference>\n<DE>Neuer Begriff</DE>\n</term>\n</locales>\n"
(write_file(dir / "locale.xml", xml1))
(write_file(dir / "new.xml", xml2))

// load_xml(ctx) returns true only when the reference file was loaded
(let ctx := LibLocale/locale_context!(dir) in
	(check("context load_xml succeeds", LibLocale/load_xml(ctx)),
	 check("context reference language", LibLocale/get_language("EN", ctx) != LibLocale/unknown_language),
	 check("context target language", LibLocale/get_language("FR", ctx) != LibLocale/unknown_language),
	 check_eq("context term loaded", LibLocale/get_term(ctx, "FR", "APP", "Hello").LibLocale/localized, "Bonjour"),
	 let missing := LibLocale/locale_context!(dir / "missing") in
		check("missing reference file returns false", not(LibLocale/load_xml(missing)))))

// invalid XML reports false instead of true
(write_file(dir / "bad.xml", "<locales><term applicable=\"unterminated"))
(let ctx := LibLocale/locale_context!(dir) in
	(check("load_xml malformed returns false", not(LibLocale/load_xml(ctx, dir / "bad.xml"))),
	 check("load_xml missing file returns false", not(LibLocale/load_xml(ctx, dir / "not_there.xml")))))

// merge_locale_with_xml_file must use its argument
(let ctx := LibLocale/locale_context!(dir) in
	(LibLocale/load_xml(ctx),
	 let old := LibLocale/use_locale(ctx) in
		(LibLocale/merge_locale_with_xml_file(dir / "new.xml"),
		 check("merge uses its argument", LibLocale/get_term(ctx, "DE", "APP", "New term") != LibLocale/unknown_term),
		 LibLocale/use_locale(old))))

// JSON escaping
(let ctx := LibLocale/locale_context!(dir) in
	(LibLocale/load_xml(ctx),
	 let old := LibLocale/use_locale(ctx) in
		(LibLocale/save_json(ctx, "FR"),
		 let js := read_file(dir / "FR.json") in
			(check("json output valid braces", (left(js, 1) = "{") & (right(js, 1) = "}")),
			 check("json escapes quotes", find(js, "\\\"citée\\\"") > 0),
			 check("json escapes backslash", find(js, "\\\\ chemin") > 0)),
		 LibLocale/use_locale(old))))

// Portable serialization round-trip
(let ctx := LibLocale/locale_context!(dir) in
	(LibLocale/load_xml(ctx),
	 let old := LibLocale/use_locale(ctx) in
		(LibLocale/save_serialized(ctx, "FR"),
		 let data := read_file(dir / "FR.serialized") in
			(check("serialized magic LOC2", left(data, 4) = "LOC2"),
			 LibLocale/reset_locale(),
			 check("serialized reload succeeds", LibLocale/load_serialized("FR")),
			 check("serialized roundtrip term", LibLocale/get_term(ctx, "FR", "APP", "Hello").LibLocale/localized = "Bonjour"),
			 LibLocale/use_locale(old)))))

// reset_locale_with_xml_file with explicit file and no-arg default
(let ctx := LibLocale/locale_context!(dir) in
	(let old := LibLocale/use_locale(ctx) in
		(LibLocale/reset_locale_with_xml_file(dir / "new.xml"),
		 check("reset with xml file reloads", LibLocale/get_term(ctx, "DE", "APP", "New term") != LibLocale/unknown_term),
		 LibLocale/use_locale(old))))
(LibLocale/reset_locale_with_xml_file())
(check("reset no-arg loads default xml", LibLocale/get_term("FR", "APP", "Hello") != LibLocale/unknown_term))

// save_xml uses UTF-8 header, restores output and can be called repeatedly
(let ctx := LibLocale/locale_context!(dir) in
	(LibLocale/load_xml(ctx),
	 LibLocale/save_xml(ctx, dir / "out.xml"),
	 LibLocale/save_xml(ctx, dir / "out.xml"),
	 let out := read_file(dir / "out.xml") in
		(check("xml header is utf-8", find(out, "encoding=\"UTF-8\"") > 0),
		 printf("stdout-after-save-xml\n"))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
