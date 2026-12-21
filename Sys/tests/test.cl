// Sys module tests
// Build: claire -os 3 -cm
// Run:   ./Darwin-arm-g++21.0.0/Sys -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0
[check(name:string, cond:boolean) : void ->
	if cond (PASSED :+ 1, printf("ok - ~A\n", name))
	else (FAILED :+ 1, printf("FAIL - ~A\n", name))]

(check("facility constants", (Sys/SYSLOG_DAEMON = 3) & (Sys/SYSLOG_AUTHPRIV = 10) & (Sys/SYSLOG_AUDIT = 13) & (Sys/SYSLOG_FACILITY_ALERT = 14)))
(check("level constants", (Sys/SYSLOG_ALERT = 1) & (Sys/SYSLOG_NOTICE = 5) & (Sys/SYSLOG_DEBUGGING = 7)))
(let p := Sys/syslogport() in
	(Sys/check_options(p, "daemon error pid myapp"),
	 check("facility daemon", p.facility = Sys/SYSLOG_DAEMON),
	 check("level error", p.level = Sys/SYSLOG_ERROR),
	 check("logname option", p.logname = "myapp"),
	 check("write_port returns length", Sys/write_port(p, "hello", 5) = 5),
	 check("port opened", p.isopen?),
	 Sys/close_port(p),
	 check("close resets isopen", not(p.isopen?)),
	 check("eof", Sys/eof_port?(p)),
	 check("read_port empty", Sys/read_port(p, nil, 0) = 0)))
(let p := Sys/syslogport!( "local0 warning pid test" ) in
	(check("syslogport! options", (p.target as Sys/syslogport).facility = Sys/SYSLOG_LOCAL0),
	 Sys/close_port(p.target)))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
