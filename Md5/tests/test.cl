// Md5 module tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Md5 -f tests/test.cl -q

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

[md5_file_fails(filename:string) : boolean ->
	let failed? := false
	in (try (Md5/md5_file(filename), none)
		catch any (failed? := true),
		failed?)]

// RFC 1321 test vectors
(check_eq("md5 empty", Md5/md5(""), "d41d8cd98f00b204e9800998ecf8427e"))
(check_eq("md5 abc", Md5/md5("abc"), "900150983cd24fb0d6963f7d28e17f72"))
(check_eq("md5 message digest", Md5/md5("message digest"), "f96b697d7cb7938d525a2f31aaf161d0"))
(check_eq("md5 alphabet", Md5/md5("abcdefghijklmnopqrstuvwxyz"), "c3fcd3d76192e4007dfb496cca67e13b"))

(let d := Md5/md5_digest("abc") in
	(check("md5_digest length", length(d) = 16),
	 check("md5_digest first byte", integer!(d[1]) = 144)))

// File hashing
(check_eq("md5_file fixture", Md5/md5_file("tests/fixture.txt"), "900150983cd24fb0d6963f7d28e17f72"))
(check("md5_file_digest length", length(Md5/md5_file_digest("tests/fixture.txt")) = 16))
(check("missing file raises error", md5_file_fails("tests/does_not_exist.txt")))

// Multi-block file (larger than one 4096-byte read)
(let path := "/tmp/claire_md5_test.txt",
     data := ""
in (for i in (1 .. 10000) data :/+ string!(char!(32 + (i mod 90))),
	let f := fopen(path, "wb")
	in (fwrite(data, f), fclose(f)),
	check_eq("md5_file large", Md5/md5_file(path), Md5/md5(data)),
	shell("rm -f /tmp/claire_md5_test.txt")))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
