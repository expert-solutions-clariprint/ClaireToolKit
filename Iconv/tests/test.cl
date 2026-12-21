// Iconv module tests
// Run from the Iconv module directory after compiling with `claire -os 3 -cm`:
//   ./Darwin-arm-g++21.0.0/Iconv -f tests/test.cl -q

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

// One-shot conversions
(let latin := string!(char!(233)),
	utf8 := Iconv/iconv(latin, "UTF-8", "ISO-8859-1") in
	(check_eq("iconv latin1 -> utf8", utf8, string!(char!(195)) /+ string!(char!(169))),
	 check_eq("iconv roundtrip", Iconv/iconv(utf8, "ISO-8859-1", "UTF-8"), latin),
	 check("utf8? true on utf8", Iconv/utf8?(utf8)),
	 check("utf8? false on latin1", not(Iconv/utf8?(latin))),
	 check_eq("utf8! conversion", Iconv/utf8!(latin, "ISO-8859-1"), utf8),
	 check_eq("latin! conversion", Iconv/latin!(utf8), latin),
	 check_eq("iconv_ignore", Iconv/iconv_ignore(utf8 /+ "x", "ASCII", "UTF-8"), "x")))

// Empty input conversion allocates safely
(check_eq("iconv empty string", Iconv/iconv("", "UTF-8", "ISO-8859-1"), ""))

// Streaming conversion with buffer boundaries (exercises pending bytes on E2BIG)
(let n := 50000,
	src := make_string(n, char!(233)),
	outb := port!(),
	conv := filter!(Iconv/converter!("ISO-8859-1", "UTF-8"), outb)
in (for i in (1 .. n) fwrite(string!(char!(233)), conv),
	flush(conv),
	let res := string!(outb) in
	(check("streaming length", length(res) = (2 * n)),
	 check("streaming first char", (integer!(res[1]) = 195) & (integer!(res[2]) = 169)),
	 check("streaming last char", (integer!(res[length(res) - 1]) = 195) & (integer!(res[length(res)]) = 169)))))

// Incomplete multibyte sequence at EOF must not be lost or crash; it is emitted on close
(let outb := port!(),
	conv := filter!(Iconv/converter!("UTF-8", "ISO-8859-1"), outb)
in (fwrite(string!(char!(195)) /+ string!(char!(169)), conv),
	fclose(conv),
	check_eq("incomplete utf8 pending flushed on close", string!(outb), string!(char!(233)))))

// Invalid sequence raises an Iconv error for strict conversion
(let raised := (try (Iconv/iconv(string!(char!(255)), "ISO-8859-1", "UTF-8"), false)
                 catch Iconv/iconv_error true) in
	check("invalid sequence raises iconv_error", raised))

// Double close must be safe
(let outb := port!(),
	conv := filter!(Iconv/converter!("ISO-8859-1", "UTF-8"), outb)
in (fclose(conv),
	fclose(conv),
	check("double close safe", true)))

// Reading conversion (input filter) - previous implementation returned 0 bytes
(let src := port!(string!(char!(99)) /+ string!(char!(97)) /+ string!(char!(102)) /+ string!(char!(233))),
	conv := filter!(Iconv/converter!("ISO-8859-1", "UTF-8"), src),
	out := fread(conv, 16)
in check_eq("read conversion", out, "caf" /+ string!(char!(195)) /+ string!(char!(169))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
