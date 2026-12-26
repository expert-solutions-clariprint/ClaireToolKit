
//*********************************************************************
//* CLAIRE                                            Sylvain Benilan *
//* model.cl                                                          *
//* Copyright (C) 2005 xl. All Rights Reserved                        *
//*********************************************************************


//**********************************************************************
// *   Part 1: model                                                   *
// *   Part 2: API                                                     *
// *   Part 3: MIME headers                                            *
// *   Part 4: Printing                                                *
// *   Part 5: SMTP                                                    *
// *   Part 6: Reading                                                 *
//**********************************************************************

// @author Sylvain Benilan

// @presentation
// The Mail module provide an API to generate and send email on the fly.
// @presentation

//**********************************************************************
// *   Part 1: model                                                   *
//**********************************************************************

// @cat Class model
// An email object is described by parts organised into a hierarchy.
// The email class contain a mainpart slot that can be used to inspect
// the part hierarchy. Parts are either single (singlepart) providing
// a data slot of type port or multiple (multipart) providing a subparts
// slot containing children parts. All parts have their own mime headers
// that are handled with the bracket notation. For instance here is a
// simple method that dumps the part hierarchy of a message :
// \code
// dump_parts(e:Mail/email) : void ->
// 	dump_parts(e.Mail/mainpart, "")
//
// dump_parts(p:Mail/singlepart, indent:string) : void ->
// 	printf("~ASingle part (~A)\n", indent, e["Content-Type"])
//
// dump_parts(p:Mail/multipart, indent:string) : void ->
// 	printf("~AMulti part (~A)\n~I", e["Content-Type"],
// 		for sp in p.Mail/subparts
// 			dump_parts(sp, indent /+ " "))
// \/code
// @cat

part <: ephemeral_object

part <: ephemeral_object(
			parentpart:part,
			mime_headers:list[string],
			old:port,
			data:port)

// @doc Class model
singlepart <: part()

// @doc Class model
multipart <: part(
				boundary:string,
				subparts:list[part])
	
// @doc Class model
email <: ephemeral_object(
			mainpart:part,
			pending_headers:list[string],
			currentpart:part)

(inverse(subparts) := parentpart)



//<sb> add a part to an email, update the current part
// when the added part is a multipart a new unique boundary
// string is created
[add_part(self:email, m:part, typepart:{"","related","mixed","alternative"}) : void ->
	if unknown?(mainpart, self)
		self.mainpart := m,
	if known?(currentpart, self)
		m.parentpart := self.currentpart,
	m.data := port!(),
	case m
		(multipart
			(m.boundary := typepart /+ "--" /+ uid(),
			m["Content-Type"] :=
				"multipart/" /+ typepart /+ ";\r\n\tboundary=\"" /+ m.boundary /+ "\"")),
	self.currentpart := m,
	for i in (1 .. length(self.pending_headers))
		(if (i mod 2 = 1)
			self[self.pending_headers[i]] := self.pending_headers[i + 1]),
	erase(pending_headers, self)]


[hostname() : string
-> let result:string := "" in
	(externC("char *name = (char*)malloc(256); if (name && gethostname(name, 255) == 0) { name[255] = 0; result = copy_string1(name, strlen(name)); } else { result = copy_string1(\"localhost\", 9); } if (name) free(name);"),
	 result)]

//**********************************************************************
// *   Part 2: API                                                     *
//**********************************************************************

// @cat Creating new messages
// The mail module uses the object 'email' to represent an email
// message. The email! method family is used to create a new instance of
// email. For instance let's create a new message with a single recipient :
// \code
// msg :: Mail/email!("sbenilan@claire-language.com", "someone@somedomain.com")
// \/code
// Mail headers are handled using the bracket notation, for instance :
// \code
// (msg["Subject"] := "[claire] Mail module is quite nice")
// \/code
// Notice that by default headers "Mime-Version", "Date", "Message-ID",
// "X-Mailer" are set automatically.
// @cat


// @doc Creating new messages
email!() : email ->
	let e := email()
	in (e["Mime-Version"] := "1.0",
		e["Date"] := strftime("%a, %d %b %Y %H:%M:%S %Z", now()),
		e["X-Mailer"] := "CLAIRE v" /+ release() /+ ", Mail module " /+ Mail.version,
		e)

// @doc Creating new messages
email!(from:string) : email ->
	let e := email!()
	in (e["From"] := from,
		e)

// @doc Creating new messages
email!(from:string, to:string) : email ->
	let e := email!(from)
	in (e["To"] := to,
		e)

// @doc Creating new messages
email!(from:string, tos:subtype[string]) : email ->
	let e := email!(from),
		recips := set<string>()
	in (for to in tos recips :add to,
		e["To"] := build_contact_string(recips),
		e)

// @cat Creating new messages
// Once we have a message instance we may submit a content. The Mail module
// is intended to provide a convenient way for such a task and encourage
// the user to use the Wcl syntax within a redirection scope introduced by
// a balance usage of print_in_xxx/end_of_part methods. The end_of_part
// method would return a so called part object, the user should be
// familiar with the hierarchical structure of parts.\br
// In order to illustrate the usage of print_in_xxx/en_of_part here is a quite
// complete sample that creates a message embedding an attached document and
// composed of two alternatives, a plain text alternative and an HTML alternative
// that refers to an attached image :
// \code
// msg :: Mail/email!("sbenilan@claire-language.com", "someone@somedomain.com")
//
// (msg["Subject"] := "Annual activity report",  // fill in the subject
// Mail/print_in_related(msg),
// 
// 	Mail/print_in_alternative(msg), // we'll define both text and HTML alternative
//
// 		// the text alternative
// 		Mail/print_in_email(msg, "text/plain; charset=ISO-8859-1"),
// 		?>Dear collaborator, please consult our annual report attached to this message<?
// 		Mail/end_of_part(e),
// 
// 		// the HTML alternative with a logo image
// 		Mail/print_in_email(msg, "text/html; charset=ISO-8859-1"), 
// 		?><img src="cid:logo"><br>
// 		Dear collaborator,<br>
// 		please consult our annual report attached to this message<?
// 		Mail/end_of_part(msg),
// 
// 	Mail/end_of_part(msg),
// 	
// 	// here we attach the logo image
// 	let att := Mail/add_attachment(msg, "/path/to/logo.png", "image/png")
// 	in att["Content-ID"] := "logo",
//
// 	// here we attach the PDF document
// 	Mail/add_attachment(msg, "/path/to/annual_report.pdf", "application/pdf"),
// 
// Mail/end_of_part(msg))
// \/code
// @cat

[print_in_multipart(self:email, typepart:string) : multipart ->
	let m := multipart()
	in (add_part(self, m, typepart),
		m.old := use_as_output(m.data),
		m)]

// @doc Creating new messages
[print_in_related(self:email) : multipart -> print_in_multipart(self, "related")]
// @doc Creating new messages
[print_in_mixed(self:email) : multipart -> print_in_multipart(self, "mixed")]
// @doc Creating new messages
[print_in_alternative(self:email) : multipart -> print_in_multipart(self, "alternative")]

// @doc Creating new messages
[print_in_email(self:email, content-type:string) : singlepart ->
	print_in_email(self, content-type, "quoted-printable")]
// @doc Creating new messages
[print_in_email(self:email, content-type:string, content-transfer-encoding:string) : singlepart ->
	let m := singlepart()
	in (add_part(self, m, ""),
		m["Content-Type"] := content-type,
		m["Content-Transfer-Encoding"] := content-transfer-encoding,
		m.old := use_as_output(m.data),
		m)]


// @doc Creating new messages
[end_of_part(self:email) : void ->
	let x := self.currentpart
	in (use_as_output(x.old),
		put(currentpart, self, get(parentpart, x)))]



// @doc Creating new messages
// equivalent to add_attachment(self, src, fname, content-type) where fname
// has been constructed as the last path component of src.
[add_attachment(self:email, src:string, content-type:string) : singlepart ->
	let ps := rfind(src, *fs*)
	in add_attachment(self, src,
				(if (ps > 0) substring(src, ps + 1, length(src))
				else src), content-type)]

// @doc Creating new messages
// add_attachment returns a new part added to the given email.
// it is convenient for attached document or a related image.
// In the latter case a Content-ID header may be defined such to
// link related parts.\br
// A "Content-Disposition" header is automatically added
// to the attachment part and set as inline and specifying fname as the
// file name that should be used for the image.
[add_attachment(self:email, src:string, fname:string, content-type:string) : singlepart ->
	if not(isfile?(src))
		error("Mail: attachment file not found: ~A", src),
	let f := fopen(src, "rb"),
		a := print_in_email(self, content-type, "base64")
	in (try
			(a["Content-Disposition"] := "inline; filename=\"" /+ fname /+ "\"",
			freadwrite(f, cout()),
			end_of_part(self),
			fclose(f),
			a)
		catch any (fclose(f), end_of_part(self), close(exception!())))]


//<sb> API for reading various email adresses contained in the message
[get_from(self:email) : string ->
	let x := self["From"]
	in (if unknown?(x) error("Undefined MIME header 'From'"),
		extract_angular(x as string))]
[get_to(self:email) : set[string] ->
	when x := self["To"]
	in extract_contacts(x as string)
	else set<string>()]
[get_cc(self:email) : set[string] ->
	when x := self["Cc"]
	in extract_contacts(x as string)
	else set<string>()]

//<sb> read the subject line of an email
[get_subject(self:email) : tuple(string, string) ->
	let x := self["Subject"]
	in (if unknown?(x)
			error("The message has no subject"),
		extract_subject(x as string))]

//<sb> set the subject line of an email
[set_subject(self:email, subject:string) : void ->
	self["Subject"] := build_subject(subject)]
[set_subject(self:email, subject:string, enc:string) : void ->
	self["Subject"] := build_subject(subject, enc)]

//<sb> get parts base on a Content-Type wildcard (eg. 'image/*')
[get_part(self:email, ctw:string) : list[singlepart] ->
	let l := list<singlepart>()
	in (fill_part(self.mainpart, ctw, l),
		l)]

	[fill_part(self:multipart, ctw:string, l:list[singlepart]) : void ->
		for p in self.subparts
			fill_part(p, ctw, l)]
	
	[fill_part(self:singlepart, ctw:string, l:list[singlepart]) : void ->
		if match_wildcard?(self["Content-Type"], ctw)
			l add self]

