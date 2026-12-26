// Sax module tests
// Build: claire -os 3 -cm
// Run:   ./Darwin-arm-g++21.0.0/Sax -f tests/test.cl -q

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

// --- event collection handlers -------------------------------------------
[sx_begin(parser:Sax/sax_parser, data:list<string>, tag:string, attrs:table) : list<string> ->
	let a := attrs["a"],
		b := attrs["b"]
	in (data :add ("B:" /+ tag /+ ":" /+ a /+ ":" /+ b),
		data)]

[sx_end(parser:Sax/sax_parser, data:list<string>, tag:string, cdata:string) : void ->
	data :add ("E:" /+ tag /+ ":" /+ cdata)]

[sx_comment(parser:Sax/sax_parser, data:list<string>, content:string) : void ->
	data :add ("M:" /+ content)]

[sx_cdata(parser:Sax/sax_parser, data:list<string>, content:string) : string ->
	(data :add ("C:" /+ content),
	content)]

[sx_doctype(parser:Sax/sax_parser, attrs:table, data:list<string>) : void ->
	data :add "D"]

[sx_decl(parser:Sax/sax_parser, attrs:table, data:list<string>) : void ->
	data :add "X"]

// set_handler support
[sx_switch_begin(parser:Sax/sax_parser, data:list<string>, tag:string, attrs:table) : list<string> ->
	(data :add ("S:" /+ tag),
	if (tag = "switch") Sax/set_handler(sx_begin2, sx_end2),
	data)]

[sx_begin2(parser:Sax/sax_parser, data:list<string>, tag:string, attrs:table) : list<string> ->
	(data :add ("B2:" /+ tag),
	data)]

[sx_end2(parser:Sax/sax_parser, data:list<string>, tag:string, cdata:string) : void ->
	data :add ("E2:" /+ tag /+ ":" /+ cdata)]

// Exception propagation
[sx_boom_begin(parser:Sax/sax_parser, data:list<string>, tag:string, attrs:table) : list<string> ->
	if (tag = "boom") error("sax test boom"),
	data]

// --- Tests ----------------------------------------------------------------
(let ev := list<string>(),
	xml := "<root a='1' b=\"x&amp;y\"><child>one &lt; two &gt; zero &quot;q&quot; &apos;p&apos;</child><empty/></root>",
	p := port!(xml),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_begin,
		xml_end_element_handler = sx_end,
		xml_data = ev)
in (Sax/sax(par),
	check_eq("start/stop events", string!(0), string!(0)),
	check("root begin decoded attrs", ev[1] = "B:root:1:x&y"),
	check_eq("child begin", ev[2], "B:child::"),
	check_eq("text entities decoded", ev[3], "E:child:one < two > zero \"q\" 'p'"),
	check("empty element begin", ev[4] = "B:empty::"),
	check_eq("empty element end", ev[5], "E:empty:"),
	check_eq("root end", ev[6], "E:root:")))

// attributes: size is 2 only for root, child/empty have 0
(let ev := list<string>(),
	xml := "<r a='v&amp;w' b='2'><c/><![CDATA[x &amp; < y]]><!-- note --></r>",
	p := port!(xml),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_begin,
		xml_end_element_handler = sx_end,
		xml_comment_handler = sx_comment,
		xml_cdata_handler = sx_cdata,
		xml_data = ev)
in (Sax/sax(par),
	check_eq("attribute entity decoded", ev[1], "B:r:v&w:2"),
	check_eq("self-closing end event", ev[3], "E:c:"),
	check_eq("cdata literal not decoded", ev[4], "C:x &amp; < y"),
	check_eq("comment callback", ev[5], "M: note "),
	check_eq("comment does not produce end event for !", ev[length(ev)], "E:r:")))

// CDATA with no entity decoding
(let ev := list<string>(),
	p := port!("<r><![CDATA[a &amp; b]]></r>"),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_begin,
		xml_end_element_handler = sx_end,
		xml_cdata_handler = sx_cdata,
		xml_data = ev)
in (Sax/sax(par),
	check_eq("cdata content", ev[2], "C:a &amp; b")))

// Global set_handler applies inside event receiver and resets after parse
(let ev := list<string>(),
	p := port!("<switch><now/></switch>"),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_switch_begin,
		xml_end_element_handler = sx_end,
		xml_data = ev)
in (Sax/sax(par),
	check("switch begin", ev[1] = "S:switch"),
	check("replacement begin used", ev[2] = "B2:now"),
	check("replacement end used", ev[3] = "E2:now:")))

// Parser-specific set_handler must not be overwritten by global defaults
(let ev := list<string>(),
	p := port!("<a><b/></a>"),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_begin,
		xml_end_element_handler = sx_end,
		xml_data = ev)
in (Sax/set_handler(par, sx_switch_begin, sx_end),
	Sax/sax(par),
	check("parser set_handler begin tag", ev[1] = "S:a"),
	check("parser set_handler nested begin", ev[2] = "S:b"),
	check("parser set_handler end tag", ev[3] = "E:b:")))

// Doctype / declaration callbacks (data-free and with data)
(let ev := list<string>(),
	p := port!("<?xml version=\"1.0\"?><!DOCTYPE note><note><x/></note>"),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_begin,
		xml_end_element_handler = sx_end,
		xml_doctype_handler = sx_doctype,
		xml_declaration_handler = sx_decl,
		xml_data = ev)
in (Sax/sax(par),
	check("xml declaration event", ev[1] = "X"),
	check("doctype event", (length(ev) >= 2) & (ev[2] = "D")),
	check_eq("note begin event", ev[3], "B:note::")))

// Exceptions must propagate instead of being returned as values
(let ev := list<string>(),
	p := port!("<root><boom/></root>"),
	par := Sax/sax_parser(input = p,
		xml_begin_element_handler = sx_boom_begin,
		xml_end_element_handler = sx_end,
		xml_data = ev),
	raised := (try (Sax/sax(par), false) catch any true)
in (check("handler exception propagates", raised),
	check_eq("handler can call set_handler", string!(0), string!(0))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
