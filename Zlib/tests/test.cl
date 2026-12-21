// Zlib module tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Zlib -f tests/test.cl -q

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

[compress(text:string) : string ->
	let out := port!(),
		gz := Zlib/gziper!(out)
	in (fwrite(text, gz),
		fclose(gz),
		string!(out))]

[decompress(data:string) : string ->
	let inp := port!(),
		out := port!()
	in (fwrite(data, inp),
		set_index(inp, 0),
		let gz := Zlib/gziper!(inp)
		in (freadwrite(gz, out),
			fclose(gz),
			string!(out)))]

(let text := "hello zlib world" in
	(let comp := compress(text) in
		(check("compressed length differs", length(comp) != length(text)),
		 check_eq("gzip roundtrip", decompress(comp), text))))

(let text := ""
	in (for i in (1 .. 5000) text :/+ string!(char!(32 + (i mod 90))),
		let comp := compress(text) in
			(check_eq("large gzip roundtrip", decompress(comp), text))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
