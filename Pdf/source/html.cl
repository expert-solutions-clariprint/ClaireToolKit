
// *********************************************************************
// * CLAIRE                                            Sylvain Benilan *
// * html.cl                                                           *
// * Copyright (C) 2000 - 2004 xl. All Rights Reserved                 *
// *********************************************************************


// @cat Design consideration
// This module embeds an HTML/CSS engine used to submit a content in a stream
// oriented way. Only a subset of specified HTML elements are implemented and some,
// unspecified, have been added for convenience in describing interactive
// PDF features such as annotations or signature. The goal here is to use
// this Pdf module in combination with Wcl syntax such to describe any layout/style
// information in the HTML/CSS languages that have shown to be very concise.\br

// The conversion (HTML > PDF) is achieved with an auto-lay-outing algorithm based on
// RFC1942. Computed boxes are converted in simple PDF graphic operations
// affected to PDF pages using a page-break algorithm (as would do a web
// browser when processing an HTML page for a printer device).\br

// The dictionary of understood HTML elements may be extended by
// defining substitution handlers for new elements. The description of new
// elements is done in HTML and would rely on simpler elements.\br
// @cat



// *********************************************************************
// *   Part 1: DOM model                                               *
// *********************************************************************

html_attribute <: ephemeral_object(
	attr_name:string,
	attr_value:string,
	next:html_attribute)

html_placed_entity <: ephemeral_object


html_entity <: ephemeral_object(
		//<sb> layout
		ref_doc:pdf_document,
		hparent:html_element)

	html_line <: html_entity(
			words:list[ephemeral_object],
			lineheight:float,
			baseline:float,
			width:float,
			X:float,
			Y:float,
			last?:boolean = false)

	html_basic_word <: html_entity(word:string)
	
	html_scalable_entity <: html_entity(
		scale:float = 1.)


		html_word_chunk <: html_scalable_entity(
				X:float,
				Y:float, // baseline
				width:float,
				height:float,
				ascender:float,
				word:string,
				space_count:integer = 0,
				word_spacing:float)

		html_space <: html_word_chunk()

	html_inline_content <: html_entity(
			last_space:html_space,
			onspace?:boolean = false,
			height:float,
			lines:list[html_line])


		// named element
		html_element <: html_scalable_entity(
				element_name:string,
				target_section:pdf_section,
				style:css_styler,
				attr_list:html_attribute,
				hchildren:list[html_entity])

		html_br <: html_element()

		html_inline_element <: html_element()

			html_a <: html_inline_element(curlink:pdf_html_link, pageid:integer, Ypage:float)
			html_u <: html_inline_element()
			html_b <: html_inline_element()
			html_i <: html_inline_element()
			html_em <: html_inline_element()
			html_sup <: html_inline_element()
			html_sub <: html_inline_element()
			html_font <: html_inline_element()
			html_span <: html_inline_element()
			
			html_pseudo_element <: html_inline_element()
			
		html_element_with_box <: html_element(
				width:float,
				height:float,
				X:float,
				Y:float) // top

			html_block_element <: html_element_with_box(
					minwidth:float,
					maxwidth:float,
					placed?:boolean = false)

				html_document <: html_block_element()

				html_p <: html_block_element()
				html_center <: html_block_element()
				html_code <: html_block_element()
				html_blockquote <: html_block_element()
				html_hr <: html_block_element()
				html_h <: html_block_element(level:(1 .. 6), pageid:integer, Ypage:float)
				
				html_div <: html_block_element()
				
				html_li <: html_block_element()
				html_list_container <: html_block_element()
					html_ul <: html_list_container()
					html_ol <: html_list_container()

				html_dl <: html_block_element()
				html_dt <: html_block_element()
				html_dd <: html_block_element()
			

				html_table_group <: html_block_element()

					html_thead <: html_table_group()
					html_tfoot <: html_table_group()
					html_tbody <: html_table_group()
					html_tr <: html_table_group(group:html_table_group)

				html_td <: html_block_element(
						colspan:integer = 1,
						rowspan:integer = 1,
						col:integer,
						row:integer)
					
						html_th <: html_td()

				html_table <: html_block_element(
						thead:html_thead,
						tbody:html_tbody,
						body_groups:list[html_table_group],
						tfoot:html_tfoot,
						nrows:integer = 0,
						ncols:integer = 0,
						col:integer = 0,
						row:integer = 0,
						mincolwidths:list[float],
						maxcolwidths:list[float],
						td_matrix:list[list[html_td]])

			html_appearance <: html_block_element(ref_xobject:pdf_form_xobject)
			html_annotation <: html_block_element(
					placedbox:html_placed_entity,
					normal:html_appearance,
					rollover:html_appearance,
					down:html_appearance,
					ref_annot:pdf_annot)

				html_attachment <: html_annotation()
				html_widget <: html_annotation()
					html_signature <: html_widget()

		html_embeded_element <: html_element_with_box(ascender:float)

			html_img <: html_embeded_element(src:pdf_image)
			html_background  <: html_img()
			html_xobject <: html_embeded_element(ref_xobject:pdf_form_xobject)
			
			html_lazy_element <: html_embeded_element(index:string)
				html_pagenum <: html_lazy_element()
				html_pagecount <: html_lazy_element()
				html_pageof <: html_lazy_element(target:html_element)

			html_area <: html_embeded_element(
					userdata:any,
					area_operations:list[pdf_graphic_operation])
				html_bullet <: html_area(bullet_type:string)			

		element_context <: ephemeral_object
		html_substitution <: html_inline_element(
			context:element_context)

	html_placed_entity <: ephemeral_object(target:html_entity, height:float)

		html_placed_line <: html_placed_entity()
		html_placed_word <: html_placed_entity(X:float)
		html_placed_block <: html_placed_entity(Y:float, add_footer?:boolean = true)


[self_print(self:html_element) : void ->
	printf("<~S>", get(element_name, self))]

[self_print(self:html_line) : void ->
	printf("<line:~S ~I>",
		self.X,
		(for w in self.words print(w)))]


[self_print(self:html_basic_word) : void ->
	printf("<~S:~S>", get(element_name, self.hparent), self.word)]

[self_print(self:html_word_chunk) : void ->
	printf("<~S:~S:~S>", get(element_name, self.hparent), self.X, self.word)]

[self_print(self:html_placed_word) : void ->
	printf("<<~S:~S:~S>>", get(element_name, self.target.hparent), self.X, self.target.word)]


[self_print(self:html_space) : void ->
	printf("<~S:space>", get(element_name, self.hparent))]

[self_print(self:html_embeded_element) : void ->
	printf("<~S:~S>", get(element_name, self.hparent), get(element_name, self))]

[get_html_document(self:html_entity) : html_document ->
	case self
		(html_document self,
		any doc_of_element(self.hparent))]

[rm_last_empty_inline_content(self:pdf_document) : void ->
	when inl := get(last_inline_content, self)
	in (if not(inl.lines[1].words)
			(inl.hparent.hchildren delete inl,
			erase(last_inline_content, self)))]

[nth(self:html_element, n:integer) : html_entity => self.hchildren[n]]

[nth(self:html_element, attr:string) : (string U {unknown}) ->
	when att := get(attr_list, self)
	in (let val:(string U {unknown}) := unknown
		in (while true
				(if (att.attr_name = attr) (val := att.attr_value, break())
				else if unknown?(next, att) break()
				else att := att.next),
			val))
	else unknown]

[nth=(self:html_element, attr:string, val:string) : void ->
	if unknown?(attr_list, self)
		self.attr_list := html_attribute(attr_name = attr, attr_value = val)
	else let cur := self.attr_list
		in (while known?(next, cur) cur := cur.next,
			cur.next := html_attribute(attr_name = attr, attr_value = val))]


CURRENT_XOBJECT:any := unknown

[pdf_html_link!(self:html_entity, h:string) : pdf_html_link ->
	pdf_html_link(doc = self.ref_doc, href = h)]


[close(self:html_entity) : html_entity ->
	if known?(hparent, self)
		let p := self.hparent
		in (self.ref_doc := p.ref_doc,
			case self
				(html_embeded_element none,
				html_element
					(while (p % html_inline_element)
						p := p.hparent,
					p.hchildren add self),
				html_inline_content
					(rm_last_empty_inline_content(self.ref_doc),
					self.hparent.hchildren add self,
					self.ref_doc.last_inline_content := self)),
			if (self % html_block_element)
				rm_last_empty_inline_content(self.ref_doc)),
	if (self % html_element)
		self.target_section := self.ref_doc.catalog.current_section,
	self]


[add_pseudo_content(self:html_pseudo_element, ct:list) : void ->
	for x in ct
		case x
			(css_string html_text!(self, x.value),
			css_counter_reference html_text!(self, get_counter_value(self, x)),
			string
				let area := html_bullet(hparent = self,
										bullet_type = x,
										element_name = "bullet")
				in (embeded_element!(area),
					area.userdata := area))]


[add_pseudo_before(self:html_element) : void ->
	let ps := html_pseudo_element(hparent = self,
						element_name = self.element_name /+ ":before")
	in (build_css_styler(self.ref_doc.style_sheet, ps),
		if known?(style, ps)
			let ct := css_get(ps, css_content)
			in (case ct
					(list add_pseudo_content(ps, ct),
					any self.hchildren delete ps))
		else self.hchildren delete ps)]

[add_pseudo_after(self:html_element) : void ->
	let ps := html_pseudo_element(hparent = self,
						element_name = self.element_name /+ ":after")
	in (build_css_styler(self.ref_doc.style_sheet, ps),
		if known?(style, ps)
			let ct := css_get(ps, css_content)
			in (case ct
					(list add_pseudo_content(ps, ct),
					any self.hchildren delete ps))
		else self.hchildren delete ps)]

[get_height(self:html_entity) : float ->
	case self
		(html_word_chunk self.height,
		html_element_with_box self.height,
		html_inline_content self.height,
		html_inline_element
			let h := 0.
			in (for e in self.hchildren
					h :+ get_height(e),
				h),
		html_entity
			get_height(self.hparent))]


[get_y_top(self:html_entity) : float ->
	case self
		(html_word_chunk
			self.Y + self.ascender,
		html_element_with_box
			self.Y,
		html_inline_element
			let top := -(self.ref_doc.catalog.current_section.dim.top)
			in (for e in self.hchildren
					top :max get_y_top(e),
				if (top = 0.) get_y_top(self.hparent)
				else top),
		html_entity
			get_y_top(self.hparent))]

[get_y_bottom(self:html_entity) : float ->
	case self
		(html_word_chunk
			self.Y + self.ascender - self.height,
		html_element_with_box
			self.Y - self.height,
		html_inline_element
			let top := 0.0
			in (for e in self.hchildren
					top :min get_y_bottom(e),
				if (top = 0.) get_y_bottom(self.hparent)
				else top),
		html_entity
			get_y_bottom(self.hparent))]


// *********************************************************************
// *   Part 2: sax html parser                                         *
// *********************************************************************

// @cat User area element
// @alias area areas
// Our HTML dialect understand the special area element. An area element
// is defined by either a tuple (name, value) or user object. Areas are used
// as owner-draw boxes, a callback (fill_area restriction) is responsible to
// draw the area content :
// \code
// (print_in_html(doc)
//  ?><area name="my_area" value="my_area_value" /><?
// end_of_html(doc))
// \/code
// Or with a custom user data :
// \code
// my_data_class <: ephemeral_object()
// DATA :: my_data_class()
//
// (print_in_html(doc)
// 	?><area userdata="<?oid DATA ?>" /><?
// end_of_html(doc))
// \/code
// A fill_area restriction should be defined by the user with
// an appropriate domain and would contain drawing operations (using the
// low level API) for the area content :
// \code
// Pdf/fill_area(self:pdf_document, val:{"my_area"}, val:{"my_area_value"}, wdth:float, hght:float) ->
// 	...
// \/code
// Or for an area having a user data :
// \code
// Pdf/fill_area(self:pdf_document, userdata:my_data_class, wdth:float, hght:float) ->
// 	...
// \/code
// When the fill_area callback is applied the transformation matrix is defined such
// the area lower left is the current origin. Additionally a
// fill_area restriction takes the width and the height of the lay-outed box.
// We may, for instance, define a fill_area callback that fills the area box with a blue
// rectangle :
// \code
// Pdf/fill_area(self:pdf_document, userdata:my_data_class, wdth:float, hght:float) ->
// 	stroked_rectangle(self, rectangle!(0., hght, wdth, 0.), 1., "blue")
// \/code
// As for any element the width and the height is inferred by the layout algorithm unless
// the area element contains a width or height attribute.\br
// Here is a complete sample that draws an area two times in boxes that will be lay-outed
// differently :
// creates a new document, a section and a page
// \code
// doc :: Pdf/document!()
// 
// // userdata used for the fill_area callback
// my_data_class <: ephemeral_object()
// DATA :: my_data_class()
// 
// Pdf/fill_area(self:pdf_document, userdata:my_data_class, wdth:float, hght:float) ->
//      filled_rectangle(self, rectangle!(0., hght, wdth, 0.), "blue")
// 
// // use our area in the main HTML stream
// (print_in_html(doc)
// ?><area userdata="<?oid DATA ?>" />
// <table border=1>
// 	<tr>
// 		<td>cell
// 		<td>cell
// 	<tr>
// 		<td>cell
// 		<td>
// 			<area userdata="<?oid DATA ?>" />
// </table><?
// end_of_html(doc))
// 
// // save the document in file test.pdf
// (Pdf/print_in_file(doc,"test.pdf"))
// \/code
// @cat


// HTML handlers
html_begin_element :: property(open = 3)
html_end_element :: property(open = 3)

// @doc User area element
fill_area :: property(open = 3, range = tuple(float, float))



[html_read_upto(p:port, s:subtype[string]) : tuple(string, string) =>
	let t := freadline(p, s) as tuple(string, string)
	in (if not(t[2] % s) error("html syntax error : one of ~S expected", s), t)]

[html_read_upto(p:port, s:string, error?:boolean) : string =>
	let t := freadline(p, s)
	in (if (error? & eof?(p)) error("html premature end of file: ~S expected", s), t)]

[html_read_upto(p:port, s:string) : string -> html_read_upto(p, s, true)]


//<sb> apply "safely" an HTML handler
[apply_html_handler(p:property, l:list, def:any) : any ->
	//[2] apply handler ~S(~A) // p, l,
	try
		apply(p,l)
	catch selector_error[selector = p]
		def]



//<sb> html separators
SEP1 :: {"="," ","/>",">"}
SEP2 :: {"\"", "'"," ","\t","\n","\r","/>",">"}
SEP3 :: {" ","\t","\n","\r","/>",">"}
SEP4 :: {"/>", ">"}
QTE :: {"\"", "'"}

//<sb> parse a single attribute and add it to the given
// attribute table
[parse_one_attr(p:port, e:html_element) : string ->
	let (attr, eq) := html_read_upto(p, SEP1)
	in (attr := trim(lower(attr)),
		if (eq != "=")
			(e[attr] := "", eq)
		else
			let (dummy, qte) := html_read_upto(p, SEP2)
		in (if (qte % QTE) // quoted attribute  (align='left' / align="left")
				(e[attr] := html_read_upto(p, qte),
				html_read_upto(p, SEP3)[2])
			else (e[attr] := dummy, qte)))] // plain attribute (align=left)

//<sb> here are global lists used for callback arguments
// avoid the construction of a new list each time a callback
// is applied
larg2 :: list<any>(0,0)

//<sb> build an arg list (2, 3 or 4 arguments) for a callback
build_larg2(x:any, y:any) : list => (larg2[1] := x, larg2[2] := y, larg2)

//<sb> here is our main parser code. All tag/attr names are lowered
// before a handler is applied. If a handler causes an issue a trace
// is generated but the error is ignored (allow malformed HTML).
// each time a new element is reached, the data returned by the
// begin handler is pushed such when the element is leaved we can
// call the end handler with the corresponding data.
[parse_html(p:port, data:html_element) : void ->
	let ts := data.ref_doc.tables
	in (shrink(ts, 0),
		add_pseudo_before(data),
		internal_parse_html(p, data),
		rm_last_empty_inline_content(data.ref_doc),
		for t in ts
			pre_process_table(t))]

lastdoc:any := unknown
[internal_parse_html(p:port, data:html_element) : html_element ->
	let top := data,
		pdf := data.ref_doc,
		st := pdf.style_sheet
	in (while not(eof?(p))
		let cdata := html_read_upto(p, "<", false),
			c := fread(p, 1)
		in (if eof?(p) // pending cdatas
				(if (length(cdata) > 0)
					html_text!(data, cdata))
			else if (c = "!") // comment
				(if (length(cdata) > 0)
					html_text!(data, cdata),
				if (fread(p, 2) = "--") freadline(p, "-->")
				else freadline(p, ">"))
			else if (c = "/") // end tag
				let tag := html_read_upto(p, ">", false)
				in let tagname := lower(trim(tag))
				in (if (length(cdata) > 0) html_text!(data, cdata),
					data := apply_html_handler(html_end_element,
													build_larg2(tagname,data), data) as html_element)
			else // start tag
				let (tag, sep) := html_read_upto(p, SEP3)
				in let tagname := lower(c /+ tag)
				in (if (length(cdata) > 0) html_text!(data, cdata),
					data := apply_html_handler(html_begin_element,
												build_larg2(tagname,data), data) as html_element,
					data.element_name := tagname,
					let x := data
					in (while not(sep % SEP4) sep := parse_one_attr(p, data),
						build_css_styler(st, data),
						when nm := data["name"]
						in pdf.html_name_map[nm] := data,
						case data
							(html_hr
								(add_pseudo_before(data),
								data := data.hparent),
							html_br
								let inl := get_last_inline_content(data),
									l := inl.lines[1].words
									in (add_pseudo_before(data),
										l add data,
										add_pseudo_after(data),
										data := data.hparent),
							html_embeded_element
								(add_pseudo_before(data),
								embeded_element!(data),
								add_pseudo_after(data),
								data := data.hparent),
							any add_pseudo_before(data)),
						case x
							(html_substitution
								(data := apply_begin_substitution(x, p),
								if (sep = "/>")
									data := apply_html_handler(html_end_element,
												build_larg2(tagname,data), data) as html_element),
							html_pageof setup_pageof(x),
							html_img load_img(x),
							html_xobject setup_xobject(x),
							html_signature setup_signature(x),
							html_attachment setup_attachment(x),
							html_area setup_area(x),
							html_td td!(x))))),
		lastdoc := top,
		data)]


// *********************************************************************
// *   Part 2: text entity tools                                       *
// *********************************************************************

[normalize_pre(self:html_element, inl:html_inline_content, f:integer, cdata:string) : void ->
	let line := inl.lines[1].words,
		first? := true
	in (if inl.onspace? line add inl.last_space,
		inl.onspace? := false,
		for e in explode(cdata,"\n")
			(if first? first? := false
			else line add html_br(hparent = self),
			if (length(e) > 0)
				let w := html_basic_word(ref_doc = self.ref_doc,
									hparent = self,
									word = replace(unescape(replace(e, "\t", "    ")),"\240", " "))
				in (//self.hchildren add w,
					line add w)))]

[normalize_nowrap(self:html_element, inl:html_inline_content, f:integer, cdata:string) : void ->
	let line := inl.lines[1].words
	in (if inl.onspace? line add inl.last_space,
		inl.onspace? := false,
		let b := blob!(cdata),
			out := blob!(),
			first? := true
		in (if (cdata[1] % {' ', '\n', '\r', '\t'})
				putc(' ', out),
			while not(eof?(b))
				let (data, sp) := freadline(b, {' ', '\n', '\r', '\t'})
				in (if (length(data) > 0)
						(if first? first? := false
						else putc(' ', out),
						fwrite(replace(unescape(data), "\240", " "), out))),
			if (not(first?) & cdata[length(cdata)] % {' ', '\n', '\r', '\t'})
				putc(' ', out),
			let w := html_basic_word(ref_doc = self.ref_doc,
								hparent = self,
								word = string!(out))
			in (//self.hchildren add w,
				line add w),
			fclose(b),
			fclose(out)))]

[normalize_normal(self:html_element, inl:html_inline_content, f:integer, cdata:string) : void ->
	let line := inl.lines[1].words,
		first? := true,
		sp? := false,
		sz := css_get_float(self, css_font-size),
		spc := html_space(hparent = self,
							word = " ",
							width = get_text_width(self.ref_doc, " ", f, sz))
	in (if inl.onspace? line add inl.last_space
		else if (line & cdata[1] % {' ', '\n', '\r', '\t'})
			line add spc,
		inl.onspace? := false,
		let b := blob!(cdata)
		in (while not(eof?(b))
				let (data, sp) := freadline(b, {' ', '\n', '\r', '\t'})
				in (if (length(data) > 0)
						let w := html_basic_word(ref_doc = self.ref_doc,
											hparent = self,
											word = replace(unescape(data), "\240", " "))
						in (if first? first? := false
							else line add spc,
							//self.hchildren add w,
							line add w,
							sp? := sp != "")),
			if sp?
				(inl.onspace? := true,
				inl.last_space := spc),
			fclose(b)))]

// finds the previous sibling inline content associated to
// the parent block element.
[get_last_inline_content(self:html_element) : html_inline_content ->
	let lc := self.hchildren,
		len := length(lc)
	in (case self
		(html_block_element
			(if not(self.hchildren)
				let inl := html_inline_content(hparent = self)
				in (inl.lines add html_line(hparent = self),
					inl)
			else let lc := self.hchildren,
						c := last(lc)
				in case c
					(html_inline_content c,
					any let i := len
						in (while (i > 0)
								(if (lc[i] % html_inline_content)
									break(),
								if (lc[i] % html_block_element)
									(i := 0,
									break()),
								i :- 1),
							if (i = 0)
								let inl := html_inline_content(hparent = self)
								in (inl.lines add html_line(hparent = self),
									inl)
							else lc[i] as html_inline_content))),
		any get_last_inline_content(self.hparent)))]


[pseudo_first_letter(self:html_element) : (html_pseudo_element U {unknown}) ->
	let ps := html_pseudo_element(hparent = self,
						element_name = self.element_name /+ ":first-letter")
	in (build_css_styler(self.ref_doc.style_sheet, ps),
		if known?(style, ps)
			(if (unknown?(next, ps.style) &
					length(ps.style.selector.properties) = 2 &
					ps.style.selector.properties[1] = css_debug)
				(self.hchildren delete ps,
				unknown)
			else ps)
		else (self.hchildren delete ps,
			unknown))]


// a new text has parsed (cdata) creates necessary
// inline content according to css white-space/text-transform rules
[html_text!(self:html_element, cdata:string) : void ->
	let inl := get_last_inline_content(self),
		whsp := css_get(self, css_white-space),
		f := css_get_font(self),
		ttf := css_get(inl, css_text-transform),
		lw := inl.lines[1].words
	in (if ((not(lw) | inl.onspace?) & whsp != "pre")
			cdata := ltrim(cdata),
		if (length(cdata) > 0 & not(self % html_pseudo_element) &
									not(exists(w in lw | w.hparent = self)))
			when pfl := pseudo_first_letter(self)
			in (pfl.hparent := self,
				let c := left(cdata, 1),
					nfirst := 2
				in (if (c % {"\240", "\n", "\t", "\r"}) c := " "
					else if (c = "&")
						let n := find(cdata, ";")
						in (if (n > 0)
								(c := unescape(substring(cdata, 1, n)),
								if (c = "\240") c := " ",
								nfirst := n + 1)),
					case css_get(pfl, css_text-transform)
						({"capitalize", "uppercase"} c := upper(c),
						{"lowercase"} c := lower(c)),
					if inl.onspace? lw add inl.last_space,
					inl.onspace? := false,
					lw add html_basic_word(ref_doc = self.ref_doc, hparent = pfl, word = c),
					cdata := substring(cdata, nfirst, length(cdata)))),
		if (length(cdata) > 0)
			(case ttf
				({"capitalize"}
					(cdata := lower(cdata),
					let b := blob!(cdata),
						out := blob!()
					in (while not(eof?(b))
							let (wd, sp) := freadline(b, {" ", "\n", "\r", "\t"})
							in (if (length(wd) > 0)
									(wd[1] := upper(string!(wd[1]))[1],
									fwrite(wd, out)),
								fwrite(sp, out)),
						cdata := string!(out),
						fclose(b),
						fclose(out))),
				{"uppercase"}
					cdata := upper(cdata),
				{"lowercase"}
					cdata := lower(cdata)),
			case whsp
				({"pre"} normalize_pre(self, inl, f, cdata),
				{"nowrap"} normalize_nowrap(self, inl, f, cdata),
				{"normal"} normalize_normal(self, inl, f, cdata))))]
	
[embeded_element!(self:html_embeded_element) : void ->
	let inl := get_last_inline_content(self.hparent),
		line := inl.lines[1].words
	in (if inl.onspace?
			(inl.onspace? := false,
			line add inl.last_space),
		line add self)]


// *********************************************************************
// *   Part 3: table tools                                             *
// *********************************************************************

unknown_td :: mClaire/new!(html_td)

//<sb> syntactical sugar to manipulate a table element seen as a matrix of td
nth(self:html_table, r:integer, c:integer) : (html_td U {unknown}) =>
	(if (r < 1 | c < 1) unknown
	else if (r > self.nrows | c > self.ncols) unknown
	else let x := self.td_matrix[r][c]
		in (if (x = unknown_td) unknown else x))


[group!(self:html_table) : void =>
	self.row := length(self.td_matrix)]

[tr!(self:html_table) : void =>
	self.row :+ 1,
	self.col := 1]
	
[nth=(self:html_table, r:integer, c:integer, td:html_td) : void ->
	let m := self.td_matrix
	in (self.ncols :max c,
		self.nrows :max r,
		if (known?(tbody, self) & td.hparent.hparent = self.tbody)
			(if (length(m) < r)
				(self.tbody.hchildren delete td.hparent,
				self.body_groups add html_tbody(element_name = "tbody", hparent = self),
				self.tbody := last(self.body_groups),
				build_css_styler(self.ref_doc.style_sheet, self.tbody),
				td.hparent.group := self.tbody,
				td.hparent.hparent := self.tbody),
			if unknown?(group, td.hparent)
				td.hparent.group := last(self.body_groups),
			if not(td.hparent % last(self.body_groups).hchildren)
				last(self.body_groups).hchildren add td.hparent)
		else if (known?(thead, self) & td.hparent.hparent = self.thead)
			(if unknown?(group, td.hparent)
				td.hparent.group := self.thead)
		else if (known?(tfoot, self) & td.hparent.hparent = self.tfoot)
			(if unknown?(group, td.hparent)
				td.hparent.group := self.tfoot),
		while (length(m) < r)
			m add list<html_td>(),
		let row := m[r]
		in (while (length(row) < c)
				row add unknown_td,
			if (row[c] = unknown_td) row[c] := td
			else (while (row[c] != unknown_td)
					(c :+ 1,
					if (c > length(row))
						row add unknown_td),
				self.ncols :max c,
				row[c] := td)))]

[td!(td:html_td) : void ->
	when cs := td["colspan"]
	in (td.colspan := integer!(cs)),
;		if (td.colspan <= 0)
;			td.colspan := 1),
	when rs := td["rowspan"]
	in (td.rowspan := integer!(rs)),
;		if (td.rowspan <= 0)
;			td.rowspan := 1),
	let t := td.hparent.hparent.hparent,
		c0 := t.col,
		r0 := t.row,
		rsp := (if (td.rowspan <= 0) 0 else td.rowspan - 1),
		csp := (if (td.colspan <= 0) 0 else td.colspan - 1)
	in (for c in (c0 .. c0 + csp)
			for r in (r0 .. r0 + rsp)
				t[r,c] := td,
		td.col := c0,
		td.row := r0,
		t.col :+ csp + 1)]

[pre_process_table(self:html_table) : void ->
	normalize_rows(self),
	extend_null_span(self)]

[normalize_rows(self:html_table) : void ->
	let m := self.td_matrix
	in for r in (1 .. self.nrows)
		let row := m[r]
		in (while (length(row) < self.ncols)
				row add unknown_td)]

[extend_null_span(self:html_table) : void ->
	let m := self.td_matrix
	in for r in (1 .. self.nrows)
		for c in (1 .. self.ncols)
			let td := m[r][c]
			in (if (td.rowspan = 0) td.rowspan := 1,
				if (td.colspan = 0)
					(td.colspan := 1,
					while can_move_column?(m, td, r, c)
						(move_column(m, td, r, c),
						td.colspan :+ 1,
						c :+ 1)))]

[can_move_column?(m:list[list[html_td]], td:html_td, r:integer, c:integer) : boolean ->
	c < length(m[r]) &
		forall(j in (0 .. td.rowspan - 1) | m[r + j][c + 1] = unknown_td |
					can_move_column?(m, m[r][c + j], r + j, c + 1))]

[move_column(m:list[list[html_td]], td:html_td, r:integer, c:integer) : void ->
	for j in (0 .. td.rowspan - 1)
		(if (m[r + j][c + 1] != unknown_td)
			move_column(m, m[r + j][c + 1], r + j, c + 1),
		m[r + j][c + 1] := td)]



// *********************************************************************
// *   Part 6: link tool                                               *
// *********************************************************************

[get_a_href(self:html_entity) : (html_a U {unknown}) ->
	case self
		(html_a
			(when href := self["href"]
			in self else unknown),
		html_block_element unknown,
		html_entity get_a_href(self.hparent),
		any unknown)]

[get_block_a_href(self:html_block_element) : (html_a U {unknown}) ->
	when p := get(hparent, self)
	in get_a_href(self.hparent)
	else unknown]

[create_links(self:html_line, pg:pdf_page) : void ->
	let l := self.words,
		len := length(l),
		i := 1,
		in_a := unknown
	in (while (i <= len)
			let aw := l[i]
			in (i :+ 1,
				if (aw % html_word_chunk | aw % html_embeded_element | aw % html_placed_word)
					let w := (case aw (html_placed_word aw.target, any aw))
					in (when a := get_a_href(w)
						in (if (a = in_a)
								let r := a.curlink.linkrect
								in (case aw
										(html_word_chunk
											(r.right := w.X + w.width,
											r.top :max w.Y + w.ascender,
											r.bottom :min w.Y + w.ascender - w.height),
										html_placed_word
											(r.right := aw.X + w.width,
											r.top :max aw.height + w.ascender,
											r.bottom :min aw.height + w.ascender - w.height),
										html_lazy_element
											(r.right := w.X + w.width,
											r.top :max w.Y + w.ascender,
											r.bottom :min w.Y + w.ascender - w.height),
										html_embeded_element
											(r.right := w.X + w.width,
											r.top :max w.Y,
											r.bottom :min w.Y - w.height)))
							else
								let lk := pdf_html_link!(w, a["href"])
								in (pg.annots add lk,
									in_a := a,
									a.curlink := lk,
									case aw
										(html_word_chunk
											lk.linkrect :=
												rectangle!(w.X, w.Y + w.ascender,
														w.X + w.width, w.Y + w.ascender - w.height),
										html_placed_word
											lk.linkrect :=
												rectangle!(aw.X, aw.height + w.ascender,
														aw.X + w.width, aw.height + w.ascender - w.height),
										html_lazy_element
											lk.linkrect :=
												rectangle!(w.X, w.Y + w.ascender,
														w.X + w.width, w.Y + w.ascender - w.height),
										html_embeded_element
											lk.linkrect :=
												rectangle!(w.X, w.Y,
														w.X + w.width, w.Y - w.height)))))
				else in_a := unknown))]



// *********************************************************************
// *   Part 6: element handler                                         *
// *********************************************************************


[html_begin_element(self:{"a"}, e:html_element) : html_element ->
	html_a(hparent = e)]

[html_begin_element(self:{"b"}, e:html_element) : html_element ->
	html_b(hparent = e)]

[html_begin_element(self:{"i"}, e:html_element) : html_element ->
	html_i(hparent = e)]

[html_begin_element(self:{"em"}, e:html_element) : html_element ->
	html_em(hparent = e)]

[html_begin_element(self:{"u"}, e:html_element) : html_element ->
	html_u(hparent = e)]

[html_begin_element(self:{"sup"}, e:html_element) : html_element ->
	html_sup(hparent = e)]

[html_begin_element(self:{"sub"}, e:html_element) : html_element ->
	html_sub(hparent = e)]

[html_begin_element(self:{"font"}, e:html_element) : html_element ->
	html_font(hparent = e)]

[html_begin_element(self:{"span"}, e:html_element) : html_element ->
	html_span(hparent = e)]


[html_begin_element(self:{"br"}, e:html_element) : html_element ->
	html_br(hparent = e)]

[html_begin_element(self:{"img"}, e:html_element) : html_element ->
	html_img(hparent = e)]

[html_begin_element(self:{"background"}, e:html_element) : html_element ->
	html_background(hparent = e)]


[html_begin_element(self:{"pagenum"}, e:html_element) : html_element ->
	html_pagenum(hparent = e)]

[html_begin_element(self:{"pagecount"}, e:html_element) : html_element ->
	html_pagecount(hparent = e)]

[html_begin_element(self:{"pageof"}, e:html_element) : html_element ->
	html_pageof(hparent = e)]

[setup_pageof(self:html_pageof) : void ->
	when x := self["target"]
	in self.target := Core/Oid~(x)]


[load_img(self:html_img) : void ->
	when att := self["src"]
	in (let im := load_pngUjpg(self.ref_doc, att)
		in (self.src := im))
	else when oid := self["data"]
		in (let p := Core/Oid~(oid)
			in (case p 
					(blob
						(set_index(p, 0),
						self.src := load_pngUjpg(self.ref_doc, p)),
					port self.src := load_pngUjpg(self.ref_doc, p))))]

[html_begin_element(self:{"area"}, e:html_element) : html_element ->
	html_area(hparent = e)]

[setup_area(self:html_area) : void ->
	when x := self["userdata"]
	in self.userdata := Core/Oid~(x)]

[html_begin_element(self:{"xobject"}, e:html_element) : html_element ->
	html_xobject(hparent = e)]

[setup_xobject(self:html_xobject) : void ->
	let val := "", nm := ""
	in (when z := self["name"] in nm := z,
		when z := self["value"] in val := z,
		when xo := self.ref_doc.xobject_map[nm, val]
		in (self.ref_xobject := xo,
			use_resource(xo)))]
		


[start_block_element(e:html_element, c:class) : html_element ->
	let x := mClaire/new!(c) as html_element
	in (x.hparent := e,
		x.ref_doc := e.ref_doc,
		close(x),
		x)]

[html_begin_element(self:{"ul"}, e:html_element) : html_element ->
	start_block_element(e, html_ul)]

[html_begin_element(self:{"ol"}, e:html_element) : html_element ->
	start_block_element(e, html_ol)]

[html_begin_element(self:{"dl"}, e:html_element) : html_element ->
	start_block_element(e, html_dl)]

[html_begin_element(self:{"li"}, e:html_element) : html_element ->
	while (e % html_inline_element) e := e.hparent,
	case e
		(html_li html_li(hparent = e.hparent),
		html_list_container html_li(hparent = e),
		any html_li(hparent = e))]

[html_begin_element(self:{"dt"}, e:html_element) : html_element ->
	while (e % html_inline_element) e := e.hparent,
	case e
		(html_dt html_dt(hparent = e.hparent),
		html_dd html_dt(hparent = e.hparent),
		html_dl html_dt(hparent = e),
		any html_dt(hparent = e))]

[html_begin_element(self:{"dd"}, e:html_element) : html_element ->
	while (e % html_inline_element) e := e.hparent,
	case e
		(html_dt html_dd(hparent = e.hparent),
		html_dd html_dd(hparent = e.hparent),
		html_dl html_dd(hparent = e),
		any html_dd(hparent = e))]


[html_begin_element(self:{"p"}, e:html_element) : html_element ->
	start_block_element(e, html_p)]

[html_begin_element(self:{"div"}, e:html_element) : html_element ->
	start_block_element(e, html_div)]

[html_begin_element(self:{"code"}, e:html_element) : html_element ->
	start_block_element(e, html_code)]

[html_begin_element(self:{"center"}, e:html_element) : html_element ->
	start_block_element(e, html_center)]

[html_begin_element(self:{"blockquote"}, e:html_element) : html_element ->
	start_block_element(e, html_blockquote)]

[html_begin_element(self:{"hr"}, e:html_element) : html_element ->
	start_block_element(e, html_hr)]

ANNOTATION?:boolean := false

[html_begin_element(self:{"attachment"}, e:html_element) : html_element ->
	if ANNOTATION? error("No support for recursive annotation"),
	ANNOTATION? := true,
	let att := start_block_element(e, html_attachment) as html_attachment
	in (att.ref_annot := pdf_file_attachment(
			doc = att.ref_doc, src = att,
			embeddedfile = pdf_embedded_file(doc = att.ref_doc)),
		att)]

[setup_attachment(self:html_attachment) : void ->
	let att := (self.ref_annot as pdf_file_attachment),
		emb := att.embeddedfile
	in (when x := self["userdata"]
		in emb.userdata := Core/Oid~(x),
		when x := self["content"]
		in att.content := x,
		when x := self["mimetype"]
		in emb.mimetype := x,
		when x := self["filepath"]
		in emb.filepath := x)]

[html_begin_element(self:{"signature"}, e:html_element) : html_element ->
	if ANNOTATION? error("No support for recursive annotation"),
	ANNOTATION? := true,
	let s := start_block_element(e, html_signature) as html_signature,
		d := e.ref_doc,
		sig := pdf_signature_widget(doc = d, src = s, signature = pdf_signature_field(doc = d))
	in (if unknown?(acro_form, d.catalog)
			d.catalog.acro_form := pdf_interactive_form(doc = d),
		s.ref_annot := sig,
		d.catalog.acro_form.fields :add sig,
		s)]

[setup_signature(self:html_signature) : void ->
	let sig := (self.ref_annot as pdf_signature_widget).signature
	in (when x:any := self["certificate"]
		in (x := Core/Oid~(x), sig.certificate := x),
		when x:any := self["chain"]
		in (x := Core/Oid~(x), sig.cert_chain := x),
		when x:any := self["key"]
		in (x := Core/Oid~(x), sig.private_key := x),
		when x := self["reason"] in (sig.reason := x),
		when x := self["location"] in (sig.siglocation := x),
		when x := self["contact-info"] in (sig.contact_info := x),
		when x := self["subfilter"] in (case x (SIGNATURE_FORMAT sig.sig_format := x)))]

[html_begin_element(self:{"normal", "rollover", "down"}, x:html_element) : html_element ->
	let e := x
	in (while (known?(hparent, x) & not(x % html_annotation))
			x := x.hparent,
		case x
			(html_annotation
				let xo := pdf_appearance_xobject(doc = x.ref_doc, src = x, kind = upper(substring(self,1,1)))
				in (if unknown?(appearance, x.ref_annot)
						x.ref_annot.appearance := pdf_appearance_stream(doc = x.ref_doc),
					CURRENT_XOBJECT := xo,
					push_resource_target(xo),
					let p := (case self ({"normal"} normal, {"rollover"} rollover, any down)),
						app := start_block_element(x, html_appearance) as html_appearance
					in (write(p, x, app),
						app.ref_xobject := xo,
						write(p, x.ref_annot.appearance, xo),
						app)),
			any e))]

[html_begin_element(self:{"data"}, x:html_element) : html_element ->
	let e := x
	in (while (known?(hparent, x) & not(x % html_attachment)) x := x.hparent,
		case x
			(html_attachment
				x.ref_annot.embeddedfile.inline_data := blob!(unescape(freadline(x.ref_doc.pdfport, "</data>")))),
		e)]

[html_begin_element(self:{"h1","h2","h3","h4","h5","h6"}, e:html_element) : html_element ->
	let h := start_block_element(e, html_h)
	in (h.level := integer!(explode_wildcard(self,"h*")[1]),
		h)]

[html_begin_element(self:{"table"}, e:html_element) : html_element ->
	let t := start_block_element(e, html_table)
	in (t.ref_doc.tables add t as html_table,
		t)]

[html_begin_element(self:{"tbody"}, e:html_element) : html_element ->
	while (known?(hparent, e) & not(e % html_table))
		e := e.hparent,
	case e
		(html_table
			(if known?(tbody, e) e.tbody
			else (e.tbody := html_tbody(hparent = e),
					group!(e),
					e.tbody)),
		any e)]

[html_begin_element(self:{"thead"}, e:html_element) : html_element ->
	while (known?(hparent, e) & not(e % html_table))
		e := e.hparent,
	case e
		(html_table
			(if known?(thead, e) e.thead
			else (e.thead := html_thead(hparent = e),
					group!(e),
					e.thead)),
		any e)]

[html_begin_element(self:{"tfoot"}, e:html_element) : html_element ->
	while (known?(hparent, e) & not(e % html_table))
		e := e.hparent,
	case e
		(html_table
			(if known?(tfoot, e) e.tfoot
			else (e.tfoot := html_tfoot(hparent = e),
					group!(e),
					e.tfoot)),
		any e)]


[html_begin_element(self:{"tr"}, e:html_element) : html_element ->
	while (known?(hparent, e) &
			not(e % html_table | e % html_tbody | e % html_tfoot | e % html_thead))
		e := e.hparent,
	case e
		(html_table
			(e.tbody := html_tbody(element_name = "tbody", hparent = e), // implicit tbody
			build_css_styler(e.ref_doc.style_sheet, e.tbody),
			group!(e),
			tr!(e),
			html_tr(hparent = e.tbody)),
		html_table_group
			(tr!(e.hparent),
			html_tr(hparent = e)),
		any e)]

[html_begin_element(self:{"td"}, e:html_element) : html_element ->
	while (known?(hparent, e) & not(e % html_tr))
		e := e.hparent,
	case e
		(html_tr
			html_td(hparent = e),
		any e)]

[html_begin_element(self:{"th"}, e:html_element) : html_element ->
	while (known?(hparent, e) & not(e % html_tr))
		e := e.hparent,
	case e
		(html_tr
			html_th(hparent = e),
		any e)]


//<sb> end tag handlers


[end_inline_element(x:html_element, c:class) : html_element ->
	let inline_chain := list<html_inline_element>()
	in (while true
			(if (x % c)
				(add_pseudo_after(x),
				if known?(hparent, x) x := x.hparent,
				break()),
			if unknown?(hparent, x) break(),
			case x
				(html_block_element shrink(inline_chain, 0), //none, //break(),
				html_inline_element inline_chain add x),
			x := x.hparent),
		if inline_chain
			let p := x,
				res:html_element := x
			in (for e in inline_chain
					(res := mClaire/new!(owner(e)) as html_element,
					res.hparent := p,
					res.ref_doc := res.hparent.ref_doc,
					close(res),
					res.element_name := e.element_name,
					res.style := e.style,
					put(attr_list, res, get(attr_list, e)),
					p := res),
				res)
		else x)]

	
[html_end_element(self:{"a"}, x:html_element) : html_element ->
	end_inline_element(x, html_a)]

[html_end_element(self:{"i"}, x:html_element) : html_element ->
	end_inline_element(x, html_i)]

[html_end_element(self:{"em"}, x:html_element) : html_element ->
	end_inline_element(x, html_em)]

[html_end_element(self:{"u"}, x:html_element) : html_element ->
	end_inline_element(x, html_u)]

[html_end_element(self:{"b"}, x:html_element) : html_element ->
	end_inline_element(x, html_b)]

[html_end_element(self:{"sup"}, x:html_element) : html_element ->
	end_inline_element(x, html_sup)]

[html_end_element(self:{"sub"}, x:html_element) : html_element ->
	end_inline_element(x, html_sub)]

[html_end_element(self:{"font"}, x:html_element) : html_element ->
	end_inline_element(x, html_font)]

[html_end_element(self:{"span"}, x:html_element) : html_element ->
	end_inline_element(x, html_span)]


[end_block_element(x:html_element, c:class) : html_element ->
	while true
		(if (x % c)
			(x := x.hparent,
			break()),
		if unknown?(hparent, x) break(),
		x := x.hparent),
	let b := x
	in (while (b % html_inline_element)
			b := b.hparent,
		case b
			(html_block_element
				let inl := html_inline_content(hparent = b)
				in inl.lines add html_line(hparent = b))),
	x]

[html_end_element(self:{"p"}, x:html_element) : html_element -> end_block_element(x, html_p)]
[html_end_element(self:{"code"}, x:html_element) : html_element -> end_block_element(x, html_code)]
[html_end_element(self:{"blockquote"}, x:html_element) : html_element -> end_block_element(x, html_blockquote)]

[html_end_element(self:{"h1","h2","h3","h4","h5","h6"}, x:html_element) : html_element ->
	end_block_element(x, html_h)]

[html_end_element(self:{"table"}, x:html_element) : html_element -> end_block_element(x, html_table)]
[html_end_element(self:{"tr"}, x:html_element) : html_element -> end_block_element(x, html_tr)]
[html_end_element(self:{"td"}, x:html_element) : html_element -> end_block_element(x, html_td)]
[html_end_element(self:{"th"}, x:html_element) : html_element -> end_block_element(x, html_th)]
[html_end_element(self:{"tbody"}, x:html_element) : html_element -> end_block_element(x, html_tbody)]
[html_end_element(self:{"tfoot"}, x:html_element) : html_element -> end_block_element(x, html_tfoot)]
[html_end_element(self:{"thead"}, x:html_element) : html_element -> end_block_element(x, html_thead)]
[html_end_element(self:{"ul"}, x:html_element) : html_element -> end_block_element(x, html_ul)]
[html_end_element(self:{"ol"}, x:html_element) : html_element -> end_block_element(x, html_ol)]
[html_end_element(self:{"li"}, x:html_element) : html_element -> end_block_element(x, html_li)]
[html_end_element(self:{"div"}, x:html_element) : html_element -> end_block_element(x, html_div)]
[html_end_element(self:{"center"}, x:html_element) : html_element -> end_block_element(x, html_center)]
[html_end_element(self:{"dl"}, x:html_element) : html_element -> end_block_element(x, html_dl)]
[html_end_element(self:{"dt"}, x:html_element) : html_element -> end_block_element(x, html_dt)]
[html_end_element(self:{"dd"}, x:html_element) : html_element -> end_block_element(x, html_dd)]

[html_end_element(self:{"attachment"}, e:html_element) : html_element ->
	ANNOTATION? := false,
	if known?(CURRENT_XOBJECT)
		(CURRENT_XOBJECT := unknown,
		pop_resource_target(e.ref_doc)),
	end_block_element(e, html_attachment)]

[html_end_element(self:{"signature"}, e:html_element) : html_element ->
	ANNOTATION? := false,
	if known?(CURRENT_XOBJECT)
		(CURRENT_XOBJECT := unknown,
		pop_resource_target(e.ref_doc)),
	end_block_element(e, html_attachment)]

[html_end_element(self:{"normal", "rollover", "down"}, x:html_element) : html_element ->
	if known?(CURRENT_XOBJECT)
		(CURRENT_XOBJECT := unknown,
		pop_resource_target(x.ref_doc)),
	end_block_element(x, html_appearance)]

// *********************************************************************
// *   Part 8: element transformation (scale/translate)                *
// *********************************************************************


//<sb>
// @cat Design consideration
// A scale factor may be applied implicitly for elements that overflows
// the parent element box. Unlike for screen device that may handle such
// overflow by inflating the parent box and finally add scroll bars.
// A scale processing is introduced to avoid artifacts generated by
// arbitrary wide elements. In a web browser UI, the problem is fixed
// with scroll bars and of course there is no scroll bar on a printed
// document! The renderer will fix this artifact by applying a scale on
// elements that are too wide.
// In the theory only root elements may need to be scaled. This assumption
// usually fails due to the recursive implementation of the layout processing
// which produce floating point mistakes at various level of the recursion.
// Then, nested scaling are sometimes applied to fix this issue.
// @cat


[apply_translate(self:html_embeded_element, dx:float, dy:float) : void -> none]
[apply_translate(self:html_entity, dx:float, dy:float) : void -> none]

[apply_translate(self:html_inline_element, dx:float, dy:float) : void -> none]
/*	for e in self.hchildren
		apply_translate(e, dx, dy)]*/

[apply_translate(self:html_block_element, dx:float, dy:float) : void ->
	self.X :+ dx,
	self.Y :+ dy,
	for e in self.hchildren
		apply_translate(e, dx, dy)]

[apply_translate(self:html_inline_content, dx:float, dy:float) : void ->
	for ln in self.lines
		(ln.X :+ dx,
		ln.Y :+ dy,
		for w in ln.words
			(case w
				(html_word_chunk
					(w.X :+ dx,
					w.Y :+ dy),
				html_embeded_element
					(w.X :+ dx,
					w.Y :+ dy))))]

[apply_translate(self:html_table, dx:float, dy:float) : void ->
	self.X :+ dx,
	self.Y :+ dy,
	when h := get(thead, self) in apply_translate(h, dx, dy),
	for e in self.body_groups
		apply_translate(e, dx, dy),
	when h := get(tfoot, self) in apply_translate(h, dx, dy)]


[apply_scale(self:html_embeded_element, x:float, y:float, sc:float) : void -> none]
[apply_scale(self:html_entity, x:float, y:float, sc:float) : void -> none]

[apply_scale(self:html_inline_element, x:float, y:float, sc:float) : void -> none]
//	for e in self.hchildren apply_scale(e, x, y, sc)]

[apply_scale(self:html_block_element, x:float, y:float, sc:float) : void ->
	self.scale :* sc,
	self.width :* sc,
	self.height :* sc,
	self.X := x + sc * (self.X - x),
	self.Y := y + sc * (self.Y - y),
	for e in self.hchildren
		apply_scale(e, x, y, sc)]

[apply_scale(self:html_table, x:float, y:float, sc:float) : void ->
	self.scale :* sc,
	self.width :* sc,
	self.height :* sc,
	self.X := x + sc * (self.X - x),
	self.Y := y + sc * (self.Y - y),
	when h := get(thead, self) in apply_scale(h, x, y, sc),
	for e in self.body_groups
		apply_scale(e, x, y, sc),
	when h := get(tfoot, self) in apply_scale(h, x, y, sc)]


[apply_scale(self:html_inline_content, x:float, y:float, sc:float) : void ->
	self.height :* sc,
	for ln in self.lines
		(ln.width :* sc,
		ln.Y := y + sc * (ln.Y - y),
		ln.X := x + sc * (ln.X - x),
		ln.lineheight :* sc,
		ln.baseline :* sc,
		for w in ln.words
			(case w
				(html_word_chunk
					(w.scale :* sc,
					w.ascender :* sc,
					w.width :* sc,
					w.height :* sc,
					w.Y := y + sc * (w.Y - y),
					w.X := x + sc * (w.X - x)),
				html_embeded_element
					(w.scale :* sc,
					w.width :* sc,
					w.height :* sc,
					w.Y := y + sc * (w.Y - y),
					w.X := x + sc * (w.X - x)))))]


// *********************************************************************
// *   Part 8: min / max widths processing                             *
// *********************************************************************

minmax <: ephemeral_object(mmin:float, mmax:float)

//<sb> implementation of the auto-layout algorithm described in RFC1942
// first pass : compute min/max widths of each element recursively


[process_min_max_widths(self:html_inline_element, pmm:minmax) : void -> none]

[process_min_max_widths(self:html_block_element, pmm:minmax) : void ->
	add_pseudo_after(self),
	let mm := minmax()
	in (for x in self.hchildren
			process_min_max_widths(x, mm),
		self.minwidth := mm.mmin,
		self.maxwidth := mm.mmax),
	let pad := css_get_surrounding_left(self) +
					css_get_surrounding_right(self),
		w := css_get(self, css_width)
	in (self.minwidth :+ pad,
		self.maxwidth :+ pad,
		case w
			(float
				(if (w > 0.)
					(if (self.minwidth < w)
						(self.minwidth := w,
						self.maxwidth := w)
					//<sb> the constraint cannot be satisfied
					// so force the element in its min box such
					// to be, as far as possible, near to the constraint
					else self.maxwidth := self.minwidth))),
		pmm.mmin :max self.minwidth,
		pmm.mmax :max self.maxwidth)]

[process_min_max_widths(self:html_entity, mm:minmax) : void -> none]
[process_min_max_widths(self:html_embeded_element, mm:minmax) : void -> none]


// for inline contents the min size is the wider word and the
// max size is the size of the unwrapped line
[process_min_max_widths(self:html_inline_content, mm:minmax) : void ->
	let d := self.ref_doc,
		linemax := 0.,
		wordmax := 0.,
		l := self.lines[1].words,
		len := length(l),
		prevp := unknown,
		prevfont := 0,
		prevsz := 0.
	in (for i in (1 .. len)
			let w := l[i]
			in (case w
					(html_br
						(mm.mmax :max linemax,
						linemax := 0.,
						wordmax := 0.),
					html_lazy_element
						let p := w.hparent,
							sz := css_get_float(w, css_font-size),
							f := css_get_font(w),
							ww := get_text_width(d, "9999", f, sz)
						in (wordmax :+ ww,
							prevp := p,
							prevsz := sz,
							prevfont := f,
							mm.mmin :max wordmax,
							linemax :+ ww),
					html_embeded_element
						(intrinsic_layout(w),
						linemax :+ w.width),
					html_space
						(wordmax := 0.,
						linemax :+ w.width),
					html_basic_word
						let p := w.hparent,
							sz := (if (prevp = p) prevsz else css_get_float(w, css_font-size)),
							f := (if (prevp = p) prevfont else css_get_font(w)),
							ww := get_text_width(d, w.word, f, sz)
						in (wordmax :+ ww,
							prevp := p,
							prevsz := sz,
							prevfont := f,
							mm.mmin :max wordmax,
							linemax :+ ww))),
		mm.mmin :max wordmax,
		if (linemax <= 1.001 * wordmax)
			mm.mmax :max 1.1 * wordmax
		else mm.mmax :max linemax)]



//<sb> for tables we solve min/max width of columns
// when a cell spans multiple cols its width is equally
// apportioned on each column it spans
// note that siding columns account the width of the
// table border and a half of a spacing resulting
// in heterogeneous apportion
[process_min_max_widths(self:html_table, pmm:minmax) : void ->
	let mleft := css_get_float(self, css_margin-left),
		mright := css_get_float(self, css_margin-right),
		spacing := css_get_float(self, css_border-spacing),
		bleft := css_get_float(self, css_border-left-width),
		bright := css_get_float(self, css_border-right-width)
	in (self.maxwidth := mleft + mright + bleft + bright,
		self.minwidth := self.maxwidth,
		for c in (1 .. self.ncols)
			let maxcolwidth := 0.0,
				mincolwidth := 0.0
			in (self.maxwidth :+ spacing,
				self.minwidth :+ spacing,
				for r in (1 .. self.nrows)
					when td := self[r, c]
					in (if (td != self[r - 1, c]) // filter spanned rows
							(if (td != self[r, c - 1]) // filter spanned cols
								process_min_max_widths(td, minmax())),
						let span := float!(td.colspan),
							span-1 := float!(td.colspan - 1)
						in (maxcolwidth :max (td.maxwidth - span-1 * spacing) / span,
							mincolwidth :max (td.minwidth - span-1 * spacing) / span)),
				if (mincolwidth = maxcolwidth)
					maxcolwidth :* 1.0000001,
				self.mincolwidths add mincolwidth,
				self.maxcolwidths add maxcolwidth,
				self.maxwidth :+ maxcolwidth,
				self.minwidth :+ mincolwidth),
		self.maxwidth :+ spacing,
		self.minwidth :+ spacing,
		pmm.mmin :max self.minwidth,
		pmm.mmax :max self.maxwidth)]


