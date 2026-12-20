// Dotenv module tests
// Run from the Dotenv module directory:
//   claire -os 3 -f tests/test.cl

(load("init.cl"))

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

[load_fails(filename:string) : boolean ->
	let failed? := false
	in (try (Dotenv/loadenv(filename), none)
		catch any (failed? := true),
		failed?)]

// --- historical fixture with spaces around '=' ----------------------
(Dotenv/loadenv("tests/.env"))
(check_eq("spaced fixture: empty", getenv("empty"), ""))
(check_eq("spaced fixture: simple", getenv("simple"), "Hello, World!"))
(check_eq("spaced fixture: complex", getenv("complex"), "qsdqs^d qsdmsqd=qsd=qsdqsqsd"))
(check_eq("spaced fixture: double quotes", getenv("withquotes"), "Hello, World!"))
(check_eq("spaced fixture: escaped quotes", getenv("withquotes2"), "Hello, World! \" qsdqsd=qsdqsd"))

// --- standard syntax and comments -----------------------------------
(Dotenv/loadenv("tests/syntax.env"))
(check_eq("standard KEY=value", getenv("SIMPLE"), "Hello"))
(check_eq("spaced KEY = value", getenv("SPACES"), "Hello, World!"))
(check_eq("empty value", getenv("EMPTY"), ""))
(check_eq("empty value with spaces", getenv("SPACED_EMPTY"), ""))
(check_eq("hash inside unquoted value", getenv("WITH_HASH"), "value#notcomment"))
(check_eq("inline comment", getenv("WITH_INLINE_COMMENT"), "value"))
(check_eq("plain assignment", getenv("WITH_EXPORT"), "ok"))
(check_eq("export prefix", getenv("EXPORTED"), "exported-value"))
(check_eq("export with spaces", getenv("SPACED_EXPORT"), "spaced"))
(check_eq("double quoted", getenv("DOUBLE_QUOTED"), "Hello, World!"))
(check_eq("double quoted escapes", getenv("DOUBLE_ESCAPES"), "line1\nline2\t\"quoted\" \\ end"))
(check_eq("single quoted literal", getenv("SINGLE_QUOTED"), "literal $HOME \\n \"quotes\""))
(check_eq("single quoted with comment", getenv("SINGLE_WITH_COMMENT"), "value"))
(check_eq("double quoted with comment", getenv("DOUBLE_WITH_COMMENT"), "value"))
(check_eq("equals inside value", getenv("COMPLEX"), "a=b=c"))

// --- error handling --------------------------------------------------
(check("missing file raises error", load_fails("tests/does_not_exist.env")))
(check("missing '=' raises error", load_fails("tests/invalid_missing_eq.env")))
(check("invalid variable name raises error", load_fails("tests/invalid_key.env")))
(check("unterminated quote raises error", load_fails("tests/invalid_quote.env")))
(check("trailing garbage after quote raises error", load_fails("tests/invalid_trailing.env")))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
