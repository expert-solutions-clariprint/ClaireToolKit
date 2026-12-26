//**********************************************************************
// *   Part 3: MIME headers                                            *
//**********************************************************************

//<sb> deal with the angular form of an header value (email addresse,
// message-id ...)
extract_angular(self:string) : string ->
	let p1 := find(self,"<"),
		p2 := find(self,">",p1)
	in (if (p1 > 0 & p2 > 0) substring(self, p1 + 1, p2 - 1)
		else self)

build_angular(self:string) : string ->
	(if match_wildcard?(self, "<*>") self
	else "<" /+ self /+ ">")


extract_contacts(self:string) : set[string] ->
	let s := set<string>()
	in (for c in explode(self, ",")
			s :add extract_angular(c),
		s)


build_contact_string(self:string) : string ->
	(if match_wildcard?(self, "*<*.*>*")
		build_contact_string(extract_angular(self))
	else
		(print_in_string(),
		printf("\"~A\" <~A>", self, self),
		end_of_string()))

build_contact_string(self:set[string]) : string ->
	let f? := true
	in (print_in_string(),
		for x in self
			(if f? f? := false else princ(",\r\n\t"),
			princ(build_contact_string(x))),
		end_of_string())

[get_header(l:list[string], h:string) : (string U {unknown}) ->
	let lh := lower(h)
	in when i := some(i in (1 .. length(l)) | i mod 2 = 1 & lower(l[i]) = lh)
		in l[i + 1] else unknown]


//<sb> read a subject line with an encoding according to RFC 4096.
[extract_subject(self:string) : tuple(string, string) ->
	let val := self,
		chs := "iso-8859-1"
	in (if match_wildcard?(self, "=#?*#??#?*#?=")
			let len := length(self),
				p? := rfind(self, "?", len - 2),
				enc := upper(substring(self, p? - 1, p? - 1)),
				p1? := find(self, "?", 3)
			in (val := substring(self, p? + 1, len - 2),
				chs := substring(self, 3, p1? - 1),
				case enc
					({"Q"} val := mime_decode(val),
					{"B"}
						let b64 := port!(val)
						in (print_in_string(),
							decode64(b64, cout()),
							val := end_of_string(),
							fclose(b64)))),
		tuple(val, chs))]

[build_subject(self:string) : string -> build_subject(self, "iso-8859-1")]
[build_subject(self:string, chs:string) : string ->
	if match_wildcard?(self, "=#?*#??#?*#?=") self
	else "=?" /+ chs /+ "?Q?" /+ mime_encode(self) /+ "?="]

[insert_header(l:list[string], h:string, val:string) : void ->
	let lh := lower(h)
	in when i := some(i in (1 .. length(l)) | i mod 2 = 1 & lower(l[i]) = lh)
		in (case lh
				({"from"} l[i + 1] := build_contact_string(val),
				{"message-id"} l[i + 1] := build_angular(val),
				{"to", "cc"}
					let s := extract_contacts(val)
					in l[i + 1] := build_contact_string(s),
				{"subject"}
					l[i + 1] := build_subject(val),
				any l[i + 1] := val))
		else (l :add h,
				case lh
					({"from"} l :add  build_contact_string(val),
					{"message-id"} l :add  build_angular(val),
					{"to", "cc"}
						let s := extract_contacts(val)
						in l :add  build_contact_string(s),
					{"subject"}
						l :add  build_subject(val),
					any l :add  val))]


[nth=(self:email, h:string, val:subtype[string]) : void ->
	nth=(self, h, build_contact_string(set!(val)))]

[nth=(self:email, h:string, val:string) : void ->
	if unknown?(mainpart, self)
		insert_header(self.pending_headers, h, val)
	else nth=(self.mainpart, h, val)]
[nth=(self:part, h:string, val:string) : void ->
	insert_header(self.mime_headers, h, val)]


[nth(self:email, h:string) : (string U {unknown}) ->
	if unknown?(mainpart, self) get_header(self.pending_headers, h)
	else nth(self.mainpart, h)]
[nth(self:part, h:string) : (string U {unknown}) ->
	get_header(self.mime_headers, h)]



//**********************************************************************
// *   Part 4: Printing                                                *
//**********************************************************************


[print_headers(self:part) : void ->
	for i in (1 .. length(self.mime_headers))
		(if (i mod 2 = 1)
			printf("~A: ~A\r\n", self.mime_headers[i], self.mime_headers[i + 1])),
	princ("\r\n")]

[private/print_dot_stuffed(p:port) : void ->
	let line_start := true in
	(while not(eof?(p))
			let c := getc(p) in
			(if (line_start & (c = '.'))
				princ("."),
			 putc(c, cout()),
			 line_start := (c = '\n')))]

[print_content(self:singlepart, escapedot?:boolean) : void ->
	set_index(self.data, 0),
	case self["Content-Transfer-Encoding"]
		({"quoted-printable"}
			let p := self.data in
			(if escapedot?
				let encoded := port!() in
				(fwrite(mime_encode(replace(fread(p),"\r\n","\n")), encoded),
				 set_index(encoded, 0),
				 print_dot_stuffed(encoded),
				 fclose(encoded))
			else while not(eof?(p))
				let l := freadline(p, "\r\n") in
				(princ(mime_encode(l)),
				 if not(eof?(p)) princ("\r\n"))),
		{"base64"}
			encode64(self.data, cout(), 80),
		any
			(if escapedot?
				print_dot_stuffed(self.data)
			else freadwrite(self.data, cout())))]

[print_part(self:singlepart, escapedot?:boolean) : void ->
	print_headers(self),
	print_content(self, escapedot?),
	printf("\r\n")]


[print_part(self:multipart, escapedot?:boolean) : void ->
	print_headers(self),
	for ct in self.subparts
		(printf("--~A\r\n", self.boundary),
		print_part(ct, escapedot?)),
	printf("--~A--\r\n", self.boundary)]

[print_email(self:email, escapedot?:boolean) : void ->
	print_part(self.mainpart, escapedot?)]
	

//**********************************************************************
// *   Part 5: SMTP                                                    *
//**********************************************************************

// @cat Sending message through SMTP
// Once a message has been properly filled we may send the message through
// SMTP using the smtp_send method. Unless smtp_from is specified the "From"
// header of the message will be used to identify the sender with the SMTP
// server. For instance :
// \code
// (Mail/send(msg, "mailhost.somedomain.com"))
// \/code
// @cat

[smtp_check_result(p:port) : string ->
	let l := freadline(p)
	in (//[2] smtp_check_result : ~S // l,
		if not(left(l, 3) % {"250", "252", "220", "354"})
			error("SMTP error : ~A", l),
		if (length(l) > 3 & l[4] = '-') smtp_check_result(p)
		else l)]

[smtp_check_ok(p:port) : boolean ->
	let l := freadline(p)
	in (left(l, 3) % {"250", "252", "220", "354"})]


[smtp_command(self:string, p:port) : string ->
	//[2] smtp_command( ~S , ~S) // self,p,
	fwrite(self, p),
	fwrite("\r\n", p),
	smtp_check_result(p)]

// @doc Sending message through SMTP
[smtp_send(self:email, smtp_server:string) : void ->
	smtp_send(self, smtp_server, self["From"])]

// @doc Sending message through SMTP
[smtp_send(self:email, smtp_server:string, smtp_from:string) : void ->
	smtp_send(self, smtp_server, smtp_from, self["To"])]

[private/smtp_send_session(self:email, smtp_server:string, smtp_port:integer,
							smtp_from:string, smtp_to:string,
							usr:string, pass:string, use_auth?:boolean) : void ->
	let c := client!(smtp_server, smtp_port) in
	(try
		(smtp_check_result(c),
		 if use_auth?
			(smtp_command("EHLO " /+ hostname(), c),
			 smtp_command_auth_plain(usr, pass, c))
		 else if isenv?("SMTP_AUTH")
			(let (u, p) := explode(getenv("SMTP_AUTH"), ":") in
				(smtp_command("EHLO " /+ hostname(), c),
				 smtp_command_auth_plain(u, p, c)))
		 else smtp_command("HELO " /+ hostname(), c),
		 smtp_command("MAIL FROM: <" /+ smtp_from /+ ">", c),
		 when tos := smtp_to
		 in for to in extract_contacts(tos)
			 smtp_command("RCPT TO: <" /+ to /+ ">", c)
		 else error("Undefined email recipients"),
		 smtp_command("DATA", c),
		 let op := use_as_output(c) in
			(try (print_email(self, true), use_as_output(op))
			 catch any (use_as_output(op), close(exception!()))),
		 smtp_command(".", c),
		 smtp_command("QUIT", c),
		 fclose(c))
	 catch any (fclose(c), close(exception!())))]

// @doc Sending message through SMTP
[smtp_send(self:email, smtp_server:string, smtp_from:string, smtp_to:string) : void ->
	smtp_send_session(self, smtp_server, 25, smtp_from, smtp_to, "", "", false)]

[smtp_command_auth_plain(usr:string, pass:string, p:port) : string ->
	let tmp := port!() in
	(try
		(fwrite("\0", tmp),
		 fwrite(usr, tmp),
		 fwrite("\0", tmp),
		 fwrite(pass, tmp),
		 set_index(tmp, 0),
		 fwrite("AUTH PLAIN ", p),
		 encode64(tmp, p, 76),
		 fwrite("\r\n", p),
		 fclose(tmp),
		 smtp_check_result(p))
	 catch any (fclose(tmp), close(exception!())))]

[smtp_send(self:email, smtp_server:string, smtp_from:string, usr:string, pass:string) : void ->
	smtp_send_session(self, smtp_server, 25, smtp_from, self["To"], usr, pass, true)]

[smtp_send(self:email, smtp_server:string, smtp_from:string, usr:string, pass:string, smtpport:integer) : void ->
	smtp_send_session(self, smtp_server, smtpport, smtp_from, self["To"], usr, pass, true)]

[verify(smtp_server:string, smtp_from:string) : string ->
	let c := client!(smtp_server,25),
		rc := ""
	in (smtp_check_result(c),
		smtp_command("HELO server", c),
		rc := smtp_command("VRFY <" /+ smtp_from /+ ">", c),
		fclose(c),
		rc)]

//**********************************************************************
// *   Part 6: Reading                                                 *
//**********************************************************************

// @cat Reading rough message
// The Mail module also provide a way to create a message from a rough
// content that should be supplied (as a readable port) to email!. One
// can inspect message headers using bracket notation and also inspect its
// parts with the email object.
// @cat

//<sb> construct a new email from a message that can be
// read on the given port

// @doc Reading rough message
email!(p:port) : email -> email(mainpart = parse_part(p))


//<sb> read a list of MIME header, stop at the first empty
// header line. take care of headers that span multiple lines
[header_lines(p:port) : list[string] ->
	let l := list<string>()
	in (if not(while not(eof?(p))
			let ln := freadline(p)
			in (if (length(ln) = 0) break(true),
				l :add ln))
			error("Premature end of file while reading email's MIME headers"),
		let i := 2
		in while (i <= length(l))
			(if (left(l[i], 1) % {" ", "\t"})
				(l[i - 1] :/+ "\r\n" /+ l[i],
				nth-(l, i))
			else i :+ 1),
		l)]

extract_boundary(self:string) : string ->
	let marker := find(lower(self), "boundary=") in
	(if (marker = 0)
		error("Failed to extract boundary in MIME header ~S", self),
	 let rest := trim(substring(self, marker + 9, length(self))),
		 semi := find(rest, ";"),
		 raw := (if (semi > 0) substring(rest, 1, semi - 1) else rest) in
	 (raw := trim(raw),
	  if (length(raw) >= 2 & (raw[1] = '"' | raw[1] = '\''))
			raw := substring(raw, 2, length(raw) - 1),
	  raw))

//<sb> parse a single part of the input message. A part is made of
// an header block and a body. A part may have sub-parts (recursive).
// the header block is interpreted and the values of the Content-Type
// and Content-Transfert-Encoding drives the parsing.
// By default the content type is assumed to be text/plain.
parse_part(p:port) : part ->
	let hl := header_lines(p),
		ct := some(l in hl | find(lower(l), "content-type:") = 1)
	in (if unknown?(ct)
			(ct := "Content-type: text/plain",
			hl add ct as string),
		let pp := (if (find(ct, "multipart/related") > 0 |
						find(ct, "multipart/alternative") > 0 |
						find(ct, "multipart/mixed") > 0)
					multipart(boundary = extract_boundary(ct))
				else singlepart())
		in (for h in hl
				let pdot := find(h, ":"),
					hv := substring(h, 1, pdot - 1),
					v := trim(substring(h, pdot + 1, length(h))) 
				in pp[hv] := v,
			case pp
				(multipart
					let br := Http/boundary_reader!(p, "--" /+ pp.boundary)
					in (while not((Http/reach_boundary(br),
									Http/last_boundary?(br)))
							pp.subparts :add parse_part(br),
						fclose(br)),
				singlepart
					(case pp["Content-Transfer-Encoding"]
						({"quoted-printable"}
							pp.data := port!(mime_decode(fread(p))),
						{"base64"}
							(pp.data := port!(),
							decode64(p, pp.data)),
						any
							(pp.data := port!(),
							freadwrite(p, pp.data))))),
			pp))


