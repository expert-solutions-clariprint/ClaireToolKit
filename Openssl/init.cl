// init file for module Openssl
//
// OpenSSL paths can be overridden with OPENSSL_INCLUDE_DIR / OPENSSL_LIB_DIR
// (or OPENSSL_PREFIX). Otherwise pkg-config is queried, then the compiler's
// default system paths are used.

// ==== external libraries needed at link time ====
(if (compiler.env = "ntv")
	(let win32_contrib := (if (isenv?("OPENSSL_WIN32_DIR") & length(getenv("OPENSSL_WIN32_DIR")) > 0)
								getenv("OPENSSL_WIN32_DIR")
							else realpath(getenv("_")) /- "" /- "" /- "" /- "contrib")
	in (compiler.libraries :add win32_contrib / "lib" / "libssl.lib libcrypto.lib",
		compiler.options[1] :/+ " /I" /+ win32_contrib,
		compiler.options[2] :/+ " /I" /+ win32_contrib,
		compiler.options[3] :/+ " /I" /+ win32_contrib))
else
	(let inc_dir := getenv("OPENSSL_INCLUDE_DIR"),
		lib_dir := getenv("OPENSSL_LIB_DIR"),
		prefix := getenv("OPENSSL_PREFIX")
	in (if (isenv?("OPENSSL_INCLUDE_DIR") & length(inc_dir) > 0)
			(compiler.options[1] :/+ " -I" /+ inc_dir,
			 compiler.options[2] :/+ " -I" /+ inc_dir,
			 compiler.options[3] :/+ " -I" /+ inc_dir)
		else if (isenv?("OPENSSL_PREFIX") & length(prefix) > 0 & isdir?(prefix /+ "/include"))
			(compiler.options[1] :/+ " -I" /+ prefix /+ "/include",
			 compiler.options[2] :/+ " -I" /+ prefix /+ "/include",
			 compiler.options[3] :/+ " -I" /+ prefix /+ "/include"),
		if (isenv?("OPENSSL_LIB_DIR") & length(lib_dir) > 0)
			(compiler.libraries :add ("-L" /+ lib_dir))
		else if (isenv?("OPENSSL_PREFIX") & length(prefix) > 0 & isdir?(prefix /+ "/lib"))
			(compiler.libraries :add ("-L" /+ prefix /+ "/lib"))
		else
			(let libfile := "/tmp/claire_ssl_lib_" /+ string!(getpid()),
				incfile := "/tmp/claire_ssl_inc_" /+ string!(getpid())
			in (shell("pkg-config --libs-only-L openssl > " /+ libfile /+ " 2>/dev/null"),
				shell("pkg-config --cflags-only-I openssl > " /+ incfile /+ " 2>/dev/null"),
				if isfile?(libfile)
					(let f := fopen(libfile, "r")
					in (while (not(eof?(f)))
							(let l := trim(freadline(f))
							in (for tok in explode(l, " ")
									(if (length(tok) > 0)
										(compiler.libraries :add tok)))),
						fclose(f)),
				if isfile?(incfile)
					(let f := fopen(incfile, "r")
					in (while (not(eof?(f)))
							(let l := trim(freadline(f))
							in (for tok in explode(l, " ")
									(if (length(tok) > 0)
										(compiler.options[1] :/+ " " /+ tok,
										 compiler.options[2] :/+ " " /+ tok,
										 compiler.options[3] :/+ " " /+ tok)))),
						fclose(f)),
				if isfile?(libfile) shell("rm -f " /+ libfile),
				if isfile?(incfile) shell("rm -f " /+ incfile))),
		compiler.libraries :add "-lssl -lcrypto")))))
Openssl :: module(
	uses = list(Core),
	made_of = list(
		"common.cl",
		"key.cl",
		"key_ops.cl",
		"x509.cl",
		"x509_pem.cl",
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
		"<openssl/hmac.h>",
		"<openssl/aes.h>",
		"<openssl/pkcs12.h>"),
	source = "source",
	version = "v1.2.0")

(load(Openssl))
