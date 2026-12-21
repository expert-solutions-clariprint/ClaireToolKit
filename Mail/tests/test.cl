// Mail module tests
// Build (from Mail/, with local Http linked):
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Mail -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0

[check(name:string, cond:boolean) : void ->
	if cond
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A\n", name))]

[check_eq(name:string, got:string, expected:string) : void ->
	if (got = expected)
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A: expected ~S, got ~S\n", name, expected, got))]

// --- header and recipient construction ------------------------------------
(let e := Mail/email!("from@example.com", "to@example.com") in
	(check_eq("From header", Mail/get_from(e), "from@example.com"),
	 check("To header", "to@example.com" % Mail/get_to(e)),
	 check("Date has time", find(e["Date"] as string, ":") > 0),
	 check_eq("Date has minutes separator", substring(e["Date"] as string,
		find(e["Date"] as string, ":") + 3, find(e["Date"] as string, ":") + 3),
		":")))

(let e := Mail/email!("from@example.com", list("a@example.com", "b@example.com")) in
	let tos := Mail/get_to(e) in
	(check("multiple recipients kept a", "a@example.com" % tos),
	 check("multiple recipients kept b", "b@example.com" % tos),
	 check("multiple recipients count", length(tos) = 2)))

// --- dot-stuffing for SMTP DATA (escapedot? = true) ------------------------
(let e := Mail/email!("from@example.com", "to@example.com") in
	(Mail/print_in_email(e, "text/plain", "7bit"),
	 fwrite("line1\r\n.dot line\r\n..two dots\r\nlast", cout()),
	 Mail/end_of_part(e),
	 let smtp := (print_in_string(), Mail/print_email(e, true), end_of_string()),
		normal := (print_in_string(), Mail/print_email(e, false), end_of_string())
	 in (check("SMTP doubles leading dot", find(smtp, "\r\n..dot line\r\n") > 0),
		 check("SMTP doubles two leading dots", find(smtp, "\r\n...two dots\r\n") > 0),
		 check("normal printing keeps single dot", find(normal, "\r\n.dot line\r\n") > 0))))

// --- attachment file is closed and part is created -------------------------
(shell("echo -n 'attachment-content' > /tmp/claire_mail_attachment.txt"))
(let e := Mail/email!("from@example.com", "to@example.com"),
	a := Mail/add_attachment(e, "/tmp/claire_mail_attachment.txt", "a.txt", "text/plain") in
	(check("attachment part created", a % Mail/singlepart),
	 check("attachment disposition", find(a["Content-Disposition"] as string, "a.txt") > 0),
	 check("attachment content encoded in output",
			find((print_in_string(), Mail/print_email(e, false), end_of_string()),
				 "YXR0YWNobWVudC1jb250ZW50") > 0)))
(shell("rm -f /tmp/claire_mail_attachment.txt"))

// --- simple message parse round-trip ---------------------------------------
(let e := Mail/email!("from@example.com", "to@example.com") in
	(e["Subject"] := "Hello",
	 Mail/print_in_email(e, "text/plain", "7bit"),
	 fwrite("body text", cout()),
	 Mail/end_of_part(e),
	 let raw := (print_in_string(), Mail/print_email(e, false), end_of_string()),
		e2 := Mail/email!(port!(raw)) in
	 (check_eq("parsed From", Mail/get_from(e2), "from@example.com"),
	  check("parsed To", "to@example.com" % Mail/get_to(e2)),
	  check_eq("parsed Subject", Mail/get_subject(e2)[1], "Hello"))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
