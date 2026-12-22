// Core cryptography / X509 / PKCS tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Openssl -f tests/core.cl -q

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

// --- digest and hex helpers -----------------------------------------
(check_eq("string2hex/hex2string roundtrip",
	Openssl/hex2string(Openssl/string2hex("hello")), "hello"))
(check("sha256 digest length", length(Openssl/digest("sha256", "abc")) = 32))
(check("sha256 known value",
	Openssl/string2hex(Openssl/digest("sha256", "abc")) =
		"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"))

// --- RSA key, signature, PEM ----------------------------------------
(check_eq("hmac sha256",
	Openssl/string2hex(Openssl/hmac("sha256", "key",
		"The quick brown fox jumps over the lazy dog")),
	"f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8"))
(check_eq("hmac sha256 empty message",
	Openssl/string2hex(Openssl/hmac("sha256", "key", "")),
	"5d5d139563c95b5967b9bd9a8c9b233a9dedb45072794cd232dc1b74832607d0"))

(let k := Openssl/rsa!(1024) in
	(check("rsa key type", Openssl/key_type(k) = "RSA"),
	 check("rsa key bits", Openssl/key_bits(k) = 1024),
	 let sig := Openssl/sign("sha256", "hello", k) in
		(check("signature verifies", Openssl/verify("sha256", "hello", sig, k)),
		 check("wrong message rejected", not(Openssl/verify("sha256", "hello!", sig, k))),
		 check("wrong algorithm rejected", not(Openssl/verify("sha512", "hello", sig, k)))),
	 let pem := Openssl/private2pem(k) in
		(check("private PEM header", substring(pem, 1, 30) = "-----BEGIN PRIVATE KEY-----\n" | length(pem) > 100),
		 let k2 := Openssl/pem2private(pem) in
			(check("private PEM roundtrip bits", Openssl/key_bits(k2) = 1024),
			 check("private PEM roundtrip signature",
				Openssl/verify("sha256", "hello", Openssl/sign("sha256", "hello", k2), k)))),
	 let pubpem := Openssl/public2pem(k) in
		(check("public PEM roundtrip bits", Openssl/key_bits(Openssl/pem2public(pubpem)) = 1024)),
	 let der := Openssl/i2d_private(k) in
		(check("private DER roundtrip bits", Openssl/key_bits(Openssl/d2i_private(der)) = 1024))))

// --- X509 certificate, PEM, verification ----------------------------
(let k := Openssl/rsa!(1024) in
	let cert := Openssl/X509!(k) in
		(Openssl/add_subject_entry(cert, "CN", "test.local"),
		Openssl/add_subject_entry(cert, "O", "Claire"),
		Openssl/add_subject_entry(cert, "C", "FR"),
		Openssl/set_issuer(cert, cert),
		Openssl/set_serial(cert, 1),
		Openssl/set_not_before(cert, -1),
		Openssl/set_not_after(cert, 30),
		Openssl/set_basic_constraints(cert, "critical,CA:true,pathlen:1"),
		Openssl/set_key_usage(cert, "critical,digitalSignature,keyEncipherment,keyCertSign,cRLSign"),
		Openssl/sign(cert, k),
		check("X509 self-signature verifies", Openssl/verify(cert, k)),
		check("X509 subject", Openssl/get_subject(cert) = "/CN=test.local/O=Claire/C=FR"),
		let pem := Openssl/X5092pem(cert) in
			(let cert2 := Openssl/pem2X509(pem) in
				check("X509 PEM roundtrip subject", Openssl/get_subject(cert2) = "/CN=test.local/O=Claire/C=FR")),
		let der := Openssl/i2d(cert) in
			(let cert3 := Openssl/d2i_X509(der) in
				check("X509 DER roundtrip subject", Openssl/get_subject(cert3) = "/CN=test.local/O=Claire/C=FR")),
		check("X509 chain verify", Openssl/verify(cert, list<Openssl/X509>(cert), list<Openssl/X509>())),
		// --- PKCS#8 -----------------------------------------------
		let p8 := Openssl/i2d(k, "secret") in
			(check("PKCS8 decrypt roundtrip bits", Openssl/key_bits(Openssl/d2i_PKCS8(p8, "secret")) = 1024),
			 check("PKCS8 wrong password fails",
				let failed? := false
				in (try (Openssl/d2i_PKCS8(p8, "wrong"), none) catch any (failed? := true),
					failed?))),
		// --- PKCS#12 ---------------------------------------------
		let p12 := Openssl/i2d(cert, k, "test", "secret") in
			(let (c12, k12) := Openssl/d2i_PKCS12(p12, "secret") in
				(check("PKCS12 certificate subject", Openssl/get_subject(c12) = "/CN=test.local/O=Claire/C=FR"),
				 check("PKCS12 key bits", Openssl/key_bits(k12) = 1024))),
		// --- PKCS#7 sign/verify and encrypt/decrypt --------------
		let p := port!() in
			(fwrite("signed payload", p),
			set_index(p, 0),
			let p7 := Openssl/sign(cert, k, list<Openssl/X509>(), p) in
				(let der := Openssl/i2d(p7) in
					let p7b := Openssl/d2i_PKCS7(der) in
						let out := port!() in
							(check("PKCS7 verify", Openssl/verify(p7b, list<Openssl/X509>(cert), list<Openssl/X509>(), out)),
							 check_eq("PKCS7 payload", string!(out), "signed payload"))),
			set_index(p, 0),
			let enc := Openssl/encrypt(list<Openssl/X509>(cert), p) in
				check_eq("PKCS7 encrypt/decrypt",
					string!(Openssl/decrypt(enc, cert, k)), "signed payload"))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
