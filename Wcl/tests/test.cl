// Wcl module tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Wcl -f tests/test.cl -q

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

[has_header(headers:list[string], prefix:string) : boolean ->
	exists(h in headers | find(h, prefix) > 0)]

// --- session IDs ----------------------------------------------------
(let sid := Wcl/new_session_id() in
	(check("session id length is 26", length(sid) = 26),
	 check("session id contains only digits", digit?(sid)),
	 let sid2 := Wcl/new_session_id() in
		(check("session ids differ", sid != sid2)),
	 check("rnew_session_id returns 26 digits",
		length(Wcl/rnew_session_id()) = 26 & digit?(Wcl/rnew_session_id()))))

// --- session cookie header ------------------------------------------
(setenv("WCL_SESSION="))
(setenv("WCL_SESSION_NAME=WCLSESS"))
(setenv("WCL_SESSION_PATH=/tmp"))
(Wcl/wcl_handler_instance.Http/headers_out := list<string>())
(Wcl/wcl_handler_instance.Http/headers_out_sent? := false)
(Wcl/wcl_handler_instance.claire/session_started? := false)
(Wcl/wcl_handler_instance.claire/session_url? := false)
(Wcl/session_cookie("/app", 7))
(check("session cookie emits Set-Cookie",
	has_header(Wcl/wcl_handler_instance.Http/headers_out, "Set-Cookie: WCL_SESSION=")))
(check("session cookie includes Path",
	has_header(Wcl/wcl_handler_instance.Http/headers_out, "; Path=/app")))
(check("session cookie includes Expires",
	has_header(Wcl/wcl_handler_instance.Http/headers_out, "; Expires=")))
(check("session cookie does not emit Cookie response header",
	not(exists(h in Wcl/wcl_handler_instance.Http/headers_out |
		(length(h) >= 7 & substring(h, 1, 7) = "Cookie:")))))
(check("session id was generated as 26 digits",
	length(getenv("WCL_SESSION")) = 26 & digit?(getenv("WCL_SESSION"))))

// --- session_auto_save does not alter session_started? ---------------
(Wcl/wcl_handler_instance.claire/session_started? := true)
(Wcl/session_auto_save(false))
(check("session_auto_save(false) keeps session started",
	Wcl/wcl_handler_instance.claire/session_started?))
(check("session_auto_save(false) disables auto save",
	not(Wcl/wcl_handler_instance.session_auto_save?)))
(Wcl/session_auto_save(true))

// --- session_destroy without trace_file ------------------------------
(let path := "/tmp/", name := "wcltest", sid := "12345678901234567890123456" in
	(setenv("WCL_SESSION_PATH=" /+ path),
	 setenv("WCL_SESSION_NAME=" /+ name),
	 setenv("WCL_SESSION=" /+ sid),
	 let f := fopen(Wcl/session_file(), "w") in
		(fwrite("data", f), fclose(f)),
	 check("session file exists before destroy", isfile?(Wcl/session_file())),
	 Wcl/session_destroy(),
	 check("session_destroy removes file without trace_file", not(isfile?(Wcl/session_file()))),
	 check_eq("session_destroy clears WCL_SESSION", getenv("WCL_SESSION"), "")))

// --- environment dump redacts secrets --------------------------------
(setenv("WCL_TEST_SECRET=super-secret-value"))
(Wcl/wcl_handler_instance.pid_path := "test")
(let out := port!(),
	 old := use_as_output(out)
in (Wcl/dump_environment(Wcl/wcl_handler_instance),
	use_as_output(old),
	let html := string!(out) in
		(check("environment dump hides secret value", find(html, "super-secret-value") = 0),
		 check("environment dump shows redaction marker", find(html, "********") > 0))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
