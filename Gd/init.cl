// init file for module Gd
// created Thu May 22 09:41:31 2003 by claire v3.3.19

(if (compiler.env = "ntv")
	compiler.libraries :add " gd.lib "
else
	(let dirs := list("/opt/local/lib", "/usr/local/lib", "/opt/homebrew/lib", "/sw/lib", "/usr/lib", "/usr/lib/x86_64-linux-gnu", "/usr/lib/aarch64-linux-gnu")
	in (for d in dirs
			(if (isfile?(d / "libgd.dylib") | isfile?(d / "libgd.so") | isfile?(d / "libgd.a"))
				compiler.libraries :add ("-L" /+ d))),
		compiler.libraries :add "-lgd"))

Gd :: module(
	version = "v1.0.0",
	uses = list(Core),
	made_of = list("gd.h","gdfontg.h","gdfontl.h","gdfontmb.h","gdfonts.h","gdfontt.h",
				"model.cl","utils.cl","sink.h","sink.cpp"),
	source = "source")

(load(Gd))
