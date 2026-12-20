// init file for module Openssl
// created Mon May 10 14:01:39 2004 by claire v3.3.33

// ==== external libraries needed at link time ====
(if (compiler.env = "ntv")
	(let win32_contrib := (realpath(getenv("_")) /- "" /- "" /- "" /- "contrib")
	in (compiler.libraries :add win32_contrib / "lib" / "libssl.lib libcrypto.lib",
		compiler.options[1] :/+ " /I" /+ win32_contrib,
		compiler.options[2] :/+ " /I" /+ win32_contrib,
		compiler.options[3] :/+ " /I" /+ win32_contrib))
else
	(let dirs := list("/opt/local/lib", "/usr/local/opt/openssl@3/lib", "/opt/homebrew/opt/openssl@3/lib", "/usr/local/lib", "/usr/lib/x86_64-linux-gnu", "/usr/lib/aarch64-linux-gnu")
	in (for d in dirs
			(if (isfile?(d / "libssl.dylib") | isfile?(d / "libssl.so") | isfile?(d / "libssl.a"))
				compiler.libraries :add ("-L" /+ d))),
		compiler.libraries :add "-lssl -lcrypto"))

Openssl :: module(
	uses = list(Core),
	made_of = list(
		"common.cl",
		"key.cl",
		"x509.cl",
		"pkcs7.cl",
		"pkcs8.cl",
		"pkcs12.cl",
		"ssl.cl",
		"aes.cl",
		"<openssl/asn1.h>",
		"<openssl/rand.h>",
		"<openssl/ssl.h>",
		"<openssl/rsa.h>",
		"<openssl/dsa.h>",
		"<openssl/err.h>",
		"<openssl/x509v3.h>",
		"<openssl/x509_vfy.h>",
		"<openssl/evp.h>",
		"<openssl/aes.h>",
		"<openssl/pkcs12.h>"),
	source = "source",
	version = "v1.1.0")

(load(Openssl))
