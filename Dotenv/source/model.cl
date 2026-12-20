// Dotenv module — load KEY=VALUE pairs from a .env file into the environment.
//
// Supported syntax:
//   KEY=value
//   KEY = value
//   export KEY=value
//   # comment lines and inline comments after unquoted values
//   double-quoted values with \n, \r, \t, \", \\, \$ escapes
//   single-quoted literal values
//   empty values (KEY=)

[private/env_error(filename:string, lineno:integer, msg:string) : void ->
	error("Dotenv: ~A:~A: ~A", filename, lineno, msg)]

[private/is_alpha(c:char) : boolean ->
	let code := integer!(c)
	in ((code >= 65 & code <= 90) | (code >= 97 & code <= 122))]

[private/is_digit(c:char) : boolean ->
	let code := integer!(c)
	in (code >= 48 & code <= 57)]

[private/is_key_start(c:char) : boolean ->
	is_alpha(c) | c = '_']

[private/is_key_char(c:char) : boolean ->
	is_alpha(c) | is_digit(c) | c = '_' | c = '.' | c = '-']

[private/validate_key(filename:string, lineno:integer, env_key:string) : void ->
	if (length(env_key) = 0)
		env_error(filename, lineno, "empty variable name"),
	if (not(is_key_start(env_key[1])))
		env_error(filename, lineno, "invalid variable name '" /+ env_key /+ "'"),
	if (length(env_key) > 1)
		for i in (2 .. length(env_key))
			(if (not(is_key_char(env_key[i])))
				env_error(filename, lineno, "invalid character in variable name '" /+ env_key /+ "'"))]

[private/parse_double_quoted(filename:string, lineno:integer, r:string) : string ->
	let n := length(r),
		res := "",
		i := 2,
		closed? := false
	in (while (i <= n & not(closed?))
			(let c := r[i]
			in (if (c = '"')
					(closed? := true,
					i :+ 1)
				else if (c = '\\')
					(if (i >= n)
						env_error(filename, lineno, "unterminated escape sequence"),
					let e := r[i + 1]
					in (i :+ 2,
						if (e = 'n') res :/+ "\n"
						else if (e = 'r') res :/+ "\r"
						else if (e = 't') res :/+ "\t"
						else if (e = '"') res :/+ "\""
						else if (e = '\\') res :/+ "\\"
						else if (e = '$') res :/+ "$"
						else (res :/+ "\\", res :/+ string!(e))))
				else (res :/+ string!(c),
					i :+ 1))),
		if (not(closed?))
			env_error(filename, lineno, "unterminated double-quoted value"),
		let rest := trim(substring(r, i, n))
		in (if (length(rest) > 0 & rest[1] != '#')
				env_error(filename, lineno, "unexpected characters after quoted value"),
			res))]

[private/parse_single_quoted(filename:string, lineno:integer, r:string) : string ->
	let n := length(r),
		res := "",
		i := 2,
		closed? := false
	in (while (i <= n & not(closed?))
			(if (r[i] = '\'')
				(closed? := true,
				i :+ 1)
			else (res :/+ string!(r[i]),
				i :+ 1)),
		if (not(closed?))
			env_error(filename, lineno, "unterminated single-quoted value"),
		let rest := trim(substring(r, i, n))
		in (if (length(rest) > 0 & rest[1] != '#')
				env_error(filename, lineno, "unexpected characters after quoted value"),
			res))]

[private/parse_unquoted(raw:string, r:string) : string ->
	if (r[1] = '#' & length(raw) > 0 & (raw[1] = ' ' | raw[1] = '\t'))
		""
	else
		let n := length(r),
			res := "",
			i := 1,
			done? := false
		in (while (i <= n & not(done?))
				(let c := r[i]
				in (if (c = '#' & i > 1 & (r[i - 1] = ' ' | r[i - 1] = '\t'))
						done? := true
					else (res :/+ string!(c),
						i :+ 1))),
			trim(res))]

[private/parse_value(raw:string, filename:string, lineno:integer) : string ->
	let r := trim(raw)
	in (if (length(r) = 0)
			""
		else if (r[1] = '"')
			parse_double_quoted(filename, lineno, r)
		else if (r[1] = '\'')
			parse_single_quoted(filename, lineno, r)
		else
			parse_unquoted(raw, r))]

[private/process_line(filename:string, lineno:integer, line:string) : void ->
	let l := trim(line)
	in (if (length(l) = 0 | l[1] = '#')
			none
		else
			(if (length(l) > 6)
				(if (substring(l, 1, 6) = "export" & (l[7] = ' ' | l[7] = '\t'))
					l := trim(substring(l, 8, length(l)))),
			if (length(l) = 0 | l[1] = '#')
				none
			else
				let eqpos := find(l, "=")
				in (if (eqpos <= 1)
						env_error(filename, lineno, "expected KEY=VALUE")
					else
						(let env_key := trim(substring(l, 1, eqpos - 1)),
							raw_val := (if (eqpos < length(l)) substring(l, eqpos + 1, length(l)) else "")
						in (validate_key(filename, lineno, env_key),
							let env_val := parse_value(raw_val, filename, lineno)
							in (setenv(env_key /+ "=" /+ env_val),
								none))))))]

[loadenv(filename:string) : void ->
	if (not(isfile?(filename)))
		error("Dotenv: file not found: ~A", filename),
	let afile := fopen(filename, "r"),
		lineno := 0
	in (try
			(while (not(eof?(afile)))
				(lineno :+ 1,
				process_line(filename, lineno, freadline(afile))))
		catch any (fclose(afile), close(exception!())),
		fclose(afile))]

[loadenv() : void -> loadenv(pwd() / ".env")] // overload for optional argument


[option_usage(self:{"-dotenv"}) : tuple(string,string,string) ->
	tuple("dotenv", "-dotenv", "Load environment variables from a .env file in the current directory.")]


[option_respond(self:{"-dotenv"},l: list) : void -> loadenv()]


[option_usage(self:{"-file-env"}) : tuple(string,string,string) ->
	tuple("dotenv", "-file-env <filename>", "Load environment variables from a specified file.")]


[option_respond(self:{"-file-env"},l: list) : void
-> if (not(l)) invalid_option_argument(),
   loadenv(l[1]),
   l << 1]
