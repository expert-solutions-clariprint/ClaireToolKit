// init file for module Gd
//
// libgd paths can be overridden with GD_INCLUDE_DIR and GD_LIB_DIR.
// Without overrides, pkg-config (gdlib) is queried for the library directory.

(if (compiler.env = "ntv")
	compiler.libraries :add " gd.lib "
else
	(let inc_dir := getenv("GD_INCLUDE_DIR"),
		lib_dir := getenv("GD_LIB_DIR")
	in (if (isenv?("GD_INCLUDE_DIR") & length(inc_dir) > 0)
			(compiler.options[1] :/+ " -I" /+ inc_dir,
			 compiler.options[2] :/+ " -I" /+ inc_dir,
			 compiler.options[3] :/+ " -I" /+ inc_dir),
		if (isenv?("GD_LIB_DIR") & length(lib_dir) > 0)
			(compiler.libraries :add ("-L" /+ lib_dir))
		else
			(let flagfile := "/tmp/claire_gd_flags_" /+ string!(getpid())
			in (shell("pkg-config --libs-only-L gdlib > " /+ flagfile /+ " 2>/dev/null"),
				if isfile?(flagfile)
					(let f := fopen(flagfile, "r")
					in (while (not(eof?(f)))
							(let l := trim(freadline(f))
							in (for tok in explode(l, " ")
									(if (length(tok) > 0)
										(compiler.libraries :add tok)))),
						fclose(f)),
				if isfile?(flagfile) shell("rm -f " /+ flagfile))),
		compiler.libraries :add "-lgd"))))

Gd :: module(
	version = "v1.0.0",
	uses = list(Core),
	made_of = list("gd.h","gdfontg.h","gdfontl.h","gdfontmb.h","gdfonts.h","gdfontt.h",
				"model.cl","utils.cl","sink.h","sink.cpp"),
	source = "source")

(load(Gd))
