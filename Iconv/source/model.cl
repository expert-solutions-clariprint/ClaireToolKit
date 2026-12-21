
TRACE_DEBUG :: 10
TRACE_API :: 1

iconv_t <: import()

(c_interface(iconv_t,"iconv_t "))


ENCODINGS :: {
			// European
				"ASCII",
				"ISO-8859-1", "ISO-8859-2", "ISO-8859-3",
				"ISO-8859-4", "ISO-8859-5", "ISO-8859-7",
				"ISO-8859-9", "ISO-8859-10", "ISO-8859-13",
				"ISO-8859-14", "ISO-8859-15", "ISO-8859-16",
				"KOI8-R", "KOI8-U", "KOI8-RU",
				"CP1250", "CP1251", "CP1252", "CP1253",
				"CP1254", "CP1257", "CP850", "CP866", "CP437",
				"MacRoman", "MacCentralEurope", "MacIceland",
				"MacCroatian", "MacRomania", "MacCyrillic",
				"MacUkraine", "MacGreek", "MacTurkish", "Macintosh",
			// Japanese
				"ISO-8859-6", "ISO-8859-8",
				"CP1255", "CP1256", "CP862", "CP932",
				"MacHebrew", "MacArabic",
				"EUC-JP", "SHIFT_JIS",
				"ISO-2022-JP", "ISO-2022-JP-2", "ISO-2022-JP-1",
			// Chinese
				"EUC-CN", "HZ", "GBK", "GB18030", "EUC-TW",
				"BIG5", "CP950", "BIG5-HKSCS",
				"ISO-2022-CN", "ISO-2022-CN-EXT",
			// Korean
				"EUC-KR", "CP949", "ISO-2022-KR", "JOHAB",
			// Armenian
				"ARMSCII-8",
			// Georgian
				"Georgian-Academy", "Georgian-PS",
			// Tajik
				"KOI8-T",
			// Thai
				"TIS-620", "CP874", "MacThai",
			// Laotian
				"MuleLao-1", "CP1133",
			// Vietnamese
				"VISCII", "TCVN", "CP1258",
			// Platform specifics
				"HP-ROMAN8", "NEXTSTEP",
			// Full Unicode
				"UTF-7", "UTF-8",
				"UCS-2", "UCS-2BE", "UCS-2LE",
				"UCS-4", "UCS-4BE", "UCS-4LE",
				"UTF-16", "UTF-16BE", "UTF-16LE",
				"UTF-32", "UTF-32BE", "UTF-32LE",
				"C99", "JAVA",
			// Full Unicode, in terms of uint16_t or uint32_t
			// (with machine dependent endianness and alignment)
				"UCS-2-INTERNAL", "UCS-4-INTERNAL"
}

iconv_open_error <: exception(tocode:ENCODINGS, fromcode:ENCODINGS)
iconv_error <: exception(code:integer,info:string = "unknown error")

[self_print(self:iconv_open_error) : void ->
	printf("Iconv error :\nThe conversion from ~A to ~A is not supported  by the implementation",
			self.fromcode, self.tocode)]


[self_print(self:iconv_error) : void ->
	printf("Iconv error (~S) :\n~I", self.code,
		(if (self.code = (#if compiler.loading? externC("EINVAL",integer) else 0))
				printf("An incomplete  multibyte  sequence  has been encountered in the input")
		else if (self.code = (#if compiler.loading? externC("EILSEQ",integer) else 0))
				printf("An invalid multibyte sequence has been encountered in the input")
		else if (self.code = (#if compiler.loading? externC("E2BIG",integer) else 0))
		 	printf("There is not sufficient room in the output buffer")
		else print(self.info)))]
			

[_iconv(s:string, _tocode:ENCODINGS, _fromcode:ENCODINGS, opt:{"","//TRANSLIT","//IGNORE"}) : string ->
	let _to := _tocode /+ opt,
		cd := externC("iconv_open(_to, _fromcode)", iconv_t),
		inbytesleft := length(s),
		outbytesleft := 8 * inbytesleft,
		len := outbytesleft,
		ret := 0
	in (externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(8 * inbytesleft)"),
		if externC("(cd == (iconv_t)-1 ? CTRUE : CFALSE)", boolean) iconv_open_error(tocode = _tocode, fromcode = _fromcode),
		externC("char *inbuf = s; char *outbuf = ClEnv->buffer"),
		externC("int (*fp) (iconv_t, char**, size_t*, char**, size_t*) = (int (*) (iconv_t, char**, size_t*, char**, size_t*))iconv;"),
		ret := externC("(fp(cd, &inbuf, (size_t*)&inbytesleft, &outbuf, (size_t*)&outbytesleft))", integer),
		externC("iconv_close(cd)"),
		if (ret = -1) iconv_error(code = externC("errno", integer)),
		copy(externC("ClEnv->buffer", string), len - outbytesleft))]


[iconv(s:string, _tocode:ENCODINGS, _fromcode:ENCODINGS) : string -> _iconv(s, _tocode, _fromcode, "")]
[iconv_translit(s:string, _tocode:ENCODINGS, _fromcode:ENCODINGS) : string -> _iconv(s, _tocode, _fromcode, "//TRANSLIT")]
// Portable //IGNORE: some iconv implementations (glibc) still report EILSEQ
// with //IGNORE instead of skipping invalid sequences. Use plain conversion and
// explicitly skip bytes that cannot be converted.
[iconv_ignore(s:string, _tocode:ENCODINGS, _fromcode:ENCODINGS) : string ->
	let cd := externC("iconv_open(_tocode, _fromcode)", iconv_t),
		n := length(s),
		inbytesleft := n,
		outbytesleft := (8 * n) + 16,
		len := (8 * n) + 16,
		rc := 0
	in (externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(8 * n + 16)"),
		if externC("(cd == (iconv_t)-1 ? CTRUE : CFALSE)", boolean)
			iconv_open_error(tocode = _tocode, fromcode = _fromcode),
		externC("char *inbuf = s; char *outbuf = ClEnv->buffer;"),
		externC("size_t (*__iconv_fp)(iconv_t, char**, size_t*, char**, size_t*) = (size_t (*)(iconv_t, char**, size_t*, char**, size_t*))iconv;"),
		externC("while (((CL_INT)inbytesleft) > 0) { size_t __r = __iconv_fp(cd, &inbuf, (size_t*)&inbytesleft, &outbuf, (size_t*)&outbytesleft); if (__r == (size_t)-1) { if (errno == EILSEQ || errno == EINVAL) { if (((CL_INT)inbytesleft) > 0) { inbuf++; inbytesleft--; } else break; } else { rc = (CL_INT)errno; break; } } else if (((CL_INT)inbytesleft) <= 0) break; }"),
		externC("iconv_close(cd)"),
		if (rc != 0) iconv_error(code = rc),
		copy(externC("ClEnv->buffer", string), len - outbytesleft))]


UTF8_BASE_ESCAPE_CHAR:string :=  string!(char!(195))

// fast utf8? check only standard latin1 
[utf8?(self:string) : boolean -> _utf8?(self)]

[_utf8?(self:string) : boolean ->
let l := length(self)
in (externC("(utf8::is_valid(self, self + l) ? CTRUE : CFALSE)",boolean))]

[utf8!(self:string) : string -> utf8!(self,"ISO-8859-15")]

[utf8!(self:string,from:ENCODINGS) : string -> if utf8?(self) self else iconv(self,"UTF-8",from)]

[latin!(self:string) : string -> if utf8?(self) iconv_ignore(self,"ISO-8859-15","UTF-8") else self]

converter <: filter(
		input_encoding:ENCODINGS = "ASCII",
		output_encoding:ENCODINGS = "ASCII",
		option:{"","//TRANSLIT","//IGNORE"} = "",
		iconvt:iconv_t,
		n_converted:integer = 0,
		wpending:char*,
		wpending_length:integer = 0,
		rpending:char*,
		rpending_length:integer = 0,
		rpending_pos:integer = 0)

converter!(from:ENCODINGS,to:ENCODINGS,opt:{"","//TRANSLIT","//IGNORE"}) : converter
-> converter(input_encoding = from,output_encoding = to,option = opt )

converter!(from:ENCODINGS,to:ENCODINGS) : converter -> converter!(from,to,"")

[close(self:converter) : converter ->
	if not(known?(iconvt,self))
		(let to_code := self.output_encoding /+ self.option,
			from_code := self.input_encoding,
			cd := externC("iconv_open(to_code, from_code)", iconv_t)
		in (if externC("(cd == (iconv_t)-1 ? CTRUE : CFALSE)", boolean)
				iconv_open_error(tocode = self.output_encoding, fromcode = self.input_encoding),
			self.iconvt := cd)),
	self]

[private/converter_cleanup(self:converter) : void ->
	if known?(iconvt,self)
		(externC("iconv_close(self->iconvt)"),
		erase(iconvt,self)),
	if known?(wpending,self)
		(externC("if (self->wpending) { free(self->wpending); self->wpending = NULL; }"),
		erase(wpending,self)),
	self.wpending_length := 0,
	if known?(rpending,self)
		(externC("if (self->rpending) { free(self->rpending); self->rpending = NULL; }"),
		erase(rpending,self)),
	self.rpending_length := 0,
	self.rpending_pos := 0]

[free!(self:converter) : void ->
	converter_cleanup(self)]

[flush_port(self:converter) : void ->
	if (self.wpending_length > 0)
		write_port(self, self.wpending, 0)]

[close_port(self:converter) : void ->
	if (self.wpending_length > 0)
		flush(self),
	flush(self.target),
	converter_cleanup(self)]

[write_port(self:converter, buf:char*, len:integer) : integer ->
	let plen := self.wpending_length,
		total := plen + len
	in (if (total = 0)
			len
		else
			let inbase := (if (plen = 0)
								buf
							else
								let x := externC("(char*)malloc(plen + len)", char*) in
								(externC("memcpy(x, self->wpending, plen)"),
								externC("memcpy(x + plen, buf, len)"),
								x)),
				inptr := inbase,
				nleft := total,
				outlen := (total * 8) + 16,
				outbase := externC("(char*)malloc(outlen)", char*),
				outptr := outbase,
				nout := outlen,
				converted := 0,
				error_code := 0
			in (if (plen > 0)
					(externC("if (self->wpending) { free(self->wpending); self->wpending = NULL; }"),
					erase(wpending,self),
					self.wpending_length := 0),
				if externC("(outbase == NULL ? CTRUE : CFALSE)", boolean)
					error("Iconv: cannot allocate output buffer"),
				while ((nleft > 0) & (error_code = 0))
					(let n := externC("(int)iconv(self->iconvt, &inptr, (size_t*)&nleft, &outptr, (size_t*)&nout)", integer)
					in (if (n = -1)
							(let code := externC("errno", integer) in
								(if (code = externC("E2BIG", integer) | code = externC("EINVAL", integer))
									(let x := externC("(char*)malloc(nleft)", char*) in
										(if (nleft > 0)
											externC("memcpy(x, inptr, nleft)"),
										self.wpending := x,
										self.wpending_length := nleft),
									nleft := 0)
								else error_code := code))
						else converted :+ n)),
				if ((outlen - nout) > 0)
					write_port(self.target, outbase, outlen - nout),
				externC("if (outbase) free(outbase)"),
				if (plen > 0)
					externC("free(inbase)"),
				if (error_code != 0)
					iconv_error(code = error_code),
				self.n_converted :+ converted,
				len))]

[read_port(self:converter, buf:char*, len:integer) : integer ->
	if (len <= 0)
		0
	else if (self.rpending_pos < self.rpending_length)
		let avail := self.rpending_length - self.rpending_pos,
			n := min(len, avail)
		in (externC("memcpy(buf, self->rpending + self->rpending_pos, n)"),
			self.rpending_pos :+ n,
			n)
	else
		let plen := self.wpending_length,
			insize := 4096,
			inbase := externC("(char*)malloc(plen + insize)", char*)
		in (if externC("(inbase == NULL ? CTRUE : CFALSE)", boolean)
				error("Iconv: cannot allocate input buffer"),
			if (plen > 0)
				(externC("memcpy(inbase, self->wpending, plen)"),
				 externC("free(self->wpending); self->wpending = NULL;"),
				 erase(wpending,self),
				 self.wpending_length := 0),
			let nread := read_port(self.target, externC("inbase + plen", char*), insize),
				nleft := plen + nread,
				inptr := inbase,
				outcap := (nleft * 16) + 64,
				outbase := externC("(char*)malloc(outcap)", char*),
				outptr := outbase,
				nout := outcap,
				error_code := 0
			in (if externC("(outbase == NULL ? CTRUE : CFALSE)", boolean)
					(externC("free(inbase)"),
					 error("Iconv: cannot allocate output buffer")),
				if (nleft > 0)
					while ((nleft > 0) & (error_code = 0))
						let n := externC("(int)iconv(self->iconvt, &inptr, (size_t*)&nleft, &outptr, (size_t*)&nout)", integer)
						in (if (n = -1)
								(let code := externC("errno", integer) in
									(if (code = externC("E2BIG", integer) | code = externC("EINVAL", integer))
										(let x := externC("(char*)malloc(nleft)", char*) in
											(if (nleft > 0)
												externC("memcpy(x, inptr, nleft)"),
											 self.wpending := x,
											 self.wpending_length := nleft),
										 nleft := 0)
									else error_code := code))),
				externC("free(inbase)"),
				if (error_code != 0)
					(externC("if (outbase) free(outbase)"),
					 iconv_error(code = error_code)),
				let produced := outcap - nout,
					n := min(len, produced)
				in (if (n > 0)
						(if (produced > n)
							(self.rpending := outbase,
							 self.rpending_length := produced,
							 self.rpending_pos := n,
							 externC("memcpy(buf, outbase, n)"))
						else (externC("memcpy(buf, outbase, n)"),
							 externC("if (outbase) free(outbase)")),
						 n)
					else (externC("if (outbase) free(outbase)"), 0))))]
