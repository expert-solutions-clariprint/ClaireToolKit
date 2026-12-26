// Json module tests
// Run from the Json module directory:
//   claire -os 3 -f tests/test.cl

(load("init.cl"))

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

[encode_to_string(v:any) : string ->
	let p := port!()
	in (Json/encode(v, p),
		string!(p))]

[throws(s:string) : boolean ->
	let failed? := false
	in (try (Json/decode(s), none)
		catch any (failed? := true),
		failed?)]

// --- universal object serializer fixtures ---------------------------
json_user <: object(firstName:string = "Ada", age:integer = 36,
		active?:boolean = true, nested:any = unknown)
json_child <: json_user(extra:float = 1.5)
json_metric <: ephemeral_object(value:integer = 7, label:string = "m")
json_hidden <: object(visible:string = "yes", secret:string = "no")
json_renamed <: object(firstName:string = "Ada")
json_computed <: object(raw:integer = 2)
json_node <: object(name:string = "n", next:any = unknown)

[Json/jsonIgnore?(p:property, self:json_hidden) : boolean ->
	(string!(p.name) = "secret")]

[Json/jsonName(p:property, self:json_renamed) : string ->
	if (string!(p.name) = "firstName") "first_name" else string!(p.name)]

[Json/jsonValue(p:property, self:json_computed) : any ->
	if (string!(p.name) = "raw") (get(p, self) * 10) else get(p, self)]

// --- literals and numbers -------------------------------------------
(check("decode true", Json/decode("true") = true))
(check("decode false", Json/decode("false") = false))
(check("decode null", unknown?(Json/decode("null"))))
(check("decode integer", Json/decode("42") = 42))
(check("decode negative integer", Json/decode("-42") = -42))
(check("decode float", Json/decode("3.14") = 3.14))
(check("decode exponent", Json/decode("1e3") = 1000.0))
(check("decode negative exponent", Json/decode("-1.5e-2") = -0.015))
(check("decode zero", Json/decode("0") = 0))
(check("decode whitespace", Json/decode(" \n\t\r true \n") = true))

// --- strings and escapes --------------------------------------------
(check_eq("decode string", Json/decode("\"hello\""), "hello"))
(check_eq("decode empty string", Json/decode("\"\""), ""))
(check_eq("decode escapes",
	Json/decode("\"a\\nb\\tc\\\"d\\\\e\\/f\""),
	"a\nb\tc\"d\\e/f"))
(check_eq("decode control escapes",
	Json/decode("\"\\b\\f\\r\""),
	string!(char!(8)) /+ string!(char!(12)) /+ "\r"))

(let s := Json/decode("\"\\u00E9\"") in
	(check("decode \\u00E9 length", length(s) = 2),
	 check("decode \\u00E9 bytes", integer!(s[1]) = 195 & integer!(s[2]) = 169)))
(let s := Json/decode("\"\\u20AC\"") in
	(check("decode \\u20AC length", length(s) = 3),
	 check("decode \\u20AC bytes", integer!(s[1]) = 226 & integer!(s[2]) = 130 & integer!(s[3]) = 172)))
(let s := Json/decode("\"\\uD83D\\uDE00\"") in
	(check("decode surrogate pair length", length(s) = 4),
	 check("decode surrogate pair bytes",
		integer!(s[1]) = 240 & integer!(s[2]) = 159 & integer!(s[3]) = 152 & integer!(s[4]) = 128)))

// --- objects and arrays ---------------------------------------------
(let t := Json/decode("{\"a\":1,\"b\":true,\"c\":null}") in
	(check("decode object is table", t % table),
	 check("decode object value", t["a"] = 1),
	 check("decode object boolean", t["b"] = true),
	 check("decode object null", unknown?(t["c"])),
	 check_eq("missing key is empty string", t["missing"], "")))
(let t := Json/decode("{}") in
	(check("decode empty object", t % table),
	 check_eq("decode empty object missing key is empty string", t["anything"], "")))
(check("decode array", (Json/decode("[1,2,3]") % list) & (length(Json/decode("[1,2,3]")) = 3)))
(check("decode empty array", (Json/decode("[]") % list) & (length(Json/decode("[]")) = 0)))
(let v := Json/decode("{\n  \"a\": 1,\n  \"b\": [true, false, null]\n}") in
	(check("decode formatted json", v["a"] = 1),
	 check("decode nested array", v["b"][2] = false),
	 check("decode nested null", unknown?(v["b"][3]))))
(let v := Json/decode("{\"a\":[1,{\"b\":null}],\"c\":\"x\"}") in
	(check("decode nested object", v["a"][2] % table),
	 check("decode nested object value", unknown?(v["a"][2]["b"])),
	 check("decode nested string", v["c"] = "x")))
(check("table! default is unknown", unknown?(Json/table!()["missing"])))

// --- port and file decoding -----------------------------------------
(let p := port!() in
	(fwrite("{\"a\":1}", p),
	 let v := Json/decode(p) in
		check("decode port", v["a"] = 1)))
(let p := port!() in
	(fwrite("xx{\"a\":2}", p),
	 set_index(p, 0),
	 fread(p, 2),
	 let v := Json/decode(p) in
		check("decode port from current index", v["a"] = 2)))
(let v := Json/decode_file("tests/fixture.json") in
	(check("decode_file", v["name"] = "claire-json"),
	 check("decode_file array", v["nested"]["items"][3] = false),
	 check("decode_file nested null", unknown?(v["nested"]["items"][4]))))

// --- encoding --------------------------------------------------------
(check_eq("encode string", encode_to_string("hello"), "\"hello\""))
(check_eq("encode string escapes",
	encode_to_string("a\"b\\c\nd\te"),
	"\"a\\\"b\\\\c\\nd\\te\""))
(check_eq("encode control char", encode_to_string(string!(char!(1))), "\"\\u0001\""))
(check_eq("encode integer", encode_to_string(42), "42"))
(check_eq("encode negative integer", encode_to_string(-42), "-42"))
(check_eq("encode float", encode_to_string(1.5), "1.5"))
(check_eq("encode true", encode_to_string(true), "true"))
(check_eq("encode false", encode_to_string(false), "false"))
(check_eq("encode null", encode_to_string(unknown), "null"))
(check_eq("encode list", encode_to_string(list(1, "a", true)), "[1,\"a\",true]"))
(check_eq("encode tuple", encode_to_string(tuple(1, 2)), "[1,2]"))

(let t := Json/table!() in
	(t["a"] := 1,
	 check_eq("encode table", encode_to_string(t), "{\"a\":1}")))
(let t := Json/table!() in
	(t["a"] := unknown,
	 check_eq("encode null table value", encode_to_string(t), "{\"a\":null}")))

(let v := Json/decode("{\"a\":[1,2],\"b\":\"x\"}") in
	(check_eq("roundtrip object", encode_to_string(v), "{\"a\":[1,2],\"b\":\"x\"}")))
(let v := Json/decode("\"\\uD83D\\uDE00\"") in
	(check_eq("roundtrip unicode", encode_to_string(v), "\"😀\"")))

// --- circular references and depth guard -----------------------------
(let l := list<any>() in
	(l :add l,
	 check_eq("encode circular list", encode_to_string(l), "[null]")))
(let t := Json/table!() in
	(t["self"] := t,
	 check_eq("encode circular table", encode_to_string(t), "{\"self\":null}")))

// --- universal object serializer ------------------------------------
(check_eq("encode user object",
	encode_to_string(json_user()),
	"{\"isa\":\"claire:json_user\",\"firstName\":\"Ada\",\"age\":36,\"active?\":true,\"nested\":null}"))
(check_eq("encode inherited object",
	encode_to_string(json_child()),
	"{\"isa\":\"claire:json_child\",\"firstName\":\"Ada\",\"age\":36,\"active?\":true,\"nested\":null,\"extra\":1.5}"))
(check_eq("encode ephemeral object",
	encode_to_string(json_metric()),
	"{\"isa\":\"claire:json_metric\",\"value\":7,\"label\":\"m\"}"))
(let o := json_user() in
	(o.nested := list<any>(1, "x", json_metric()),
	 check_eq("encode nested object value",
		encode_to_string(o),
		"{\"isa\":\"claire:json_user\",\"firstName\":\"Ada\",\"age\":36,\"active?\":true,\"nested\":[1,\"x\",{\"isa\":\"claire:json_metric\",\"value\":7,\"label\":\"m\"}]}")))
(let n := json_node() in
	(n.next := n,
	 check_eq("encode circular object", encode_to_string(n), "{\"isa\":\"claire:json_node\",\"name\":\"n\",\"next\":null}")))
(check_eq("object jsonIgnore hook", encode_to_string(json_hidden()), "{\"isa\":\"claire:json_hidden\",\"visible\":\"yes\"}"))
(check_eq("object jsonName hook", encode_to_string(json_renamed()), "{\"isa\":\"claire:json_renamed\",\"first_name\":\"Ada\"}"))
(check_eq("object jsonValue hook", encode_to_string(json_computed()), "{\"isa\":\"claire:json_computed\",\"raw\":20}"))
(check_eq("qualified class name", encode_to_string(json_user), "\"claire:json_user\""))
(check_eq("qualified property name", encode_to_string(isa), "\"claire:isa\""))
(check_eq("qualified symbol name", encode_to_string(json_user.name), "\"claire:json_user\""))
(check_eq("jsonKey integer", Json/jsonKey(1), "1"))
(check_eq("jsonKey tuple", Json/jsonKey(tuple(1,2)), "[1,2]"))
(let t := make_table(any,any,unknown),
	tupleKey := tuple(1,2)
in (t[1] := "one",
	t[tupleKey] := "tuple",
	let decoded := Json/decode(encode_to_string(t))
	in (check_eq("encode integer key", decoded["1"], "one"),
		check_eq("encode tuple key", decoded["[1,2]"], "tuple"))))
(check_eq("encode char", encode_to_string('a'), "\"a\""))
(check_eq("encode single element set", encode_to_string(set(1)), "[1]"))
(let o := json_user(), path := "/tmp/claire_json_obj_test.json" in
	(Json/encode(o, path),
	 let v := Json/decode_file(path) in
		check("encode object to file", v["firstName"] = "Ada" & v["age"] = 36),
	 shell("rm -f /tmp/claire_json_obj_test.json")))

// --- file encoding ---------------------------------------------------
(let path := "/tmp/claire_json_test.json" in
	(Json/encode(Json/decode("{\"ok\":true}"), path),
	 let v := Json/decode_file(path) in
		check("encode/decode file", v["ok"] = true),
	 shell("rm -f /tmp/claire_json_test.json")))

// --- invalid inputs --------------------------------------------------
(check("reject empty input", throws("")))
(check("reject invalid literal", throws("tru")))
(check("reject invalid object", throws("{bad")))
(check("reject trailing comma array", throws("[1,]")))
(check("reject trailing comma object", throws("{\"a\":1,}")))
(check("reject leading zero", throws("01")))
(check("reject incomplete exponent", throws("1e")))
(check("reject incomplete fraction", throws("1.")))
(check("reject unterminated string", throws("\"unterminated")))
(check("reject invalid escape", throws("\"\\x\"")))
(check("reject control in string", throws("\"a" /+ string!(char!(1)) /+ "b\"")))
(check("reject unpaired high surrogate", throws("\"\\uD800\"")))
(check("reject unpaired low surrogate", throws("\"\\uDC00\"")))
(check("reject trailing characters", throws("1 2")))
(check("reject missing colon", throws("{\"a\" 1}")))
(check("reject non string key", throws("{1:2}")))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0)
	(exit(1))
else
	(exit(0)))
