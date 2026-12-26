// init file for module Iconv
//
// libiconv paths can be overridden with ICONV_INCLUDE_DIR and ICONV_LIB_DIR.
// On macOS, when ICONV_LIB_DIR is unset, the libdir is derived from the
// `iconv` binary found in PATH.

Iconv :: module(
	uses = list(Core),
	made_of = list("model.cl", "utf8_core.h", "<iconv.h>"),
	source = "source",
	version = "v1.1.0")

(load(Iconv))

// ==== external libraries needed at link time ====
(if (find(compiler.env,"Darwin") > 0)
	(let inc_dir := getenv("ICONV_INCLUDE_DIR"),
		lib_dir := getenv("ICONV_LIB_DIR")
	in (if (isenv?("ICONV_INCLUDE_DIR") & length(inc_dir) > 0)
			(compiler.options[1] :/+ " -I" /+ inc_dir,
			 compiler.options[2] :/+ " -I" /+ inc_dir,
			 compiler.options[3] :/+ " -I" /+ inc_dir),
		if (isenv?("ICONV_LIB_DIR") & length(lib_dir) > 0)
			(compiler.libraries :add ("-L" /+ lib_dir))
		else
			(let flagfile := "/tmp/claire_iconv_flags_" /+ string!(getpid())
			in (shell("dirname $(dirname $(command -v iconv)) > " /+ flagfile /+ " 2>/dev/null"),
				if isfile?(flagfile)
					(let f := fopen(flagfile, "r"),
						prefix := trim(freadline(f))
					in (fclose(f),
						if (length(prefix) > 0 & isdir?(prefix /+ "/lib"))
							(compiler.libraries :add ("-L" /+ prefix /+ "/lib")))),
				if isfile?(flagfile) shell("rm -f " /+ flagfile))),
		compiler.libraries :add "-liconv")))

// Avoid a header name clash with the system <iconv.h> on case-insensitive filesystems.
(Generate/C++PRODUCER.Generate/bad_names :add Iconv.name)
(Generate/C++PRODUCER.Generate/good_names :add symbol!("clIconv"))
