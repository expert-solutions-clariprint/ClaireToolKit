// Dns module tests
// Build: claire -os 3 -cm
// Run:   ./Darwin-arm-g++21.0.0/Dns -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0
[check(name:string, cond:boolean) : void ->
	if cond (PASSED :+ 1, printf("ok - ~A\n", name))
	else (FAILED :+ 1, printf("FAIL - ~A\n", name))]

(check("missing domain returns empty set", length(Dns/resolve("claire-nxdomain-test.invalid", Dns/T_A)) = 0))
(check("missing AAAA domain returns empty set", length(Dns/resolve("claire-nxdomain-test.invalid", Dns/T_AAAA)) = 0))
(check("resolve returns a set", Dns/resolve("localhost", Dns/T_A) % set[string]))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
