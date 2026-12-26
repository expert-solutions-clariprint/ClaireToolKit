// *********************************************************************
// *   Part 13: lazy layout of height                                  *
// *********************************************************************

[lazy_layout_height(self:html_entity, h:float) : boolean -> false]


[lazy_layout_height(self:html_block_element, h:float) : boolean ->
	let ch := css_get(self, css_height)
	in (if (ch = "auto") false
		else
			(case ch
				(css_percentage h := ch.value * h / 100.,
				float h := ch),
			h :max self.height,
			let valign := css_get(self, css_vertical-align),
				dy := self.height - h
			in (self.height := h,
				let sur := css_get_surrounding_top(self) +
								css_get_surrounding_bottom(self)
				in (for e in self.hchildren
					lazy_layout_height(e, h - sur)),
				if (dy < 0.)
					case valign
						({"middle"}
							for e in self.hchildren
								apply_translate(e, 0., 0.5 * dy),
						{"bottom"}
							for e in self.hchildren
								apply_translate(e, 0., dy)),
				true)))]


/*[lazy_layout_height(self:html_inline_content, h:float) : boolean ->
	let valign := css_get(self, css_vertical-align),
		dy := self.height - h
	in (self.height := h,
		//[0] lazy_layout_height td dy ~S // dy,
		if (dy < 0.)
			case valign
				({"middle"} apply_translate(self, 0., 0.5 * dy),
				{"bottom"} apply_translate(self, 0., dy)),
		true)]*/


[lazy_layout_height(self:html_td, h:float, y:float) : boolean ->
	if (self.Y != y) apply_translate(self, 0., y - self.Y),
	let valign := css_get(self, css_vertical-align)
	in (let sur := self.scale * css_get_surrounding_top(self) +
						self.scale * css_get_surrounding_bottom(self),
			tdh := sur
		in (self.height := h,
			for e in self.hchildren
				(lazy_layout_height(e, h - sur),
				case e
					(html_block_element tdh :+ e.height,
					html_inline_content tdh :+ e.height)),
			let dy := tdh - h
			in (if (dy < 0.)
					case valign
						({"middle"}
							for e in self.hchildren
								apply_translate(e, 0., 0.5 * dy),
						{"bottom"}
							for e in self.hchildren
								apply_translate(e, 0., dy)))),
		true)]

[lazy_layout_height(self:html_table, h:float) : boolean ->
	let ch := css_get(self, css_height)
	in (if (ch = "auto") false
		else
			(case ch
				(css_percentage h := ch.value * h / 100.,
				float h := ch),
			h :max self.height,
			self.height := h,
			let spacing := css_scaled_get(self, css_border-spacing),
				y := self.Y - self.scale * css_get_surrounding_top(self),
				sur := self.scale * css_get_surrounding_top(self) +
							float!(self.nrows + 1) * spacing +
							self.scale * css_get_surrounding_bottom(self),
				heigths := process_cell_heights(self, h - sur)
			in (for r in (1 .. self.nrows)
					(y :- spacing,
					for c in (1 .. self.ncols)
						(when td := self[r, c]
						in (if (td != self[r - 1, c] & td != self[r, c - 1])
								let  htd := 0.
								in (for s in (1 .. td.rowspan)
										(if (htd > 0.) htd :+ spacing,
										htd :+ heigths[r + s - 1]),
									lazy_layout_height(td, htd, y)))),
					y :- heigths[r]),
				y :- spacing + self.scale * css_get_surrounding_bottom(self),
				self.height := self.Y - y,
				true)))]
			

[process_cell_heights(self:html_table, total_content_height:float) : list[float] ->
	let t% := css_get(self, css_height) % css_percentage,
		nrow := self.nrows,
		heights := make_list(nrow, float, -99999999.0),
		minh := 0.,
		maxh := 0.
	in (for c in (1 .. self.ncols)
			for r in (1 .. nrow)
				(when td := self[r, c]
				in (if (td != self[r - 1, c] & td != self[r, c - 1])
						let h := css_get(td, css_height)
						in (case h
								(css_percentage
									(if (h.value <= 100. & h.value >= 0.)
										heights[r] :max h.value * total_content_height / 100.),
								float
									(if (h > 0.)
										heights[r] :max h),
								any heights[r] :max -(td.height))))),
		for c in (1 .. nrow)
			(if (heights[c] < 0.)
				(minh :+ -(heights[c]),
				maxh :+ -(1.0001 * heights[c]))),
		let h% := 0.,
			n% := 0
		in (for c in (1 .. nrow)
				(if (heights[c] > 0.)
					(h% :+ heights[c],
					n% :+ 1)),
			if (t% & h% + maxh < total_content_height)
				let W := (total_content_height - h% - maxh),
					D := (maxh - minh)
				in for c in (1 .. nrow)
					(if (heights[c] < 0.)
						let cmax := -(1.0001 * heights[c]),
							d := (cmax - -(heights[c]))
						in heights[c] :=  cmax + d * W / D)
			else if (h% + minh > total_content_height)
				let c% := (h% + minh - total_content_height) / float!(n%)
				in for c in (1 .. nrow)
					(if (heights[c] < 0.) heights[c] := -(heights[c]))
			else if (h% + maxh < total_content_height)
				for c in (1 .. nrow)
					(if (heights[c] < 0.)
						heights[c] := -(1.0001 * heights[c]))
			else if (n% < nrow)
				let W := (total_content_height - h% - minh),
					D := (maxh - minh)
				in for c in (1 .. nrow)
					(if (heights[c] < 0.)
						let cmin := -(heights[c]),
							d := (-(1.0001 * heights[c]) - cmin)
						in heights[c] :=  cmin + d * W / D)),
		heights)]

	
// *********************************************************************
// *   Part 13: debug annots                                           *
// *********************************************************************

[print_dom_path(self:html_entity, fz:integer) : void ->
	if known?(hparent, self) print_dom_path(self.hparent, fz - 1),
	?><font style='font-size: <?= fz ?>pt'><?
	case self
		(html_element printf("~A", get(element_name, self)),
		html_word_chunk princ("#text")),
	if (fz != 20) princ("&nbsp;<b>&gt;</b> ")
	?></font><? ]

[draw_bound(self:pdf_document, e:html_entity, pw:float, ph:float, x:float, y:float, w:float, h:float) : void ->
	case e
		(html_word_chunk
			(princ("q 0.3 w 0.8 0.2 0.3 RG "),
			printf("0~I m ~I~I l S Q ", self_float(e.Y), self_float(pw), self_float(e.Y))),
		html_lazy_element
			(princ("q 0.3 w 0.8 0.2 0.3 RG "),
			printf("0~I m ~I~I l S Q ", self_float(e.Y), self_float(pw), self_float(e.Y)))),
	princ("q 0.3 w 0.6 0.6 0.6 RG"),
	printf("~I 0~I~I re S", self_float(x), self_float(w), self_float(ph)),
	printf(" 0~I~I~I re S", self_float(y - h), self_float(pw), self_float(h)),
	printf(" 1 w 0 0 1 RG~I~I~I~I re S Q", self_float(x), self_float(y - h), self_float(w), self_float(h))]

[draw_info(self:pdf_page, e:html_entity, pw:float, ph:float, x:float, y:float, w:float, h:float) : void ->
	?><style>body {font-size:7pt} table {border-collapse:collapse} td {padding:0 3 0 3}</style><?
	?><script language="javascript">function init() { window.resizeTo(450, 700);}</script><?
	?><body  OnLoad="javascript: init()"><?
	?><h2><? print_dom_path(e, 20) ?></h2><?
	?><table border=1 cellpadding=2><tr bgcolor="#DDDDDD"><th>Page<th>Scale<th>X<th>Y<th>Width<th>Height<?
		?><tr><td><?= self.pagenum ?><td><?= e.scale ?><td><?= x ?><td><?= y ?><td><?= w ?><td><?= h
	?></table><br><?
	?><table border=1 cellpadding=2><?
	css_debug_cascade(e)
	?></table></body><? ]

[create_debug_annot(self:pdf_page, x:float, y:float, w:float, h:float) : tuple(pdf_debug_xobject,pdf_embedded_file) ->
	if unknown?(acro_form, self.doc.catalog)
		self.doc.catalog.acro_form := pdf_interactive_form(doc = self.doc),
	let sec := self.doc.catalog.current_section,
		d := sec.dim,
		rollannot := pdf_button(doc = self.doc,
							pageid = self.id,
							debug_box = rectangle!(0., d.top, d.right, 0.)),
		debugfile := pdf_embedded_file(doc = self.doc,
											ignoredate? = true,
											inline_data = blob!(),
											mimetype = "text/html"),
		fspec := pdf_filespec(doc = self.doc, adbeid = uid(), embeddedfile = debugfile),
		shannot := pdf_show_hide_button(doc = self.doc,
							pageid = self.id,
							rollover = rollannot,
							debug_file = fspec,
							debug_box = rectangle!(x, y, x + w, y - h))
	in (fspec.name := "debug" /+ string!(fspec.id) /+ ".html",
		self.doc.catalog.names.embeddedfiles add fspec,
		self.annots add rollannot,
		self.annots add shannot,
		self.doc.catalog.acro_form.fields :add rollannot,
		self.doc.catalog.acro_form.fields :add shannot,
		let rollxo := pdf_debug_xobject(doc = self.doc, deflate? = false)
		in (rollannot.ref_xobject := rollxo,
			tuple(rollxo, debugfile)))]

[push_debug_xobject(self:pdf_debug_xobject) : port ->
	CURRENT_XOBJECT := self,
	push_resource_target(self),
	self.datastream := blob!(),
	use_as_output(self.datastream)]

[push_debug_xobject(self:pdf_embedded_file) : port ->
	use_as_output(self.inline_data)]

[draw_debug_annot(pg:pdf_page, self:html_entity, pw:float, ph:float) : void -> none]

[draw_debug_annot(pg:pdf_page, self:html_word_chunk, pw:float, ph:float) : void ->
	let (r,d) := create_debug_annot(pg, self.X, self.Y + self.ascender, self.width, self.height),
		old := push_debug_xobject(r)
	in (CURRENT_XOBJECT := r,
		draw_bound(pg.doc, self, pw, ph, self.X, self.Y + self.ascender, self.width, self.height),
		pop_resource_target(pg.doc),
		CURRENT_XOBJECT := unknown,
		push_debug_xobject(d),
		draw_info(pg, self, pw, ph, self.X, self.Y + self.ascender, self.width, self.height),
		use_as_output(old))]


[draw_debug_annot(pg:pdf_page, self:html_embeded_element, pw:float, ph:float) : void ->
	let (r,d) := create_debug_annot(pg, self.X, self.Y, self.width, self.height),
		old := push_debug_xobject(r)
	in (CURRENT_XOBJECT := r,
		draw_bound(pg.doc, self, pw, ph, self.X, self.Y, self.width, self.height),
		pop_resource_target(pg.doc),
		CURRENT_XOBJECT := unknown,
		push_debug_xobject(d),
		draw_info(pg, self, pw, ph, self.X, self.Y, self.width, self.height),
		use_as_output(old))]

[draw_debug_annot(pg:pdf_page, self:html_lazy_element, pw:float, ph:float) : void ->
	let (r,d) := create_debug_annot(pg, self.X, self.Y + self.ascender, self.width, self.height),
		old := push_debug_xobject(r)
	in (CURRENT_XOBJECT := r,
		draw_bound(pg.doc, self, pw, ph, self.X, self.Y + self.ascender, self.width, self.height),
		pop_resource_target(pg.doc),
		CURRENT_XOBJECT := unknown,
		push_debug_xobject(d),
		draw_info(pg, self, pw, ph, self.X, self.Y + self.ascender, self.width, self.height),
		use_as_output(old))]

[draw_debug_annot(pg:pdf_page, self:html_placed_word, pw:float, ph:float) : void ->
	let (r,d) := create_debug_annot(pg, self.X, self.height + self.target.ascender, self.target.width, self.target.height),
		old := push_debug_xobject(r)
	in (CURRENT_XOBJECT := r,
		draw_bound(pg.doc, self.target, pw, ph, self.X, self.height + self.target.ascender, self.target.width, self.target.height),
		pop_resource_target(pg.doc),
		CURRENT_XOBJECT := unknown,
		push_debug_xobject(d),
		draw_info(pg, self.target, pw, ph, self.X, self.height + self.target.ascender, self.target.width, self.target.height),
		use_as_output(old))]

[draw_debug_annot(pg:pdf_page, self:html_placed_block, pw:float, ph:float) : void ->
	let (r,d) := create_debug_annot(pg, self.target.X, self.Y, self.target.width, self.height),
		old := push_debug_xobject(r)
	in (draw_bound(pg.doc, self.target, pw, ph, self.target.X, self.Y, self.target.width, self.height),
		pop_resource_target(pg.doc),
		CURRENT_XOBJECT := unknown,
		push_debug_xobject(d),
		draw_info(pg, self.target, pw, ph, self.target.X, self.Y, self.target.width, self.height),
		use_as_output(old))]

[draw_debug_annot(pg:pdf_page, self:html_placed_line, pw:float, ph:float) : void ->
	for w in (self.target as html_line).words
		case w
			(html_placed_word
				(if (css_get(w.target, css_debug) = "yes")
					draw_debug_annot(pg, w, pw, ph)),
			html_entity
				(if (css_get(w, css_debug) = "yes")
					draw_debug_annot(pg, w, pw, ph)))]


[create_debug_annots(self:pdf_page, ops:pdf_html_operation) : void ->
	let sec := self.parent
	in (for e in ops.html_page_elements
			(case e
				(html_placed_line
					draw_debug_annot(self, e, sec.dim.right, sec.dim.top),
				html_entity
					(if (css_get(e, css_debug) = "yes")
						draw_debug_annot(self, e, sec.dim.right, sec.dim.top)),
				html_placed_entity
					(if (css_get(e.target, css_debug) = "yes")
						draw_debug_annot(self, e, sec.dim.right, sec.dim.top)))),
		sec.inside_html_area? := false)]


// *********************************************************************
// *   Part 13: inserting html content                                 *
// *********************************************************************


//<sb> take the current html document of the section and dispatch
// it on section pages
[render_section(self:pdf_section) : void ->
	//[1] render section,
	let cur := self.doc.catalog.current_section
	in when htdoc := get(current_html_document, self)
		in (set_current_section(self),
			auto_layout_html(htdoc, self.dim.right, self.dim.height),
			process_page_breaks(htdoc, self.dim.height, self.dim.height),
			erase(current_html_document, self),
			set_current_section(cur))]



[render_sections(self:pdf_document) : void ->
	for s in self.section_order
		render_section(s[2])]


//<sb> concat an HTML data stream to the current section of
// the PDF document
[insert_html(self:pdf_document, p:port) : void ->
	let sec := self.catalog.current_section
	in (if unknown?(current_html_document, sec)
			(sec.current_html_document := html_document(ref_doc = self, element_name = "body"),
			sec.current_html_document["section"] := get_section_name(sec),
			build_css_styler(self.style_sheet, sec.current_html_document)),
		parse_html(p, sec.current_html_document))]


[insert_html_xobject(self:pdf_document, p:port, n:string, v:string) : tuple(float,float) =>
	let rect := get_page_rect(self)
	in insert_html_xobject(self, p, n, v, width(rect))]

[insert_html_xobject(self:pdf_document, p:port, n:string, v:string, wdth:float) : tuple(float,float) ->
	let sec := self.catalog.current_section,
		xo := pdf_form_xobject(doc = self),
		xold := CURRENT_XOBJECT,
		htdoc := (push_resource_target(xo),
				html_document(ref_doc = self, element_name = "xobjectbody"))
	in (build_css_styler(self.style_sheet, htdoc),
		self.xobject_map[n, v] := xo,
		xo.src := htdoc,
		CURRENT_XOBJECT := xo,
		set_index(p, 0),
		parse_html(p, htdoc),
		auto_layout_html(htdoc, wdth, self.catalog.current_section.dim.height),
		process_page_breaks(htdoc, 0., 0.),
		pop_resource_target(self),
		CURRENT_XOBJECT := xold,
		tuple(htdoc.width, htdoc.height))]

(interface(auto_layout))
(interface(process_min_max_widths))


// *********************************************************************
// *   Part 14: element substitution                                   *
// *********************************************************************


// @cat User defined HTML elements
// @alias extensibility
// The dictionary of handled element may be extended. For a given element name
// we may define a substitution handler that describes the stream substituted
// in place of the element so that such element always relies on core elements.
// This is a convenient way to add new elements definition while being smoothly
// handled by the auto-layout and auto page-break engines. Substitution is used to
// implement block-quotes lists and bullet, and soonly you're own definitions...\br
// The substitution is achieve inside general html element handlers that would
// defaults to all unknown elements. When a candidate restriction of substitution
// handlers (begin_substitution/end_substitution) is found for the requested element
// name, it is applied with an additional context arguments that may be handle with
// the above methods. Contexts are organized in a chained list, only made of substituted
// elements. This hides to the user the hierarchy of elements that are added by the
// substitution handler, the parent element from the context point of view is the first
// (if any) actual parent element that has itself been substituted.\br
// The context also contain the table of attribute such that the substituted element may
// have its own attribute handling. The bracket notation may be used to get an attribute
// value.
// In some situation it is also necessary to transmit a value to a related sub element, in
// such situation one may use the context to store a per-context userdata
// (see lists implementation for a sample usage).
// @cat

// @doc extensibility
begin_substitution :: property(open = 3)
// @doc extensibility
end_substitution :: property(open = 3)

begin_substitution(self:pdf_document, tag:string, e:element_context) : void -> none
end_substitution(self:pdf_document, tag:string, e:element_context) : void -> none


//<sb> for that task, we use an element context given as a parameter
// of substitution handler
element_context <: ephemeral_object(
				userdata:any,
				parser_input:port,
				element:html_element,
				parent_context:element_context)


[html_begin_element(tag:string, data:html_element) : any ->
	let x:any := data
	in (while (known?(x) & not(x % html_substitution))
			x := get(hparent, x),
		let ctx := element_context(),
			s := html_substitution(hparent = data, context = ctx)
		in (ctx.element := s,
			case x
				(html_substitution
					s.context.parent_context := x.context),
			s))]

[apply_begin_substitution(self:html_substitution, pi:port) : html_element ->
	let p := blob!(),
		old := use_as_output(p)
	in (self.context.parser_input := pi,
		apply(begin_substitution, list(self.ref_doc, self.element_name, self.context)),
		if (length(p) > 0)
			let res := internal_parse_html(p, self)
			in (use_as_output(old),
				fclose(p),
				case res
					(html_block_element res,
					any
						(add_pseudo_after(res),
						self.hparent)))
		else (use_as_output(old),
				fclose(p),
				self.hparent))]

[html_end_element(tag:string, data:html_element) : html_element ->
	let x:any := data
	in (while (known?(x) & not(x % html_substitution & x.element_name = tag))
			x := get(hparent, x),
		case x
			(html_substitution
				let p := blob!(),
					old := use_as_output(p)
				in (apply(end_substitution, list(x.ref_doc, tag, x.context)),
					let res := internal_parse_html(p, data)
					in (use_as_output(old),
						fclose(p),
						add_pseudo_after(x),
						x.hparent)),
			any data))]

begin_substitution(self:pdf_document, tag:{"style"}, ctx:element_context) : void ->
	let s := trim(freadline(ctx.parser_input, "</style>", false))
	in (if (length(s) > 0)
			let b := blob!(s)
			in (read_css(self.style_sheet, b),
				fclose(b)))

begin_substitution(self:pdf_document, tag:{"script"}, ctx:element_context) : void ->
	freadline(ctx.parser_input, "</script>", false)

begin_substitution(self:pdf_document, tag:{"head"}, ctx:element_context) : void ->
	let (dum, st?) := freadline(ctx.parser_input, {"<style>", "</head>"}, false)
	in (if (st? = "<style>")
			(begin_substitution(self, "style", ctx),
			freadline(ctx.parser_input, "</head>", false)))
			


/*
//<sb> here are tool to simplify the usage of the context in
// subtitution handlers

//<sb> attribute access can be made with this sugar
[nth(e:element_context, attr:string) : string ->
	when v := e.attributes[attr]
	in v as string else ""]

[nth(e:element_context, attr:string, def:string) : string ->
	when v := e.attributes[attr]
	in v as string else def]

// @doc extensibility
[get_element_name(e:element_context) : string => e.element_tag]
// @doc extensibility
[get_user_data(e:element_context) : any => get(userdata, e)]
// @doc extensibility
[set_user_data(e:element_context, data:any) : void => e.userdata := data]
// @doc extensibility
[get_styler(e:element_context) : pdf_styler => e.parent_data.style]
// @doc extensibility
[get_document(e:element_context) : pdf_document => e.ref_doc]


//<sb> get a safe parent context given its tag
// @doc extensibility
[get_parent(e:element_context, tag:string) : element_context ->
	let p := get(parent_context, e)
	in (if unknown?(p)
			error("substitution hierarchy corrupted, can't find a <~A> parent for <~A>",
					tag, e.element_tag),
		if (p.element_tag != tag) get_parent(p, tag)
		else p as element_context)]

// @doc extensibility
[get_parent(e:element_context) : element_context =>
	let p := get(parent_context, e)
	in (if unknown?(p)
			error("substitution context invalid, <~A> has no parent !", e.element_tag),
		p as element_context)]

//<sb> get a safe parent context that have a tag in tags
// @doc extensibility
[get_parent(e:element_context, tags:subtype[string]) : element_context ->
	let p := get(parent_context, e)
	in (if unknown?(p)
			error("substitution context invalid, <~A> isn't a child of <~A> (one of ~S expected)",
					e.element_tag, p.element_tag, tags),
		if not(p.element_tag % tags) get_parent(p, tags)
		else p as element_context)]

//<sb> print back an argument in the current stream
// @doc extensibility
[relayed_attr(e:element_context, attr:string) : void -> relayed_attr(e, attr, "")]
// @doc extensibility
[relayed_attr(e:element_context, attr:string, def:string) : void ->
	when v := e.attributes[attr]
	in printf(" ~A=\"~A\"", attr, v)
	else
		(if (length(def) > 0)
			printf(" ~A=\"~A\"", attr, def))]

//<sb> or a list of arguments
// @doc extensibility
[relayed_attr(e:element_context, attrs:subtype[string]) : void ->
	for s in attrs
		relayed_attr(e, s)]

//<sb> or any arguments
// @doc extensibility
[relayed_attr(e:element_context) : void ->
	let g := e.attributes.mClaire/graph
	in for i in (1 .. length(g) - 1)
		(if (i mod 2 = 1 & known?(g[i + 1]))
			printf(" ~A=\"~A\"", g[i], g[i + 1]))]

//<sb> the attribute is printed back after having translated its name
// @doc extensibility
[translated_attr(e:element_context, attr:string, newname:string) : void ->
	translated_attr(e, attr, newname, "")]
// @doc extensibility
[translated_attr(e:element_context, attr:string, newname:string, def:string) : void ->
	when v := e.attributes[attr]
	in printf(" ~A=\"~A\"", newname, v)
	else
		(if (length(def) > 0)
			printf(" ~A=\"~A\"", newname, def))]



// *********************************************************************
// *   Part 15: substituted elements                                   *
// *********************************************************************

*/


// Here is the fill_area handler for bullet, the size of the bullet
// is inferred by the height a lower 'x' character in the current font,
// note that we have to manually handle the spacing before attribute
// of the element styler such that the bullet would be vertically
// aligned with the text.
[fill_area(self:pdf_document, ctx:html_bullet, w:float, h:float) : tuple(float, float) ->
	let c := css_get(ctx, css_color),
		f := css_get_font(ctx),
		sz := css_get(ctx, css_font-size),
		asc := get_baseline(self, f, sz),
		xh := get_xheight(self, f, sz),
		r := rectangle!(0.8 * xh, 0.8 * xh)
	in (push_state(self),
		move(self, 0.5 * xh, 0.5 * xh), // translate to the bullet center
		case ctx.bullet_type // draw the bullet as the specified shape
			({"circle"} stroked_circle(self, r, 0.1 * sz, c),
			{"square"} filled_rectangle(self, r, c),
			{"rectangle"} stroked_rectangle(self, r, 0.1 * sz, c),
			{"triangle"} filled_triangle(self, r, c),
			{"disc"} filled_circle(self, r, c),
			{"star"} filled_star(self, r, c),
			any filled_quad(self, r, c)),
		pop_state(self),
		tuple(xh, asc))]



//<sb> handling dynamic elements that depends on document
// user data
/*
user_img :: property(open = 3)
user_text :: property(open = 3)

begin_substitution(doc:pdf_document, self:{"user_img"}, e:element_context) : void ->
	let id := e["id", ""]
	in (if unknown?(doc_userdata, doc)
			error("Failed to add a user image since document user data is unknown (see set_user_data)."),
		if (length(id) = 0)
			error("Failed to add a user image since the id attribute is unknown."),
		?><img <? relayed_attr(e) ?> src="<?= user_img(doc.doc_userdata, id) ?>"><? )

begin_substitution(doc:pdf_document, self:{"user_text"}, e:element_context) : void ->
	let id := e["id", ""]
	in (if unknown?(doc_userdata, doc)
			error("Failed to add a user image since document user data is unknown (see set_user_data)."),
		if (length(id) = 0)
			error("Failed to add a user image since the id attribute is unknown."),
		?><?== user_text(doc.doc_userdata, id) ?><? )

*/