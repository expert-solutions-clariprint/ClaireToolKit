// init file for module Postgresql
// created Thu Mar 31 15:19:29 2005 by claire v3.3.35

(use_module("Db"))

Postgresql :: module(
	uses = list(Db),
	part_of = Db,
	made_of = list("model.cl", "<libpq-fe.h>", "pgdriver.h", "pgdriver.cpp"),
	source = "source",
	version = "v1.1.0")

(begin(Db))
(load(Postgresql))
(end(Db))

// Discover libpq include/library paths via pg_config when available.
(if (compiler.env = "ntv")
	compiler.libraries :add "libpq.lib"
else
	(let flagfile := "/tmp/claire_pg_flags_" /+ string!(getpid())
	in (shell("pg_config --includedir --libdir > " /+ flagfile /+ " 2>/dev/null"),
		if (isfile?(flagfile))
			(let f := fopen(flagfile, "r"),
				inc := trim(freadline(f)),
				libdir := trim(freadline(f))
			in (fclose(f),
				if (length(inc) > 0 & length(libdir) > 0)
					(compiler.options[1] :/+ " -I" /+ inc,
					compiler.options[2] :/+ " -I" /+ inc,
					compiler.options[3] :/+ " -I" /+ inc,
					compiler.libraries :add ("-L" /+ libdir),
					compiler.libraries :add ("-Wl,-rpath," /+ libdir),
					compiler.libraries :add "-lpq")
				else
					(compiler.options[1] :/+ " -I/usr/include/postgresql",
					compiler.options[2] :/+ " -I/usr/include/postgresql",
					compiler.options[3] :/+ " -I/usr/include/postgresql",
					compiler.libraries :add "-lpq")))
		else
			(compiler.options[1] :/+ " -I/usr/include/postgresql",
			compiler.options[2] :/+ " -I/usr/include/postgresql",
			compiler.options[3] :/+ " -I/usr/include/postgresql",
			compiler.libraries :add "-lpq"),
		if (isfile?(flagfile)) shell("rm -f " /+ flagfile))))
