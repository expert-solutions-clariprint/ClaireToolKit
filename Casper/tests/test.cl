// Casper module tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Casper -f tests/test.cl -q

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

NUL:string := string!(char!(0))

// --- remote environment filtering -----------------------------------
(let p := port!() in
	(fwrite("CASPER_TEST_SAFE=1" /+ NUL /+
			"LD_PRELOAD=/tmp/evil.so" /+ NUL /+
			"DYLD_INSERT_LIBRARIES=/tmp/evil.dylib" /+ NUL /+
			"BAD-NAME=ignored" /+ NUL /+
			"CASPER_TEST_COMPLEX=a=b=c" /+ NUL /+
			NUL /+
			"CASPER_TEST_AFTER=ignored" /+ NUL,
			p),
		set_index(p, 0),
		Casper/read_environment(p),
		check_eq("safe variable is set", getenv("CASPER_TEST_SAFE"), "1"),
		check_eq("equals inside value is preserved", getenv("CASPER_TEST_COMPLEX"), "a=b=c"),
		check_eq("LD_PRELOAD is blocked", getenv("LD_PRELOAD"), ""),
		check_eq("DYLD_INSERT_LIBRARIES is blocked", getenv("DYLD_INSERT_LIBRARIES"), ""),
		check_eq("invalid variable name is blocked", getenv("BAD-NAME"), ""),
		check_eq("variables after empty entry are ignored", getenv("CASPER_TEST_AFTER"), "")))

// --- pid file creation ----------------------------------------------
(Casper/PID_FILE := "/tmp/claire_casper_test.pid",
 Casper/HAVE_PID_FILE? := true,
 shell("rm -f /tmp/claire_casper_test.pid"),
 Casper/create_pid_file(),
 check("pid file is created", isfile?("/tmp/claire_casper_test.pid")),
 let f := fopen("/tmp/claire_casper_test.pid", "r") in
	(let content := trim(fread(f, 64)) in
		(fclose(f),
		 check("pid file is not empty", length(content) > 0),
		 check_eq("pid file contains current pid", content, string!(getpid())))),
 shell("rm -f /tmp/claire_casper_test.pid"))

// --- pid file removal is idempotent ---------------------------------
// stop scripts may delete the pid file before the server completes its
// SIGTERM/SIGHUP shutdown sequence.
(Casper/PID_FILE := "/tmp/claire_casper_test_remove.pid",
 Casper/HAVE_PID_FILE? := true,
 shell("rm -f /tmp/claire_casper_test_remove.pid"),
 Casper/create_pid_file(),
 check("pid file exists before remove", isfile?("/tmp/claire_casper_test_remove.pid")),
 Casper/remove_pid_file(),
 check("remove_pid_file removes file", not(isfile?("/tmp/claire_casper_test_remove.pid"))),
 Casper/remove_pid_file(),
 check("remove_pid_file called twice does not raise", true),
 Casper/create_pid_file(),
 shell("rm -f /tmp/claire_casper_test_remove.pid"),
 Casper/remove_pid_file(),
 check("remove_pid_file tolerates already removed file", true),
 shell("rm -f /tmp/claire_casper_test_remove.pid"),
 Casper/HAVE_PID_FILE? := false)

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
