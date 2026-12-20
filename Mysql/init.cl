// init file for module Mysql
// created Thu May 22 10:01:04 2003 by claire v3.3.19

MYSQL_HEADER:string := "<mysql/mysql.h>"

(if (compiler.env = "ntv")
	(compiler.libraries :add "c:\\mysql\\lib\\opt\\libmySQL.lib  c:\\mysql\\lib\\opt\\zlib.lib")
else
	(let flagfile := "/tmp/claire_mysql_flags_" /+ string!(getpid())
	in (shell("mysql_config --include --libs > " /+ flagfile /+ " 2>/dev/null"),
		if (isfile?(flagfile))
			(let f := fopen(flagfile, "r")
			in (while (not(eof?(f)))
					(let l := trim(freadline(f))
					in (for tok in explode(l, " ")
							(if (length(tok) > 1)
								(if (substring(tok, 1, 2) = "-I")
										(let inc := substring(tok, 3, length(tok))
										in (if (right(inc, 6) = "/mysql")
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
			(compiler.options[1] :/+ " -I/usr/include/mysql",
			compiler.options[2] :/+ " -I/usr/include/mysql",
			compiler.options[3] :/+ " -I/usr/include/mysql",
			compiler.libraries :add "-lmysqlclient -lz -lpthread -ldl"))))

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
