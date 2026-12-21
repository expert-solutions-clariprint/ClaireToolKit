// Xmlo module tests
// Build (from Xmlo/, with local Sax/Iconv linked):
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Xmlo -f tests/test.cl -q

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

// --- object round-trip, lists, escaping and error propagation -------------
XoItem <: object(name:string, count:integer, tags:list[string])
(Xmlo/xmlize(XoItem))

(let x := XoItem(name = "hello & <world>", count = 3, tags = list("a", "b")),
	xml := Xmlo/xml!(x)
in (check("xml output is non-empty", length(xml) > 0),
	check("xml escapes text", find(xml, "hello+%26+%3Cworld%3E") > 0),
	let y := Xmlo/unXml!(xml) in
	(check("roundtrip class", y % XoItem),
	 check_eq("roundtrip string", y.name, "hello & <world>"),
	 check("roundtrip integer", y.count = 3),
	 check("roundtrip list", (length(y.tags) = 2) & (y.tags[1] = "a") & (y.tags[2] = "b")))))

// --- errors during leaveTag must propagate --------------------------------
XoFlag <: object(flag:boolean)
(Xmlo/xmlize(XoFlag))
(let raised := (try (Xmlo/unXml!("<nsXmlo:XoFlag><nsXmlo:flag>notbool</nsXmlo:flag></nsXmlo:XoFlag>"), false)
                 catch any true) in
	check("conversion error propagates", raised))

// --- table (Entry1) round-trip --------------------------------------------
XoMap <: object(vals:table)
[close(self:XoMap) : XoMap ->
	if unknown?(vals, self) self.vals := make_table(string, integer, 0),
	self]
(Xmlo/xmlize(XoMap))

(let m := make_table(string, integer, 0) in
	(m["a"] := 1, m["b"] := 2,
	 let x := XoMap(vals = m),
		xml := Xmlo/xml!(x) in
	 (check("table entries serialized", (find(xml, "valsEntry") > 0) & (find(xml, "key=\"a\"") > 0)),
	  let y := Xmlo/unXml!(xml) in
		(check("table roundtrip a", y.vals["a"] = 1),
		 check("table roundtrip b", y.vals["b"] = 2)))))

// --- charset conversion direction (ISO-8859-1 input -> UTF-8 parser) ------
(let latin := string!(char!(99)) /+ string!(char!(97)) /+ string!(char!(102)) /+ string!(char!(233)),
	xml := "<claire:string>" /+ latin /+ "</claire:string>",
	res := Xmlo/unXml!(port!(xml), "ISO-8859-1")
in check("charset conversion direction", (res % string) & (length(res as string) = 4) & ((res as string)[4] = char!(233))))

// --- CSV / CSV list removal did not break basic parsing -------------------
(check("unXml simple integer", Xmlo/unXml!("<claire:integer>42</claire:integer>") = 42),
 check("unXml simple string", Xmlo/unXml!("<claire:string>ok</claire:string>") = "ok"))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
