// init file for module Postgresql
//
// libpq paths are discovered with pg_config (override the command with
// PG_CONFIG). PG_INCLUDE_DIR / PG_LIB_DIR take precedence when set.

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
	(let pg_config := (if (isenv?("PG_CONFIG") & length(getenv("PG_CONFIG")) > 0)
							getenv("PG_CONFIG")
						else "pg_config"),
		flagfile := "/tmp/claire_pg_flags_" /+ string!(getpid()),
		inc_env := getenv("PG_INCLUDE_DIR"),
		lib_env := getenv("PG_LIB_DIR")
	in (shell(pg_config /+ " --includedir --libdir > " /+ flagfile /+ " 2>/dev/null"),
		let inc := (if (isfile?(flagfile))
						(let f := fopen(flagfile, "r"),
							s := (if eof?(f) "" else trim(freadline(f)))
						in (fclose(f), s))
					else ""),
			libdir := (if (isfile?(flagfile))
						(let f := fopen(flagfile, "r"),
							skip := (if eof?(f) "" else freadline(f)),
							s := (if eof?(f) "" else trim(freadline(f)))
						in (fclose(f), s))
					else ""),
			inc_dir := (if (isenv?("PG_INCLUDE_DIR") & length(inc_env) > 0) inc_env else inc),
			pg_lib := (if (isenv?("PG_LIB_DIR") & length(lib_env) > 0) lib_env else libdir)
		in (if (length(inc_dir) > 0)
				(compiler.options[1] :/+ " -I" /+ inc_dir,
				 compiler.options[2] :/+ " -I" /+ inc_dir,
				 compiler.options[3] :/+ " -I" /+ inc_dir),
			if (length(pg_lib) > 0)
				(compiler.libraries :add ("-L" /+ pg_lib),
				 compiler.libraries :add ("-Wl,-rpath," /+ pg_lib)),
			compiler.libraries :add "-lpq",
			if (isfile?(flagfile)) shell("rm -f " /+ flagfile)))))
