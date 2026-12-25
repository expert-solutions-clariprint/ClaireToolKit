// Json module — JSON encoder/decoder for CLAIRE
//
// API:
//   Json/decode(s:string | p:port) : JSON_DATATYPE
//   Json/decode_file(filename:string) : JSON_DATATYPE
//   Json/encode(value, [p:port | filename:string, mode:string]) : boolean | port | void
//   Json/table!() : table
//
// JSON values are mapped to:
//   object -> table (string keys, unknown default)
//   array  -> list
//   string -> string
//   number -> integer or float
//   true/false -> boolean
//   null   -> unknown
//
// Any CLAIRE object (persistent or ephemeral) can be encoded as a JSON object
// by reflecting its class slots. The open properties jsonName, jsonIgnore? and
// jsonValue allow per-class customization.

JSON_DATATYPE :: (table U string U float U integer U boolean U {unknown} U list U tuple)

private/HEX_DIGITS :: "0123456789abcdef"

private/JsonParser <: ephemeral_object(
		src:string,
		pos:integer,
		len:integer)

[private/json_error(self:JsonParser, msg:string) : void ->
	error("JSON error at position ~A: ~A", self.pos, msg)]

[private/is_digit(c:char) : boolean ->
	let code := integer!(c)
	in (code >= 48 & code <= 57)]

[private/skip_ws(self:JsonParser) : void ->
	let goon? := true
	in (while (goon?)
			(if (self.pos > self.len)
				goon? := false
			else let c := self.src[self.pos]
				in (if (c = ' ' | c = '\t' | c = '\n' | c = '\r')
						self.pos :+ 1
					else goon? := false)))]

[private/at(self:JsonParser, c:char) : boolean ->
	if (self.pos <= self.len) self.src[self.pos] = c else false]

[private/at_digit(self:JsonParser) : boolean ->
	if (self.pos <= self.len) is_digit(self.src[self.pos]) else false]

[private/expect_char(self:JsonParser, c:char) : void ->
	if (not(at(self, c)))
		json_error(self, "expected '" /+ string!(c) /+ "'")
	else self.pos :+ 1]

[private/parse_hex4(self:JsonParser) : integer ->
	if ((self.pos + 3) > self.len)
		json_error(self, "incomplete unicode escape"),
	let v1 := hex_value(self, self.src[self.pos]),
		v2 := hex_value(self, self.src[self.pos + 1]),
		v3 := hex_value(self, self.src[self.pos + 2]),
		v4 := hex_value(self, self.src[self.pos + 3])
	in (self.pos :+ 4,
		(v1 * 4096) + (v2 * 256) + (v3 * 16) + v4)]

[private/hex_value(self:JsonParser, c:char) : integer ->
	let code := integer!(c)
	in (if (code >= 48 & code <= 57) code - 48
		else if (code >= 65 & code <= 70) code - 55
		else if (code >= 97 & code <= 102) code - 87
		else (json_error(self, "invalid hexadecimal digit"), 0))]

[private/utf8_of_codepoint(code:integer) : string ->
	if (code < 128)
		string!(char!(code))
	else if (code < 2048)
		string!(char!(192 + (code / 64))) /+
		string!(char!(128 + (code mod 64)))
	else if (code < 65536)
		string!(char!(224 + (code / 4096))) /+
		string!(char!(128 + ((code / 64) mod 64))) /+
		string!(char!(128 + (code mod 64)))
	else
		string!(char!(240 + (code / 262144))) /+
		string!(char!(128 + ((code / 4096) mod 64))) /+
		string!(char!(128 + ((code / 64) mod 64))) /+
		string!(char!(128 + (code mod 64)))]

[private/parse_unicode_escape(self:JsonParser) : string ->
	let code := parse_hex4(self)
	in (if (code >= 55296 & code <= 56319)
			(if (not(at(self, '\\')) | ((self.pos + 1) > self.len))
				json_error(self, "unpaired high surrogate")
			else if (self.src[self.pos + 1] != 'u')
				json_error(self, "unpaired high surrogate"),
			self.pos :+ 2,
			let low := parse_hex4(self)
			in (if (low < 56320 | low > 57343)
					json_error(self, "invalid low surrogate"),
				let cp := 65536 + ((code - 55296) * 1024) + (low - 56320)
				in utf8_of_codepoint(cp)))
		else if (code >= 56320 & code <= 57343)
			(json_error(self, "unpaired low surrogate"), "")
		else utf8_of_codepoint(code))]

[private/parse_string(self:JsonParser) : string ->
	self.pos :+ 1, // skip opening quote
	let res := "",
		done? := false
	in (while (not(done?))
			(if (self.pos > self.len)
				json_error(self, "unterminated string"),
			let c := self.src[self.pos]
			in (if (c = '"')
					(self.pos :+ 1,
					done? := true)
				else if (c = '\\')
					(self.pos :+ 1,
					if (self.pos > self.len)
						json_error(self, "unterminated escape sequence"),
					let e := self.src[self.pos]
					in (self.pos :+ 1,
						if (e = '"')
							res :/+ "\""
						else if (e = '\\')
							res :/+ "\\"
						else if (e = '/')
							res :/+ "/"
						else if (e = 'b')
							res :/+ string!(char!(8))
						else if (e = 'f')
							res :/+ string!(char!(12))
						else if (e = 'n')
							res :/+ "\n"
						else if (e = 'r')
							res :/+ "\r"
						else if (e = 't')
							res :/+ "\t"
						else if (e = 'u')
							res :/+ parse_unicode_escape(self)
						else json_error(self, "invalid escape sequence")))
				else if (integer!(c) < 32)
					json_error(self, "unescaped control character in string")
				else (res :/+ string!(c),
					self.pos :+ 1))),
		res)]

[private/parse_number(self:JsonParser) : (float U integer) ->
	let start := self.pos,
		is_float? := false
	in (if (at(self, '-')) self.pos :+ 1,
		if (self.pos > self.len)
			json_error(self, "invalid number"),
		if (at(self, '0'))
			(self.pos :+ 1,
			if (at_digit(self))
				json_error(self, "leading zeros are not allowed"))
		else if (at(self, '1') | at(self, '2') | at(self, '3') | at(self, '4') | at(self, '5') | at(self, '6') | at(self, '7') | at(self, '8') | at(self, '9'))
			(self.pos :+ 1,
			while (at_digit(self)) (self.pos :+ 1))
		else json_error(self, "invalid number"),
		if (at(self, '.'))
			(is_float? := true,
			self.pos :+ 1,
			if (not(at_digit(self)))
				json_error(self, "invalid fractional part"),
			while (at_digit(self)) (self.pos :+ 1)),
		if (at(self, 'e') | at(self, 'E'))
			(is_float? := true,
			self.pos :+ 1,
			if (at(self, '+') | at(self, '-')) self.pos :+ 1,
			if (not(at_digit(self)))
				json_error(self, "invalid exponent"),
			while (at_digit(self)) (self.pos :+ 1)),
		let tok := substring(self.src, start, self.pos - 1)
		in (if (is_float?) float!(tok) else integer!(tok)))]

[private/expect_literal(self:JsonParser, lit:string, val:JSON_DATATYPE) : JSON_DATATYPE ->
	let l := length(lit)
	in (if ((self.pos + l - 1) > self.len)
			json_error(self, "invalid literal")
		else if (substring(self.src, self.pos, self.pos + l - 1) != lit)
			json_error(self, "invalid literal"),
		self.pos :+ l,
		val)]

[private/parse_value(self:JsonParser) : JSON_DATATYPE ->
	skip_ws(self),
	if (self.pos > self.len)
		json_error(self, "unexpected end of input"),
	let c := self.src[self.pos]
	in (if (c = '{') parse_object(self)
		else if (c = '[') parse_array(self)
		else if (c = '"') parse_string(self)
		else if (c = 't') expect_literal(self, "true", true)
		else if (c = 'f') expect_literal(self, "false", false)
		else if (c = 'n') expect_literal(self, "null", unknown)
		else if (c = '-' | is_digit(c)) parse_number(self)
		else (json_error(self, "unexpected character '" /+ string!(c) /+ "'"), unknown))]

[private/parse_array(self:JsonParser) : list ->
	self.pos :+ 1, // skip '['
	skip_ws(self),
	let res := list<JSON_DATATYPE>()
	in (if (at(self, ']'))
			self.pos :+ 1
		else (let done? := false
			in (while (not(done?))
					(res :add parse_value(self),
					skip_ws(self),
					if (at(self, ','))
						(self.pos :+ 1,
						skip_ws(self),
						if (at(self, ']'))
							json_error(self, "trailing comma in array"))
					else if (at(self, ']'))
						(self.pos :+ 1,
						done? := true)
					else json_error(self, "expected ',' or ']' in array")))),
		res)]

[private/parse_object(self:JsonParser) : table ->
	self.pos :+ 1, // skip '{'
	skip_ws(self),
	// Keep the historical decode default (""): existing applications test
	// missing form/API keys with (_in[k] != "").
	let res := make_table(string, JSON_DATATYPE, "")
	in (if (at(self, '}'))
			self.pos :+ 1
		else (let done? := false
			in (while (not(done?))
					(skip_ws(self),
					if (not(at(self, '"')))
						json_error(self, "expected string key in object"),
					let key := parse_string(self)
					in (skip_ws(self),
						if (not(at(self, ':')))
							json_error(self, "expected ':' after object key"),
						self.pos :+ 1,
						res[key] := parse_value(self),
						skip_ws(self),
						if (at(self, ','))
							(self.pos :+ 1,
							skip_ws(self),
							if (at(self, '}'))
								json_error(self, "trailing comma in object"))
						else if (at(self, '}'))
							(self.pos :+ 1,
							done? := true)
						else json_error(self, "expected ',' or '}' in object"))))),
		res)]

[decode(p:string) : JSON_DATATYPE ->
	let parser := JsonParser(src = p, pos = 1, len = length(p))
	in (let res := parse_value(parser)
		in (skip_ws(parser),
			if (parser.pos <= parser.len)
				json_error(parser, "unexpected trailing character '" /+ string!(parser.src[parser.pos]) /+ "'"),
			res))]

[private/read_all(p:port) : string ->
	let res := "",
		chunk := fread(p, 8192)
	in (while ((length(chunk) > 0))
			(res :/+ chunk,
			chunk := fread(p, 8192)),
		res)]

[decode(p:port) : JSON_DATATYPE -> decode(read_all(p))]

[decode_file(filename:string) : JSON_DATATYPE ->
	if (not(isfile?(filename)))
		error("JSON: file not found: ~A", filename),
	let f := fopen(filename, "r")
	in (try (let res := decode(f) in (fclose(f), res))
		catch any (fclose(f), close(exception!())))]

[table!() : table -> make_table(string, JSON_DATATYPE, unknown)]

// --------------------------------------------------------------------
// Encoding
// --------------------------------------------------------------------

ENCODE_OBJ:list := list<any>()
MAX_DEPTH:integer := 40
CUR_DEPTH:integer := 0

[initCircularGruard() : void -> shrink(ENCODE_OBJ, 0), CUR_DEPTH := 0]

[private/encode_string(self:string) : void ->
	princ("\""),
	for i in (1 .. length(self))
		(let c := self[i],
			code := integer!(c)
		in (if (c = '"')
				princ("\\\"")
			else if (c = '\\')
				princ("\\\\")
			else if (code = 8)
				princ("\\b")
			else if (code = 12)
				princ("\\f")
			else if (code = 10)
				princ("\\n")
			else if (code = 13)
				princ("\\r")
			else if (code = 9)
				princ("\\t")
			else if (code < 32)
				(princ("\\u00"),
				princ(substring(HEX_DIGITS, (code / 16) + 1, (code / 16) + 1)),
				princ(substring(HEX_DIGITS, (code mod 16) + 1, (code mod 16) + 1)))
			else princ(string!(c)))),
	princ("\"")]

[encode(self:{unknown}) : boolean -> princ("null"), true]

[encode(self:string) : boolean -> encode_string(self), true]

[encode(self:tuple) : boolean -> encode(list!(self))]

[encode(self:float) : boolean -> printf("~A", self), true]

[encode(self:integer) : boolean -> printf("~A", self), true]

[encode(self:boolean) : boolean -> if self princ("true") else princ("false"), true]

// Convert a table key to the string required by JSON object syntax.
// Applications can specialize jsonKey for their own key types.
[jsonKey(key:string) : string -> key]
[jsonKey(key:integer) : string -> string!(key)]
[jsonKey(key:float) : string -> string!(key)]
[jsonKey(key:boolean) : string -> if key "true" else "false"]
[jsonKey(key:char) : string -> string!(key)]
[jsonKey(key:symbol) : string -> qualifiedName(key)]
[jsonKey(key:class) : string -> qualifiedName(key)]
[jsonKey(key:property) : string -> qualifiedName(key)]
[jsonKey(key:module) : string -> qualifiedName(key)]
[private/jsonKeyList(values:bag) : string
->	let result := "[",
		first? := true
	in (for value in values
			(if first? first? := false else result :/+ ",",
			result :/+ jsonKey(value)),
		result /+ "]")]
[jsonKey(key:tuple) : string -> jsonKeyList(key)]
[jsonKey(key:bag) : string -> jsonKeyList(key)]
[jsonKey(key:any) : string ->
	try string!(key)
	catch any (error("JSON: unsupported object key type ~S", owner(key)), "")]
(open(jsonKey) := 3)

[encode(self:table) : boolean ->
	if (CUR_DEPTH > MAX_DEPTH | self % ENCODE_OBJ)
		(princ("null"), true)
	else
		(ENCODE_OBJ :add self,
		princ("{"),
		let _graph := self.mClaire/graph,
			first? := true
		in (for i in (1 .. (length(_graph) / 2))
				(let key := _graph[2 * i - 1],
					_value := _graph[2 * i]
				in (if (known?(key))
						(if first? first? := false else princ(","),
						encode_string(jsonKey(key)),
						princ(":"),
						CUR_DEPTH :+ 1,
						encode(_value),
						CUR_DEPTH :- 1)))),
		shrink(ENCODE_OBJ, length(ENCODE_OBJ) - 1),
		princ("}"),
		true)]

[encode(self:list) : boolean ->
	if (CUR_DEPTH > MAX_DEPTH | self % ENCODE_OBJ)
		(princ("null"), true)
	else
		(ENCODE_OBJ :add self,
		princ("["),
		let first? := true
		in (for i in self
				(if first? first? := false else princ(","),
				CUR_DEPTH :+ 1,
				encode(i),
				CUR_DEPTH :- 1)),
		shrink(ENCODE_OBJ, length(ENCODE_OBJ) - 1),
		princ("]"),
		true)]

// --------------------------------------------------------------------
// Universal object serializer
// --------------------------------------------------------------------

jsonName :: property(open = 3)
jsonIgnore? :: property(open = 3)
jsonValue :: property(open = 3)

[jsonName(p:property, self:object) : string -> string!(p.name)]

[jsonIgnore?(p:property, self:object) : boolean -> false]

[jsonValue(p:property, self:object) : any -> get(p, self)]

[qualifiedName(self:symbol) : string ->
	let m := (try self.module! catch any unknown)
	in (if (known?(m) & m % module)
			string!((m as module).name) /+ ":" /+ string!(self)
		else string!(self))]

[qualifiedName(self:class) : string -> qualifiedName(self.name)]

[qualifiedName(self:property) : string -> qualifiedName(self.name)]

[qualifiedName(self:module) : string -> string!(self.name)]

[encode(self:symbol) : boolean -> (encode_string(qualifiedName(self)), true)]

[encode(self:char) : boolean -> (encode_string(string!(self)), true)]

[encode(self:class) : boolean -> (encode_string(qualifiedName(self)), true)]

[encode(self:module) : boolean -> (encode_string(qualifiedName(self)), true)]

[encode(self:property) : boolean -> (encode_string(qualifiedName(self)), true)]

[encode(self:port) : boolean -> princ("null"), true]

[encode(self:bag) : boolean -> encode(list!(self))]

[encode(self:object) : boolean ->
	if (CUR_DEPTH > MAX_DEPTH | self % ENCODE_OBJ)
		(princ("null"), true)
	else
		(ENCODE_OBJ :add self,
		princ("{"),
		let first? := true
		in (for s in owner(self).slots
				(let p := s.selector
				in (if not(jsonIgnore?(p, self))
						(let key := jsonName(p, self),
							value := jsonValue(p, self)
						in (if first? first? := false else princ(","),
							encode_string(key),
							princ(":"),
							CUR_DEPTH :+ 1,
							encode(value),
							CUR_DEPTH :- 1))))),
		shrink(ENCODE_OBJ, length(ENCODE_OBJ) - 1),
		princ("}"),
		true)]

[encode(self:any, p:port) : port ->
	let oldp := use_as_output(p)
	in (initCircularGruard(),
		try (encode(self), use_as_output(oldp))
		catch any (use_as_output(oldp), close(exception!())),
		p)]

[encode(self:any, filename:string, mode:string) : void ->
	let f := fopen(filename, mode)
	in (try (encode(self, f), fclose(f))
		catch any (fclose(f), close(exception!())))]

[encode(self:any, filename:string) : void -> encode(self, filename, "w")]

(open(encode) := 3)
