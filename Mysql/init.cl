// init file for module Mysql
//
// Include/library flags are discovered with mysql_config (override the
// command with MYSQL_CONFIG). If mysql_config is unavailable, set
// MYSQL_INCLUDE_DIR and/or MYSQL_LIB_DIR.

MYSQL_HEADER:string := "<mysql/mysql.h>"

(if (compiler.env = "ntv")
	(let lib_dir := (if (isenv?("MYSQL_LIB_DIR") & length(getenv("MYSQL_LIB_DIR")) > 0)
							getenv("MYSQL_LIB_DIR")
						else ".")
	in (compiler.libraries :add (lib_dir /+ "\\libmySQL.lib " /+ lib_dir /+ "\\zlib.lib")))
else
	(let mysql_cmd := (if (isenv?("MYSQL_CONFIG") & length(getenv("MYSQL_CONFIG")) > 0)
							getenv("MYSQL_CONFIG") /+ " --include --libs"
						else "(mysql_config --include --libs 2>/dev/null || mariadb_config --include --libs 2>/dev/null)"),
		flagfile := "/tmp/claire_mysql_flags_" /+ string!(getpid())
	in (shell(mysql_cmd /+ " > " /+ flagfile /+ " 2>/dev/null"),
		if (isfile?(flagfile))
			(let f := fopen(flagfile, "r")
			in (while (not(eof?(f)))
					(let l := trim(freadline(f))
					in (for tok in explode(l, " ")
							(if (length(tok) > 1)
								(if (substring(tok, 1, 2) = "-I")
										(let inc := substring(tok, 3, length(tok))
										in (if (right(inc, 6) = "/mysql" & isfile?(inc /+ "/mysql.h"))
												(let root := substring(inc, 1, length(inc) - 6)
												in (MYSQL_HEADER := "<mysql/mysql.h>",
													compiler.options[1] :/+ " -I" /+ root,
													compiler.options[2] :/+ " -I" /+ root,
													compiler.options[3] :/+ " -I" /+ root))
											else if (right(inc, 8) = "/mariadb")
												(let root := substring(inc, 1, length(inc) - 8)
												in (MYSQL_HEADER := "<mariadb/mysql.h>",
													compiler.options[1] :/+ " -I" /+ root,
													compiler.options[2] :/+ " -I" /+ root,
													compiler.options[3] :/+ " -I" /+ root))
											else
												(compiler.options[1] :/+ " -I" /+ inc,
												compiler.options[2] :/+ " -I" /+ inc,
												compiler.options[3] :/+ " -I" /+ inc)))
									else if (substring(tok, 1, 2) = "-L")
										(let libdir := substring(tok, 3, length(tok)),
											p := find(libdir, "/lib/")
										in (compiler.libraries :add tok,
											if (p > 1)
												compiler.libraries :add ("-L" /+ substring(libdir, 1, p - 1) /+ "/lib")))
									else if (substring(tok, 1, 2) = "-l")
										compiler.libraries :add tok)))),
				fclose(f)),
			shell("rm -f " /+ flagfile))
		else
			(let inc_dir := getenv("MYSQL_INCLUDE_DIR"),
				lib_dir := getenv("MYSQL_LIB_DIR")
			in (if (isenv?("MYSQL_INCLUDE_DIR") & length(inc_dir) > 0)
					(compiler.options[1] :/+ " -I" /+ inc_dir,
					 compiler.options[2] :/+ " -I" /+ inc_dir,
					 compiler.options[3] :/+ " -I" /+ inc_dir),
				if (isenv?("MYSQL_LIB_DIR") & length(lib_dir) > 0)
					(compiler.libraries :add ("-L" /+ lib_dir)),
				compiler.libraries :add "-lmysqlclient -lz -lpthread -ldl")))))

(use_module("Db/v1.0.0"))

Mysql :: module(
	version = "v1.1.0",
	part_of = Db,
	uses = list(Db),
	made_of = list("model", MYSQL_HEADER),
	source = "source")

(begin(Db))
(load(Mysql))
(end(Db))
