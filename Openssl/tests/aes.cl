// AES-256-GCM tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Openssl -f tests/aes.cl -q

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

[encrypt_str(data:string, aes_key:string) : string ->
	let inp := port!(),
		out := port!()
	in (fwrite(data, inp),
		set_index(inp, 0),
		Openssl/aes_encrypt(inp, out, aes_key),
		string!(out))]

[decrypt_str(data:string, aes_key:string) : string ->
	let inp := port!(),
		out := port!()
	in (fwrite(data, inp),
		set_index(inp, 0),
		Openssl/aes_decrypt(inp, out, aes_key),
		string!(out))]

[decrypt_fails(data:string, aes_key:string) : boolean ->
	let failed? := false,
		inp := port!(),
		out := port!()
	in (fwrite(data, inp),
		set_index(inp, 0),
		try (Openssl/aes_decrypt(inp, out, aes_key), none)
		catch any (failed? := true),
		failed?)]

[encrypt_fails(data:string, aes_key:string) : boolean ->
	let failed? := false,
		inp := port!(),
		out := port!()
	in (fwrite(data, inp),
		set_index(inp, 0),
		try (Openssl/aes_encrypt(inp, out, aes_key), none)
		catch any (failed? := true),
		failed?)]

KEY1:string := "0123456789abcdef0123456789abcdef"
KEY2:string := "fedcba9876543210fedcba9876543210"

(let enc := encrypt_str("hello world", KEY1) in
	(check("ciphertext includes IV and tag", length(enc) = (11 + 16 + 16)),
	 check_eq("roundtrip text", decrypt_str(enc, KEY1), "hello world"),
	 check("wrong key fails", decrypt_fails(enc, KEY2)),
	 let b := integer!(enc[1]),
		 tampered_iv := string!(char!((b + 1) mod 256)) /+ substring(enc, 2, length(enc))
	 in check("tampered IV fails", decrypt_fails(tampered_iv, KEY1)),
	 let b := integer!(enc[17]),
		 tampered_ct := substring(enc, 1, 16) /+ string!(char!((b + 1) mod 256)) /+ substring(enc, 18, length(enc))
	 in check("tampered ciphertext fails", decrypt_fails(tampered_ct, KEY1)),
	 let b := integer!(enc[length(enc)]),
		 tampered_tag := substring(enc, 1, length(enc) - 1) /+ string!(char!((b + 1) mod 256))
	 in check("tampered tag fails", decrypt_fails(tampered_tag, KEY1)),
	 check("truncated data fails", decrypt_fails(substring(enc, 1, 10), KEY1)),
	 check("missing tag fails", decrypt_fails(substring(enc, 1, 16), KEY1))))

(check_eq("roundtrip empty", decrypt_str(encrypt_str("", KEY1), KEY1), ""))
(check_eq("roundtrip unicode", decrypt_str(encrypt_str("héllo 😀", KEY1), KEY1), "héllo 😀"))

(let data := ""
	in (for i in (1 .. 4096) data :/+ string!(char!(32 + (i mod 90))),
		let enc := encrypt_str(data, KEY1) in
			(check("large roundtrip length", length(enc) = (4096 + 32)),
			 check_eq("large roundtrip content", decrypt_str(enc, KEY1), data))))

(check("invalid key length rejected", encrypt_fails("hello", "too-short")))
(check("decrypt with invalid key length rejected", decrypt_fails(encrypt_str("hello", KEY1), "too-short")))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
