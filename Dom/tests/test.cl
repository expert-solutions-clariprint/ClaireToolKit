// Dom module tests
// Build (from Dom/, with local Sax linked):
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Dom -f tests/test.cl -q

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

// Parse, inspect, escape and round-trip
(let raw := "<root a=\"x &quot;q&quot; &amp; &lt;tag&gt;\" b=\"single &apos;s&quot;\"><child>text &lt; &amp; &gt; &quot;q&quot; &apos;s&apos;</child><empty/></root>",
	d := Dom/makeXMLDoc(raw),
	root := Dom/children(d)[1],
	child := Dom/children(root)[1]
in (check("one root child", length(Dom/children(d)) = 1),
	check_eq("root tag", root.tagname, "root"),
	check_eq("attribute entity decoding", Dom/nth(root, "a"), "x \"q\" & <tag>"),
	check_eq("single-quoted attribute decode", Dom/nth(root, "b"), "single 's\""),
	check_eq("text entity decoding", child.text, "text < & > \"q\" 's'"),
	check("node count", Dom/count(d) = 4),
	let s := Dom/save(d) in
	(check("save escapes attribute ampersand", find(s, "&amp;") > 0),
	 check("save does not contain raw <tag> attribute", find(s, "a=\"x &quot;q&quot; &amp; &lt;tag&gt;\"") > 0),
	 check("save escapes text", find(s, "&lt; &amp; &gt;") > 0)),
	let f := "/tmp/claire_dom_test.xml" in
	(Dom/save(d, f),
	 check("save creates file", isfile?(f)),
	 let d2 := Dom/makeXMLDocFromFile(f),
		root2 := Dom/children(d2)[1],
		child2 := Dom/children(root2)[1] in
	 (check_eq("filename recorded", d2.filename, f),
	  check_eq("roundtrip attribute", Dom/nth(root2, "a"), "x \"q\" & <tag>"),
	  check_eq("roundtrip attribute single", Dom/nth(root2, "b"), "single 's\""),
	  check_eq("roundtrip text", child2.text, "text < & > \"q\" 's'"),
	  check("roundtrip xpath attribute", length(Dom/xpath_query(d, "root/child")) = 1)))))

// XPath matching and error on empty query
(let d := Dom/makeXMLDoc("<company><employee name='sb'/><employee name='joe'/><other/></company>") in
	(check("xpath wildcard", length(Dom/xpath_query(d, "company/employee")) = 2),
	 check("xpath attribute", length(Dom/xpath_query(d, "company/employee[name='sb']")) = 1),
	 check("xpath no match", length(Dom/xpath_query(d, "company/missing")) = 0),
	 let raised := (try (Dom/xpath_query(d, "   "), false) catch any true) in
		check("empty xpath raises", raised)))

// Missing file raises an explicit error, not a silent empty document
(let raised := (try (Dom/makeXMLDocFromFile("/tmp/claire_dom_missing_file.xml"), false) catch any true) in
	check("missing file raises", raised))

// stdout is usable after save(d, filename)
(printf("stdout-after-save\n"))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
