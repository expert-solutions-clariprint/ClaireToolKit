
// *********************************************************************
// * CLAIRE                                            Sylvain Benilan *
// * model.cl                                                          *
// * Copyright (C) 2005 xl. All Rights Reserved                        *
// *********************************************************************

// *********************************************************************
// *   1. ISO locale codes                                             *
// *   2. model                                                        *
// *   3. API                                                          *
// *   4. table hashing                                                *
// *   5. serialized form                                              *
// *   6. XML form                                                     *
// *   7. admin API                                                    *
// *********************************************************************

LOCALE_KGB ::  2
LOCALE_FILES :: 0

// *********************************************************************
// *   1. ISO locale codes                                             *
// *********************************************************************

ISO_CODE :: {/* "Afar" */ "AA", /* "Abkhazian" */ "AB", /* "Afrikaans" */ "AF",
		/* "Amharic" */ "AM", /* "Arabic" */ "AR", /* "Assamese" */ "AS",
		/* "Aymara" */ "AY", /* "Azerbaijani" */ "AZ", /* "Bashkir" */ "BA",
		/* "Byelorussian" */ "BE", /* "Bulgarian" */ "BG", /* "Bihari" */ "BH",
		/* "Bislama" */ "BI", /* "Bengali" */ "BN", /* "Tibetan" */ "BO",
		/* "Breton" */ "BR", /* "Catalan" */ "CA", /* "Corsican" */ "CO",
		/* "Czech" */ "CS", /* "Welsh" */ "CY", /* "Danish" */ "DA",
		/* "German" */ "DE", /* "Bhutani" */ "DZ", /* "Greek" */ "EL",
		/* "English" */ "EN", /* "Esperanto" */ "EO", /* "Spanish" */ "ES",
		/* "Estonian" */ "ET", /* "Basque" */ "EU", /* "Persian" */ "FA",
		/* "Finnish" */ "FI", /* "Fiji" */ "FJ", /* "Faeroese" */ "FO",
		/* "French" */ "FR", /* "Frisian" */ "FY", /* "Irish" */ "GA",
		/* "Gaelic" */ "GD", /* "Galician" */ "GL", /* "Guarani" */ "GN",
		/* "Gujarati" */ "GU", /* "Hausa" */ "HA", /* "Hindi" */ "HI",
		/* "Croatian" */ "HR", /* "Hungarian" */ "HU", /* "Armenian" */ "HY",
		/* "Interlingua" */ "IA", /* "Interlingue" */ "IE", /* "Inupiak" */ "IK",
		/* "Indonesian" */ "IN", /* "Icelandic" */ "IS", /* "Italian" */ "IT",
		/* "Hebrew" */ "IW", /* "Japanese" */ "JA", /* "Yiddish" */ "JI",
		/* "Javanese" */ "JW", /* "Georgian" */ "KA", /* "Kazakh" */ "KK",
		/* "Greenlandic" */ "KL", /* "Cambodian" */ "KM", /* "Kannada" */ "KN",
		/* "Korean" */ "KO", /* "Kashmiri" */ "KS", /* "Kurdish" */ "KU",
		/* "Kirghiz" */ "KY", /* "Latin" */ "LA", /* "Lingala" */ "LN",
		/* "Laothian" */ "LO", /* "Lithuanian" */ "LT", /* "Latvian" */ "LV",
		/* "Malagasy" */ "MG", /* "Maori" */ "MI", /* "Macedonian" */ "MK",
		/* "Malayalam" */ "ML", /* "Mongolian" */ "MN", /* "Moldavian" */ "MO",
		/* "Marathi" */ "MR", /* "Malay" */ "MS", /* "Maltese" */ "MT",
		/* "Burmese" */ "MY", /* "Nauru" */ "NA", /* "Nepali" */ "NE",
		/* "Dutch" */ "NL", /* "Norwegian" */ "NO", /* "Occitan" */ "OC",
		/* "Oromo" */ "OM", /* "Oriya" */ "OR", /* "Punjabi" */ "PA",
		/* "Polish" */ "PL", /* "Pashto" */ "PS", /* "Portuguese" */ "PT",
		/* "Quechua" */ "QU", /* "Rhaeto-Romance" */ "RM", /* "Kirundi" */ "RN",
		/* "Romanian" */ "RO", /* "Russian" */ "RU", /* "Kinyarwanda" */ "RW",
		/* "Sanskrit" */ "SA", /* "Sindhi" */ "SD", /* "Sangro" */ "SG",
		/* "Serbo-Croatian" */ "SH", /* "Singhalese" */ "SI", /* "Slovak" */ "SK",
		/* "Slovenian" */ "SL", /* "Samoan" */ "SM", /* "Shona" */ "SN",
		/* "Somali" */ "SO", /* "Albanian" */ "SQ", /* "Serbian" */ "SR",
		/* "Siswati" */ "SS", /* "Sesotho" */ "ST", /* "Sudanese" */ "SU",
		/* "Swedish" */ "SV", /* "Swahili" */ "SW", /* "Tamil" */ "TA",
		/* "Tegulu" */ "TE", /* "Tajik" */ "TG", /* "Thai" */ "TH",
		/* "Tigrinya" */ "TI", /* "Turkmen" */ "TK", /* "Tagalog" */ "TL",
		/* "Setswana" */ "TN", /* "Tonga" */ "TO", /* "Turkish" */ "TR",
		/* "Tsonga" */ "TS", /* "Tatar" */ "TT", /* "Twi" */ "TW",
		/* "Ukrainian" */ "UK", /* "Urdu" */ "UR", /* "Uzbek" */ "UZ",
		/* "Vietnamese" */ "VI", /* "Volapuk" */ "VO", /* "Wolof" */ "WO",
		/* "Xhosa" */ "XH", /* "Yoruba" */ "YO", /* "Chinese" */ "ZH",
		/* "Zulu" */ "ZU",
		"?", "DOC"}

// *********************************************************************
// *   2. model                                                        *
// *********************************************************************
language <: ephemeral_object
language <: ephemeral_object(
					iso:ISO_CODE,
					user?:boolean = false,
					virtual?:boolean = false,
					ref:string)

unknown_language :: language(iso = "?",virtual? = true)

[self_print(self:language) : void -> printf("<lang:~S>", get(iso,self))]


term <: ephemeral_object
term <: ephemeral_object(
			translated?:boolean = false,
			user?:boolean = false,
			applicable:string,
			lang:language,
			reference:string,
			localized:string,
			next:term) //<sb> linked list of term

unknown_term :: mClaire/new!(term)

	(unknown_term.applicable := "?",
	unknown_term.lang := unknown_language,
	unknown_term.reference := "?",
	unknown_term.localized := "?")




locale_context <: ephemeral_object(
					languages:list[language],
					locale_path:string,
					reference_file:string = "locale.xml",
					locale_file:string = "user_locale.xml",
					reference_language:language,
					current_locale:language,
					current_applicable:string = "",
					translation_map:list[term])


close(self:locale_context) : locale_context ->
	(self.current_locale := unknown_language,
	self.translation_map := make_list(4095, term, unknown_term),
	self)

[path() : string ->	usr_path()]

[system_path() : string
->	if isenv?("WCL_LOCALE_PATH") getenv("WCL_LOCALE_PATH")
	else if (isenv?("DOCUMENT_ROOT") & isdir?(getenv("DOCUMENT_ROOT") / ".." / "locale"))
			(getenv("DOCUMENT_ROOT") / ".." / "locale")
	else ("/tmp")]

[usr_path() : string
->	if isenv?("WCL_LOCALE_USER_PATH") getenv("WCL_LOCALE_USER_PATH")
	else let root := getenv("DOCUMENT_ROOT")
		in (if (isenv?("HTTP_HOST") & isdir?(root / "../themes" / explode(getenv("HTTP_HOST"),".")[1] / "locale"))
				(root / "../themes" / explode(getenv("HTTP_HOST"),".")[1] / "locale")
			else (system_path()))]


[init_context() : locale_context
->	let ctx := locale_context(current_locale = unknown_language)
	in (ctx.locale_path := usr_path(),
		ctx)]

// BASE_LOCALE_CONTEXT:locale_context := init_context("locale.xml")
// USER_LOCALE_CONTEXT:locale_context := init_context("user_locale.xml")
CURRENT_LOCALE_CONTEXT:locale_context := init_context()

[current_context() : locale_context -> CURRENT_LOCALE_CONTEXT]

locale_context!() : locale_context ->
	let ctx := locale_context()
	in (ctx.locale_path := path(),
		ctx)

locale_context!(self:string) : locale_context ->
	let ctx := locale_context()
	in (ctx.locale_path := self,
		ctx)

use_locale(self:locale_context) : locale_context ->
	let old := CURRENT_LOCALE_CONTEXT
	in (CURRENT_LOCALE_CONTEXT := self,
		old)

[self_print(self:term) : void ->
	if (self = unknown_term) princ("<unknown term>")
	else printf("<~S/~S/~A/~A => ~A>",
			get(lang,self),
			self.user?,
			self.applicable, self.reference, self.localized)]

[get_translated_terms() : list[term] ->
	get_translated_terms(CURRENT_LOCALE_CONTEXT)]
[get_translated_terms(self:locale_context) : list[term] ->
	let l := list<term>()
	in (for t in self.translation_map
			(if (t != unknown_term)
				(if t.translated? l :add t,
				while (t.next != unknown_term)
					(t := t.next,
					if t.translated? l :add t))),
		l)]

// *********************************************************************
// *   3. API                                                          *
// *********************************************************************


[get_applicable() : string -> CURRENT_LOCALE_CONTEXT.current_applicable]
[set_applicable(self:string) : string ->
	let old := CURRENT_LOCALE_CONTEXT.current_applicable
	in (CURRENT_LOCALE_CONTEXT.current_applicable := self,
		old)]


[get_language(self:ISO_CODE,ctx:locale_context) : language
->	when l := some(u in ctx.languages | u.iso = self) in l
	else unknown_language]

[get_language(self:ISO_CODE) : language => get_language(self,CURRENT_LOCALE_CONTEXT)]

[get_locale() : ISO_CODE -> CURRENT_LOCALE_CONTEXT.current_locale.iso]
[set_locale(self:string) : ISO_CODE ->
	//[LOCALE_KGB] set_locale(~S) // self,
	self := upper(self),
	case self (
		ISO_CODE (
			let old:ISO_CODE := CURRENT_LOCALE_CONTEXT.current_locale.iso
			in (//[LOCALE_KGB] ==== set locale ~A (was ~A) ==== // self, CURRENT_LOCALE_CONTEXT.current_locale.iso,
				if (available_locale?(self) | load_locale(self))
					CURRENT_LOCALE_CONTEXT.current_locale := get_language(self)
				else error("Locale ~A is not available", self),
				old)),
		any (error("Locale ~A is not available", self),
			"?"))]

[get_current_locale() : language
->	when i := CURRENT_LOCALE_CONTEXT in i.current_locale
	else unknown_language]

[available_locale?(self:ISO_CODE,ctx:locale_context) : boolean -> 
	//[LOCALE_KGB] available_locale?(~S, ~S) // self, ctx,
	exists(l in ctx.languages | l.iso = self)]
	
[available_locale?(self:ISO_CODE) : boolean -> available_locale?(self,CURRENT_LOCALE_CONTEXT)]

//<sb> find the set of locale that have terms
[get_locale_set() : set[ISO_CODE] -> {l.iso | l in CURRENT_LOCALE_CONTEXT.languages }]

//<sb> return the list of available locales seen as the set of
// serialized resource in the locale directory
[get_serialized_locale_set() : set[ISO_CODE] ->
	get_serialized_locale_set(CURRENT_LOCALE_CONTEXT)]
[get_serialized_locale_set(ctx:locale_context) : set[ISO_CODE] ->
	let res := set<ISO_CODE>()
	in (for e in {replace(e, ".serialized", "") |	
						e in entries(ctx.locale_path, "*.serialized")}
			case e
				(ISO_CODE res :add e),
		res)]

[load_locale(self:ISO_CODE) : boolean ->
	let ok? := false
	in (//[LOCALE_FILES] ==== load locale ~A ==== // self,
		try (load_serialized(self),
			//[LOCALE_FILES] ==== loaded serialized locale ~A ==== // self,
			ok? := true)
		catch any
			(//[LOCALE_FILES] ==== unfound serialized locale ~A ====\n~S // self, exception!(),
			try (load_xml(),
				//[LOCALE_KGB] ==== loaded XML locale ~A ==== // self,
				ok? := true)
			catch any
				(//[LOCALE_FILES] ==== failed to load locale ~A ====\n~S // self, exception!()
				)), ok?)]



[applicable_translate(ctx:locale_context, app:string, ref:string) : string ->
	let t := get_term(ctx,ctx.current_locale, app, ref)
	in (if (t != unknown_term)
			(//[LOCALE_KGB] == translate(~S, ~A) ~S => ~S // ctx.current_locale, app, ref, t.localized,
			t.translated? := true,
			t.localized)
		else
			(//[LOCALE_KGB] == ??? translate(~S, ~A) ~S // ctx.current_locale, app, ref,
			insert_term(ctx,app, ref, ref).translated? := true, //<sb> insert an empty term
			ref))]

[applicable_translate(app:string, ref:string) : string -> applicable_translate(CURRENT_LOCALE_CONTEXT,app, ref)]

[applicable_translate(app:string, ref:string, l:listargs) : string ->
	translate~(applicable_translate(app, ref), l)]


[translate(ctx:locale_context, ref:string) : string -> applicable_translate(ctx,ctx.current_applicable, ref)]
[translate(ref:string) : string -> translate(CURRENT_LOCALE_CONTEXT, ref)]

[translate(ref:string, l:listargs) : string ->
	translate~(applicable_translate(CURRENT_LOCALE_CONTEXT.current_applicable, ref), l)]


[translate~(ref:string, l:list) : string ->
	print_in_string(),
	let p := port!(ref)
	in while not(eof?(p))
		let (pref, suf) := freadline(p, {"~S", "~A"})
		in (princ(pref),
			if (length(suf) > 0)
				(if not(l)
					error("argument missing in translate(~S, ~A)", ref, l),
				case suf
					({"~S"} print(l[1]),
					{"~A"} princ(l[1])),
				l << 1)), end_of_string()]

//<sb> check wheither a term exists in the locale dictionary


[known_term?(ref:string) : boolean ->
	known_term?(CURRENT_LOCALE_CONTEXT.current_locale, CURRENT_LOCALE_CONTEXT.current_applicable, ref)]

[known_term?(app:string, ref:string) : boolean ->
	known_term?(CURRENT_LOCALE_CONTEXT.current_locale, app, ref)]

[known_term?(isoc:ISO_CODE, app:string, ref:string) : boolean ->
	get_term(isoc, app, ref) != unknown_term]

[known_term?(isoc:language, app:string, ref:string) : boolean ->
	get_term(isoc.iso, app, ref) != unknown_term]


// *********************************************************************
// *   4. table hashing                                                *
// *********************************************************************

//<sb> produce a fast hash value in the range (1 .. 4095)
// from a tuple of three string
[hash_term(self:language, app:string, ref:string) : integer ->
	let h := 0,
		len := length(self.iso)
	in (externC("while(len--) {h += self->iso[len]; h += (h << 10); h ^= (h >> 6);}"),
		externC("h += '#'; h += (h << 10); h ^= (h >> 6)"),
		len := length(app),
		externC("h += '#'; h += (h << 10); h ^= (h >> 6)"),
		externC("while(len--) {h += app[len]; h += (h << 10); h ^= (h >> 6);}"),
		len := length(ref),
		externC("while(len--) {h += ref[len]; h += (h << 10); h ^= (h >> 6);}"),
		externC("h += (h << 3); h ^= (h >> 11); h += (h << 15)"),
		externC("h &= 4095"),
		externC("if (h == 0) h = 1"),
		h)]

[hash_term(lang:string, app:string, ref:string) : integer ->
	let h := 0,
		len := length(lang)
	in (externC("while(len--) {h += lang[len]; h += (h << 10); h ^= (h >> 6);}"),
		externC("h += '#'; h += (h << 10); h ^= (h >> 6)"),
		len := length(app),
		externC("h += '#'; h += (h << 10); h ^= (h >> 6)"),
		externC("while(len--) {h += app[len]; h += (h << 10); h ^= (h >> 6);}"),
		len := length(ref),
		externC("while(len--) {h += ref[len]; h += (h << 10); h ^= (h >> 6);}"),
		externC("h += (h << 3); h ^= (h >> 11); h += (h << 15)"),
		externC("h &= 4095"),
		externC("if (h == 0) h = 1"),
		h)]


[insert_term(ref:string, loc:string) : term ->
	insert_term(CURRENT_LOCALE_CONTEXT.current_locale, CURRENT_LOCALE_CONTEXT.current_applicable, ref, loc)]

[insert_term(app:string, ref:string, loc:string) : term ->
	insert_term(CURRENT_LOCALE_CONTEXT.current_locale, app, ref, loc)]

[insert_term(ctx:locale_context,app:string, ref:string, loc:string) : term -> insert_term(ctx,ctx.current_locale, app, ref, loc,true)]

[insert_term(l:language, app:string, ref:string, loc:string) : term ->
	insert_term(term(lang = l, applicable = app, reference = ref, localized = loc))]

[insert_term(isoc:ISO_CODE, app:string, ref:string, loc:string) : term ->
	insert_term(term(lang = get_language(isoc), applicable = app, reference = ref, localized = loc))]

[insert_term(ctx:locale_context,isoc:ISO_CODE, app:string, ref:string, loc:string) : term ->
	insert_term(ctx,isoc, app, ref, loc, true)]

[insert_term(ctx:locale_context,isoc:ISO_CODE, app:string, ref:string, loc:string, user_mode:boolean) : term ->
	if user_mode //[LOCALE_KGB] OKKKKK,
	insert_term(term(lang = get_language(isoc,ctx),
					applicable = app,
					reference = ref,
					localized = loc,
					user? = user_mode),
				ctx)]

[insert_term(ctx:locale_context,l:language, app:string, ref:string, loc:string, user_mode:boolean) : term ->
	if user_mode //[LOCALE_KGB] OKKKKK,
	insert_term(term(lang = l,
					applicable = app,
					reference = ref,
					localized = loc,
					user? = user_mode),
				ctx)]

[insert_term(self:term) : term -> insert_term(self,CURRENT_LOCALE_CONTEXT)]

[insert_term(self:term,ctx:locale_context) : term ->
	if unknown?(next, self) self.next := unknown_term,
	let g := ctx.translation_map,
		h := hash_term(self.lang, self.applicable, self.reference),
		x := g[h],
		lapp := length(self.applicable),
		lref := length(self.reference)
	in (if (x = unknown_term)
			g[h] := self
		else let found? := false, n := x
			in (while (n != unknown_term)
					(if (length(n.reference) = lref &
						length(n.applicable) = lapp &
						externC("((n->lang == self->lang &&
							memcmp(n->applicable, self->applicable, lapp) == 0 &&
							memcmp(n->reference, self->reference, lref) == 0) ? 
							CTRUE : CFALSE)", boolean))
						(found? := true,
						n.localized := self.localized,
						n.user? := true,
						self := n,
						break()),
					externC("n = n->next")),
				if not(found?)
					(self.next := x,
					g[h] := self))), self]


[get_term(ref:string) : term ->
	get_term(CURRENT_LOCALE_CONTEXT.current_locale, CURRENT_LOCALE_CONTEXT.current_applicable, ref)]
[get_term(app:string, ref:string) : term ->
	get_term(CURRENT_LOCALE_CONTEXT.current_locale, app, ref)]
[get_term(isoc:ISO_CODE, app:string, ref:string) : term ->
	get_term(get_language(isoc), app, ref)]
	
[get_term(ctx:locale_context,isoc:ISO_CODE, app:string, ref:string) : term -> get_term(ctx,get_language(isoc,ctx), app, ref)]

[get_term(l:language, app:string, ref:string) : term -> get_term(CURRENT_LOCALE_CONTEXT, l, app, ref)]

[get_term(ctx:locale_context,l:language, app:string, ref:string) : term ->
	let h := hash_term(l, app, ref),
		x := ctx.translation_map[h],
		res := unknown_term,
		lapp := length(app),
		lref := length(ref)
	in (let n := x
		in while (n != unknown_term)
			(if (length(n.reference) = lref &
				length(n.applicable) = lapp &
				externC("((n->lang == l &&
							memcmp(n->applicable, app, lapp) == 0 &&
							memcmp(n->reference, ref, lref) == 0) ? 
							CTRUE : CFALSE)", boolean))
				(res := n,
				break()),
			externC("n = n->next")),
		res)]


[delete_term(ref:string) : void ->
	delete_term(CURRENT_LOCALE_CONTEXT.current_locale, CURRENT_LOCALE_CONTEXT.current_applicable, ref)]
[delete_term(app:string, ref:string) : void ->
	delete_term(CURRENT_LOCALE_CONTEXT.current_locale, app, ref)]

[delete_term(isoc:ISO_CODE, app:string, ref:string) : void ->
	delete_term(get_language(isoc), app, ref)]

[delete_term(l:language, app:string, ref:string) : void ->
	let g := CURRENT_LOCALE_CONTEXT.translation_map,
		h := hash_term(l, app, ref),
		x := g[h],
		lapp := length(app),
		lref := length(ref)
	in (if (x != unknown_term)
			let n := x, prev := n
			in (if (length(n.reference) = lref &
					length(n.applicable) = lapp &
					externC("((n->lang == l &&
							memcmp(n->applicable, app, lapp) == 0 &&
							memcmp(n->reference, ref, lref) == 0) ? 
							CTRUE : CFALSE)", boolean))
					g[h] := n.next
				else
					(n := n.next,
					while (n != unknown_term)
						(if (length(n.reference) = lref &
							length(n.applicable) = lapp &
							externC("((n->lang == l &&
										memcmp(n->applicable, app, lapp) == 0 &&
										memcmp(n->reference, ref, lref) == 0) ? 
										CTRUE : CFALSE)", boolean))
							(prev.next := n.next,
							break()),
						prev := n,
						n := n.next))))]



