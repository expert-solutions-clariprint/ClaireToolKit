// Http module tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Http -f tests/test.cl -q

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

[throws_parse(s:string) : boolean ->
	let failed? := false
	in (try (Http/parse_content_length(s), none)
		catch any (failed? := true),
		failed?)]

// --- content length parsing -----------------------------------------
(check("empty content length is zero", Http/parse_content_length("") = 0))
(check("blank content length is zero", Http/parse_content_length("  \t ") = 0))
(check("content length parsed", Http/parse_content_length(" 42 ") = 42))
(check("negative content length rejected", throws_parse("-1")))
(check("invalid content length rejected", throws_parse("abc")))

// --- status and URL helpers -----------------------------------------
(check_eq("status 404", Http/status_message(404), "Not Found"))
(check_eq("status 429", Http/status_message(429), "Too Many Requests"))
(check_eq("status 504", Http/status_message(504), "Gateway Timeout"))
(let (https?, host, port, path) := Http/explode_url("https://example.com/a/b") in
	(check("https url detected", https?),
	 check_eq("https url host", host, "example.com"),
	 check("https default port", port = 443),
	 check_eq("https url path", path, "/a/b")))
(let (https?, host, port, path) := Http/explode_url("http://example.com:8080/x") in
	(check("http url detected", not(https?)),
	 check_eq("http url host", host, "example.com"),
	 check("http custom port", port = 8080),
	 check_eq("http url path", path, "/x")))

// --- content-disposition parsing ------------------------------------
(let (name, filename, file?) :=
		Http/explode_content_disposition("Content-Disposition: form-data; name=\"field\"; filename=\"../evil.txt\"") in
	(check_eq("disposition field name", name, "field"),
	 check_eq("disposition filename", filename, "../evil.txt"),
	 check("disposition file flag", file?)))
(let (name, filename, file?) :=
		Http/explode_content_disposition("form-data;name=\"x\";filename=\"a b.txt\"") in
	(check_eq("disposition without spaces name", name, "x"),
	 check_eq("disposition without spaces filename", filename, "a b.txt"),
	 check("disposition without spaces file flag", file?)))
(let (name, filename, file?) :=
		Http/explode_content_disposition("Content-Disposition: form-data; name=\"plain\"") in
	(check_eq("disposition plain name", name, "plain"),
	 check("disposition plain not file", not(file?))))

// --- chunked transfer encoding --------------------------------------
(let target := blob!(),
	 ch := Http/chunker!(target),
	 data := ""
in (for i in (1 .. 2000) data :/+ "x",
	Http/write_port(ch, data, length(data)),
	Http/close_port(ch),
	let out := string!(target) in
		(check("chunked output starts with chunk size", substring(out, 1, 5) = "7d0\r\n"),
		 check("chunked output ends with zero chunk", find(out, "0\r\n\r\n") > 0))))

// --- response headers / gzip ----------------------------------------
(let out := port!(),
	 h := Http/http_handler!(out)
in (h.content-length? := true,
	h.output_gizped? := true,
	Http/ensure_http_headers_sent(h),
	let headers := string!(out) in
		(check("Content-Encoding gzip emitted", find(headers, "Content-Encoding: gzip") > 0),
		 check("Accept-Encoding not emitted as response", find(headers, "Accept-Encoding: gzip") = 0))))

// --- empty CONTENT_LENGTH -------------------------------------------
(setenv("CONTENT_LENGTH="))
(let p := port!() in
	(let spy := Http/content_length_spy!(p) in
		(check("empty CONTENT_LENGTH gives empty spy", Http/eof_port?(spy)))))

// --- multipart parsing and upload path sanitization -----------------
(shell("rm -rf /tmp/claire_http_upload_test && mkdir -p /tmp/claire_http_upload_test"))
(setenv("WCL_UPLOAD_FOLDER=/tmp/claire_http_upload_test"))
(setenv("WCL_SESSION_NAME=session"))
(setenv("WCL_SESSION=abc123"))

(let body := "--BOUNDARY\r\nContent-Disposition: form-data; name=\"file\"; filename=\"../../evil.txt\"\r\nContent-Type: text/plain\r\n\r\nhello upload\r\n--BOUNDARY--\r\n",
	 p := port!(),
	 h := Http/http_handler!(p)
in (fwrite(body, p),
	set_index(p, 0),
	Http/handle_multipart_form_data(h, "multipart/form-data; boundary=\"BOUNDARY\""),
	let fu := $["file"] in
		(check("upload object created", known?(fu)),
		 check_eq("upload sanitized original name", fu.Http/original_name, "evil.txt"),
		 check("upload path stays in folder", find(fu.Http/file_path, "/tmp/claire_http_upload_test/") = 1),
		 check("upload path has no traversal", find(fu.Http/file_path, "..") = 0),
		 check_eq("upload path components sanitized",
			fu.Http/file_path, "/tmp/claire_http_upload_test/session-abc123-file-evil.txt"),
		 check("upload file exists", isfile?(fu.Http/file_path)),
		 let f := fopen(fu.Http/file_path, "r") in
			(let content := fread(f, 64) in
				(fclose(f),
				 check_eq("upload content preserved", content, "hello upload"))))))

(let body := "--B\r\nContent-Disposition: form-data; name=\"field\"\r\n\r\nvalue with = sign\r\n--B--\r\n",
	 p := port!(),
	 h := Http/http_handler!(p)
in (fwrite(body, p),
	set_index(p, 0),
	Http/handle_multipart_form_data(h, "multipart/form-data; boundary=B"),
	check_eq("multipart text field", $["field"], "value with = sign")))

(shell("rm -rf /tmp/claire_http_upload_test"))

// --- urlencoded empty values must stay out of the $ table ----------
(let p := port!(),
	 h := Http/http_handler!(p)
in (fwrite("filled=ok&empty=&zero=0&eq=a=b&encoded=hello+world", p),
	set_index(p, 0),
	Http/handle_x_www_form_urlencoded(h, p),
	check_eq("urlencoded filled value", $["filled"], "ok"),
	check("urlencoded empty value omitted", $["empty"] = false),
	check_eq("urlencoded zero value kept", $["zero"], "0"),
	check_eq("urlencoded equals kept", $["eq"], "a=b"),
	check_eq("urlencoded plus decoded", $["encoded"], "hello world")))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
