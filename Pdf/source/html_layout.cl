// *********************************************************************
// *   Part 9: layout processing                                       *
// *********************************************************************


wrap_box <: ephemeral_object(
				X:float,
				Y:float,
				width:float,
				height:float,
				bheight:float)


//<sb> apply styler constraints on the given box and
// apply a scale factor on the box when the content overflows
[apply_css_width(self:html_block_element, b:wrap_box) : wrap_box ->
	let wst := css_get(self, css_width),
		wconstraint := b.width
	in (if (wst != "auto")
			(//<sb> the styler defines a width: we use that width
			// as a constraint in which the element should fit
			case wst
				(css_percentage
					(if (wst.value > 0.)
						wconstraint :* (wst.value min 100.) / 100.),
				float wconstraint := wst),
			//<sb> when the constraint is wider than the box a scale
			// factor is applied
			b.width := wconstraint),
		b)]

[apply_css_height(self:html_block_element, b:wrap_box) : boolean ->
	let hst := css_get(self, css_height),
		hconstraint := b.bheight
	in (if (hst != "auto")
			(//<sb> the styler defines a width: we use that width
			// as a constraint in which the element should fit
			case hst
				(css_percentage
					(if (hst.value > 0.)
						hconstraint :* (hst.value min 100.) / 100.),
				float hconstraint := hst),
			//<sb> when the constraint is wider than the box a scale
			// factor is applied
			b.bheight := hconstraint,
			true) else false)]


[auto_layout_html(self:html_document, w:float, h:float) : void ->
	process_min_max_widths(self, minmax()),
	auto_layout(self, wrap_box(width = w, bheight = h))]


[auto_layout(self:html_entity, freebox:wrap_box) : void -> none]
[auto_layout(self:html_embeded_element, freebox:wrap_box) : void -> none]

[auto_layout(self:html_inline_element, freebox:wrap_box) : void -> none]
//	for x in self.hchildren
	//	auto_layout(x, freebox)]

[auto_layout(self:html_block_element, freebox:wrap_box) : void ->
	let stop := css_get_surrounding_top(self),
		sbottom := css_get_surrounding_bottom(self),
		sleft := css_get_surrounding_left(self),
		sright := css_get_surrounding_right(self),
		localbox := wrap_box(bheight = freebox.bheight)
	in (self.X := freebox.X,
		self.Y := freebox.Y,
		localbox.height := stop,
		localbox.X := freebox.X + sleft,
		localbox.Y := freebox.Y - stop,
		localbox.width := freebox.width,
		apply_css_width(self, localbox),
		self.width := localbox.width,
		localbox.width :- sleft + sright,
		for x in self.hchildren
			let h := localbox.height
			in (auto_layout(x, localbox),
				localbox.Y :- localbox.height - h),
		localbox.height :+ sbottom,
		self.height := localbox.height,
		if (self.width > freebox.width)
			apply_scale(self, freebox.X, freebox.Y, freebox.width / self.width),
		let innerwidth := self.width - sright - sleft
		in for c in self.hchildren
			(case c
				(html_block_element
					let dx := innerwidth - c.width
					in (if (dx > 0.)
							let cl := css_get(c, css_margin-left),
								cr := css_get(c, css_margin-right)
							in (if (cl = "auto" & cr = "auto")
									apply_translate(c, 0.5 * dx, 0.)
								else if (cl = "auto")
									apply_translate(c, dx, 0.))))),
		freebox.height :+ self.height)]

[auto_layout(self:html_annotation, freebox:wrap_box) : void ->
	let stop := css_get_surrounding_top(self),
		sbottom := css_get_surrounding_bottom(self),
		sleft := css_get_surrounding_left(self),
		sright := css_get_surrounding_right(self),
		localbox := wrap_box(bheight = freebox.bheight)
	in (self.X := freebox.X,
		self.Y := freebox.Y,
		localbox.X := freebox.X + sleft,
		localbox.Y := freebox.Y - stop,
		localbox.width := freebox.width,
		apply_css_width(self, localbox),
		self.width := localbox.width,
		localbox.width :- sleft + sright,
		let maxh := 0.
		in (for x in self.hchildren
				(localbox.height := 0.,
				auto_layout(x, localbox),
				maxh :max localbox.height),
			localbox.height := maxh + sbottom + stop),
		self.height := localbox.height,
/*		if h?
			(if (self.height > localbox.bheight)
				apply_scale(self, freebox.X, freebox.Y, localbox.bheight / self.height)
			else let sheight := self.height,
					valign := css_get(self, css_vertical-align),
					dy := sheight - localbox.bheight
				in (self.height := localbox.bheight,
					if (dy < 0.)
						case valign
							({"middle"}
								for e in self.hchildren
									apply_translate(e, 0., 0.5 * dy),
							{"bottom"}
								for e in self.hchildren
									apply_translate(e, 0., dy)))),*/
		if (self.width > freebox.width)
			apply_scale(self, freebox.X, freebox.Y, freebox.width / self.width),
		freebox.height :+ self.height)]

		

[add_word(self:list[ephemeral_object], w:html_basic_word, f:integer, sz:float, x:float, y:float, wd:float) : void ->
	let added? := false
	in (if self
			let lw := last(self),
				sp? := false,
				spw := 0.
			in (case lw
					(html_space
						(sp? := true,
						spw := lw.width,	
						lw := self[length(self) - 1] as html_entity)),
				case lw
					(html_word_chunk
						(if (lw.hparent = w.hparent)
							(added? := true,
							lw.width :+ wd + spw,
							if sp?
								(rmlast(self),
								lw.space_count :+ 1,
								lw.word :/+ (" " /+ w.word))
							else lw.word :/+ w.word)))),
		if not(added?)
			let p := w.hparent,
				nw := html_word_chunk(
					ref_doc = w.ref_doc,
					hparent = p,
					word = w.word,
					X = x,
					Y = y,
					width = wd,
					height = get_font_height(w.ref_doc, f, sz))
			in (self add nw,
				nw.ascender := y))]

[auto_layout(self:html_inline_content, freebox:wrap_box) : void ->
	//[1] auto_layout(~S,~S) // self, freebox,
	if (self.lines[1].words)
		let d := self.ref_doc,
			l := self.lines,
			n := length(l[1].words),
			len := 1,
			xmax := (freebox.X + freebox.width) * 1.00001, // fix float rounding mistake
			j := 1,
			i := 1,
			x := freebox.X,
			prevp := unknown,
			prevsz := 0.,
			prevfont := 0,
			line := html_line(ref_doc = self.ref_doc, X = x, hparent = self.hparent)
		in (nth+(l, len, line),
			len :+ 1,
			while (i <= n)
				let w := l[len].words[i]
				in (case w
						(html_br
							(x := freebox.X,
							i :+ 1,
							j := i,
							let sz := css_get_float(w, css_font-size),
								f := css_get_font(w),
								bs := get_baseline(d, f, sz)
							in line.baseline :max bs,
							line.words add w,
							line := html_line(ref_doc = self.ref_doc, 
									hparent = self.hparent, X = x),
							nth+(l, len, line),
							len :+ 1),
						html_space
							(if (i > j)
								(line.words add w,
								w.X := x,
								x :+ w.width),
							i :+ 1),
						html_lazy_element
							let sz := css_get_float(w, css_font-size),
								f := css_get_font(w),
								ww := get_text_width(d, "9999", f, sz), // prediction
								bs := get_baseline(d, f, sz)
							in (w.ascender := bs,
								w.X := x,
								w.height := get_font_height(d, f, sz),
								w.Y := bs,
								if (i > j & x + ww > xmax & l[len].words[i - 1] % html_space)
									(x := freebox.X,
									j := i,
									line := html_line(ref_doc = self.ref_doc,
												hparent = self.hparent, X = x),
									nth+(l, len, line),
									len :+ 1,
									line.baseline :max bs,
									line.words add w,
									x :+ ww,
									line.width := x - freebox.X,
									i :+ 1)
								else
									(line.baseline :max bs,
									line.words add w,
									i :+ 1,
									x :+ ww,
									line.width := x - freebox.X)),
						html_embeded_element
							(if (i > j & x + w.width > xmax & l[len].words[i - 1] % html_space)
								(x := freebox.X,
								j := i,
								line := html_line(ref_doc = self.ref_doc, 
											hparent = self.hparent, X = x),
								nth+(l, len, line),
								len :+ 1,
								w.X := x,
								w.Y := w.height,
								x :+ w.width,
								line.baseline :max w.height,
								line.words add w,
								line.width := x - freebox.X,
								i :+ 1)
							else
								(line.baseline :max w.height,
								w.X := x,
								w.Y := w.height,
								line.words add w,
								i :+ 1,
								x :+ w.width,
								line.width := x - freebox.X)),
						html_basic_word
							let p := w.hparent,
								sz := (if (prevp = p) prevsz else css_get_float(w, css_font-size)),
								f := (if (prevp = p) prevfont else css_get_font(w)),
								ww := get_text_width(d, w.word, f, sz),
								bs := get_baseline(d, f, sz)
							in (prevp := p,
								prevsz := sz,
								prevfont := f,
								if (i > j & x + ww > xmax & l[len].words[i - 1] % html_space)
									(x := freebox.X,
									j := i,
									line := html_line(ref_doc = self.ref_doc,
												hparent = self.hparent, X = x),
									nth+(l, len, line),
									len :+ 1,
									line.baseline :max bs,
									add_word(line.words, w, f, sz, x, bs, ww),
									x :+ ww,
									line.width := x - freebox.X,
									i :+ 1)
								else
									(line.baseline :max bs,
									add_word(line.words, w, f, sz, x, bs, ww),
									i :+ 1,
									x :+ ww,
									line.width := x - freebox.X)),
						any (//[0] warning : found any in auto_layout(~S,~S) ~S // self,freebox,w,
							i :+ 1))),
			shrink(l, len - 1),
			post_layout(self, freebox))]

[intrinsic_layout(self:html_background) : void -> none]

[intrinsic_layout(self:html_img) : void ->
	let stop := css_get_surrounding_top(self),
		sbottom := css_get_surrounding_bottom(self),
		sleft := css_get_surrounding_left(self),
		sright := css_get_surrounding_right(self),
		wd := css_get(self, css_width),
		hd := css_get(self, css_height)
	in (when im := get(src, self)
		in (case wd
				(float self.width := wd), 
			case hd
				(float self.height := hd), 
			if (self.height = 0.)
				self.height := 0.9 * im.imheight,// assume pixel size
			if (self.width = 0.)
				self.width := 0.9 * im.imwidth,	
			self.width :+ sleft + sbottom,
			self.height :+ stop + sright)
		else
			(self.width := css_get_float(self, css_font-size),
			self.height := self.width))]

[intrinsic_layout(self:html_xobject) : void ->
	let stop := css_get_surrounding_top(self),
		sbottom := css_get_surrounding_bottom(self),
		sleft := css_get_surrounding_left(self),
		sright := css_get_surrounding_right(self),
		wd := css_get(self, css_width),
		hd := css_get(self, css_height)
	in (when xo := get(ref_xobject, self)
		in (case wd
				(float self.width := wd),
			case hd
				(float self.height := hd), 
			if (self.height = 0.)
				self.height := xo.xobject_elements[1].height,
			if (self.width = 0.)
				self.width := xo.xobject_elements[1].target.width,
			self.width :+ sleft + sbottom,
			self.height :+ stop + sright))]



[intrinsic_layout(self:html_area) : void ->
	let stop := css_get_surrounding_top(self),
		sbottom := css_get_surrounding_bottom(self),
		sleft := css_get_surrounding_left(self),
		sright := css_get_surrounding_right(self),
		wd := css_get(self, css_width),
		hd := css_get(self, css_height),
		aw := 0.,
		ah := 0.
	in (case wd (float aw := wd),
		case hd (float ah := hd),
		self.width := sleft + sright,
		self.height := sbottom + stop,
		self.target_section.current_area := self,
		self.target_section.inside_html_area? := true,
		let twh := unknown
		in (if known?(userdata, self)
				twh := fill_area(self.ref_doc, self.userdata, aw, ah)
			else
				(when nm := self["name"]
				in (when val := self["value"]
					in twh := fill_area(self.ref_doc, nm, val, aw, ah))),
			case twh
				(tuple(float,float)
					(self.width :+ twh[1],
					self.height :+ twh[2]))),
		self.target_section.inside_html_area? := false)]



[post_layout(self:html_inline_content, freebox:wrap_box) : void ->
	let y := freebox.Y,
		ls := self.lines,
		len := length(ls),
		wmax := freebox.width
	in (for i in (1 .. len) wmax :max ls[i].width,
		for i in (1 .. len)
			let l := ls[i]
			in (l.Y := y,
				post_layout(l, freebox, wmax, i = len),
				y :- l.lineheight,
				l.width := wmax,
				self.height :+ l.lineheight),
		if (wmax > freebox.width)
			apply_scale(self, freebox.X, freebox.Y, freebox.width / wmax),
		freebox.height :+ self.height)]


[post_layout(self:html_line, freebox:wrap_box, wmax:float, lastline?:boolean) : void ->
	let bs := self.baseline,
		wrds := self.words,
		maxdescender := 0.,
		maxascender := 0.
	in (while (wrds & last(wrds) % html_space) rmlast(wrds),
		self.last? := lastline?,
		for w in wrds
			case w
				(html_br
					let fs := css_get_float(w, css_font-size),
						fd := get_descender(w.ref_doc, css_get_font(w), fs)
					in (self.lineheight :max bs + fd,
						self.lineheight :max css_get_lineheight(w)),
				html_lazy_element
					let fs := css_get_float(w, css_font-size),
						fd := get_descender(w.ref_doc, css_get_font(w), fs)
					in (self.lineheight :max bs + fd,
						self.lineheight :max css_get_lineheight(w)),
				html_embeded_element
					(self.lineheight :max w.height,
					self.lineheight :max css_get_lineheight(w)),
				html_word_chunk
					let fs := css_get_float(w, css_font-size),
						fd := get_descender(w.ref_doc, css_get_font(w), fs)
					in (self.lineheight :max bs + fd,
						self.lineheight :max css_get_lineheight(w))),
		for w in wrds
			case w
				(html_lazy_element
					case css_get(w, css_vertical-align)
						({"super"}
							let f := css_get_font(self.hparent),
								sz := css_get_float(self.hparent, css_font-size),
								pbs := get_baseline(w.ref_doc, f, sz)
							in (w.Y := self.Y - bs + pbs - w.Y),
						{"sub"}
							let sz := css_get_float(w, css_font-size),
								fd := get_descender(w.ref_doc, css_get_font(w), sz)
							in (w.Y := self.Y - bs - fd),
						any
							w.Y := self.Y - w.Y - (bs - w.Y)),
				html_embeded_element
					w.Y := self.Y - self.baseline + w.height,
				html_word_chunk
					case css_get(w, css_vertical-align)
						({"super"}
							let f := css_get_font(self.hparent),
								sz := css_get_float(self.hparent, css_font-size),
								pbs := get_baseline(w.ref_doc, f, sz)
							in (w.Y := self.Y - bs + pbs - w.Y),
						{"sub"}
							let sz := css_get_float(w, css_font-size),
								fd := get_descender(w.ref_doc, css_get_font(w), sz)
							in (w.Y := self.Y - bs - fd),
						any
							w.Y := self.Y - w.Y - (bs - w.Y))))]


[lazy_layout(self:html_placed_line, pgnum:integer, pgcnt:integer) : void ->
	let line := self.target as html_line,
		wrds := line.words,
		d := line.ref_doc,
		wline := 0.,
		x := line.X
	in (for w in wrds
			(case w
				(html_pageof
					let (pid, pnum, y) := get_element_page_info(d, w.target),
						idx := string!(pnum),
						sz := css_scaled_get(w, css_font-size),
						f := css_get_font(w),
						ww := get_text_width(d, idx, f, sz)
					in (w.index := idx,
						w.width := ww,
						wline :+ ww),
				html_lazy_element
					let idx := string!((case w
								(html_pagenum pgnum,
								any pgcnt))),
						sz := css_scaled_get(w, css_font-size),
						f := css_get_font(w),
						ww := get_text_width(d, idx, f, sz)
					in (w.index := idx,
						w.width := ww,
						wline :+ ww),
				html_embeded_element wline :+ w.width,
				html_placed_word wline :+ w.target.width,
				html_word_chunk wline :+ w.width)),
		let dx := line.width - wline
		in (if (dx > 0.)
				case css_get(line, css_text-align)
					({"left"}
						for w in wrds
							case w
								(html_embeded_element (w.X := x, x :+ w.width),
								html_placed_word (w.X := x, x :+ w.target.width),
								html_word_chunk (w.X := x, x :+ w.width)),
					{"right"}
						(x :+ dx,
						for w in wrds
							case w
								(html_embeded_element (w.X := x, x :+ w.width),
								html_placed_word (w.X := x, x :+ w.target.width),
								html_word_chunk (w.X := x, x :+ w.width))),
					{"center"}
						(x :+ 0.5 * dx,
						for w in wrds
							case w
								(html_embeded_element (w.X := x, x :+ w.width),
								html_placed_word (w.X := x, x :+ w.target.width),
								html_word_chunk (w.X := x, x :+ w.width))),
					{"justify"}
						let nw := 0
						in (if not(line.last?) // do not justify last line !
								let nsp := 0.
								in (for w in wrds
										case w
											(html_space nsp :+ 1.,
											html_word_chunk nsp :+ float!(w.space_count),
											html_placed_word nsp :+ float!(w.target.space_count)),
									if (dx > 0. & nsp > 0.)
										let dw := dx / nsp
										in for w in wrds
											case w
												(html_embeded_element
													(w.X := x, x :+ w.width),
												html_placed_word
													let fsp := float!(w.target.space_count)
													in (w.target.word_spacing := dw,
														w.X := x,
														w.target.width :+ dw * fsp,
														x :+ w.target.width),
												html_space
													(w.X := x,
													w.width :+ dw,
													x :+ w.width),
												html_word_chunk
													let fsp := float!(w.space_count)
													in (w.word_spacing := dw,
														w.X := x,
														w.width :+ dw * fsp,
														x :+ w.width)))))))]


// unlike block elements td's freebox is already accounted
// of the td width style
[auto_layout(self:html_td, freebox:wrap_box) : void ->
	let stop := css_get_surrounding_top(self),
		sbottom := css_get_surrounding_bottom(self),
		sleft := css_get_surrounding_left(self),
		sright := css_get_surrounding_right(self),
		localbox := wrap_box(bheight = freebox.bheight)
	in (self.X := freebox.X,
		self.Y := freebox.Y,
		localbox.height := stop,
		localbox.X := freebox.X + sleft,
		localbox.Y := freebox.Y - stop,
		localbox.width := freebox.width,
		self.width := localbox.width,
		localbox.width :- sleft + sright,
		for x in self.hchildren
			let h := localbox.height
			in (auto_layout(x, localbox),
				localbox.Y :- localbox.height - h),
		localbox.height :+ sbottom,
		self.height := localbox.height,
		let innerwidth := self.width - sright - sleft
		in for c in self.hchildren
			(case c
				(html_block_element
					let dx := innerwidth - c.width
					in (if (dx > 0.)
							let cl := css_get(c, css_margin-left),
								cr := css_get(c, css_margin-right)
							in (if (cl = "auto" & cr = "auto")
									apply_translate(c, 0.5 * dx, 0.)
								else if (cl = "auto")
									apply_translate(c, dx, 0.))))),
		freebox.height :+ localbox.height)]


// apportion cells
[process_cell_widths(self:html_table, total_content_width:float) : list[float] ->
	let t% := css_get(self, css_width) % css_percentage,
		ncol := self.ncols,
		widths := make_list(ncol, float, 0.),
		minw := 0.,
		maxw := 0.
	in (for r in (1 .. self.nrows)
			for c in (1 .. ncol)
				when td := self[r, c]
				in (if (td != self[r - 1, c] & td != self[r, c - 1])
						let w := css_get(td, css_width)
						in (case w
								(css_percentage
									(if (w.value < 100. & w.value > 0.)
										widths[c] :max w.value * total_content_width / 100.),
								float
									(if (w > 0.)
										widths[c] :max w)))),
		for c in (1 .. ncol)
			(if (widths[c] = 0.)
				(if (self.mincolwidths[c] != self.maxcolwidths[c])
					(minw :+ self.mincolwidths[c],
					maxw :+ self.maxcolwidths[c])
				else widths[c] := self.mincolwidths[c])),
		let w% := 0.,
			n% := 0
		in (for c in (1 .. ncol)
				(if (widths[c] > 0.)
					(w% :+ widths[c],
					n% :+ 1)),
			if (t% & w% + maxw < total_content_width)
				let W := (total_content_width - w% - maxw),
					D := (maxw - minw)
				in for c in (1 .. ncol)
					(if (widths[c] = 0.)
						let cmax := self.maxcolwidths[c],
							d := (cmax - self.mincolwidths[c])
						in widths[c] :=  cmax + d * W / D)
			else if (w% + minw > total_content_width)
				let c% := (w% + minw - total_content_width) / float!(n%)
				in for c in (1 .. ncol)
					(if (widths[c] = 0.) widths[c] := self.mincolwidths[c])
			else if (w% + maxw < total_content_width)
				for c in (1 .. ncol)
					(if (widths[c] = 0.)
						widths[c] := self.maxcolwidths[c])
			else if (n% < ncol)
				let W := (total_content_width - w% - minw),
					D := (maxw - minw)
				in for c in (1 .. ncol)
					(if (widths[c] = 0.)
						let cmin := self.mincolwidths[c],
							d := (self.maxcolwidths[c] - cmin)
						in widths[c] :=  cmin + d * W / D)),
		widths)]


[process_cell_height(self:html_td, cellheight:float) : void ->
	let tdheight := self.height,
		valign := css_get(self, css_vertical-align),
		dy := tdheight - cellheight
	in (self.height :max cellheight,
		if (dy < 0.)
			case valign
				({"middle"}
					for e in self.hchildren
						apply_translate(e, 0., 0.5 * dy),
				{"bottom"}
					for e in self.hchildren
						apply_translate(e, 0., dy)))]


[auto_layout(self:html_table, freebox:wrap_box) : void ->
	let Mleft := css_get(self, css_margin-left),
		Mright := css_get(self, css_margin-right),
		mleft := (case Mleft (float Mleft, any 0.)),
		mright := (case Mright (float Mright, any 0.)),
		mtop := css_get_float(self, css_margin-top),
		mbottom := css_get_float(self, css_margin-bottom),
		spacing := css_get_float(self, css_border-spacing),
		bleft := css_get_float(self, css_border-left-width),
		bright := css_get_float(self, css_border-right-width),
		btop := css_get_float(self, css_border-top-width),
		bbottom := css_get_float(self, css_border-bottom-width),
		wb := apply_css_width(self, copy(freebox)),
		total_spacing := mleft + bleft +
							float!(self.ncols + 1) * spacing +
													bright + mright,
		total_content_width := (wb.width max self.minwidth) - total_spacing,
		colwidths := process_cell_widths(self, total_content_width),
		y := freebox.Y,
		x := freebox.X,
		colbox := wrap_box()
	in (self.X := x,
		self.Y := y,
		y :- mtop + btop,
		x :+ mleft + bleft,
		for r in (1 .. self.nrows)
			let rowheight := 0.,
				oldx := x,
				row:(html_tr U {unknown}) := unknown
			in (y :- spacing,
				for c in (1 .. self.ncols)
					(x :+ spacing,
					if (c > 1)
						x :+ colwidths[c - 1],
					when td := self[r, c]
					in (if (td != self[r, c - 1]) // filter spanned cells
							let span := float!(td.rowspan),
								span-1 := span - 1.
							in (if (td != self[r - 1, c])
									let w := float!(td.colspan - 1) * spacing
									in (colbox.X := x,
										colbox.Y := y,
										colbox.bheight := wb.bheight,
										colbox.height := 0.,
										for i in (1 .. td.colspan)
											w :+ colwidths[c + i - 1],
										colbox.width := w,
										auto_layout(td, colbox),
										let rw := td.hparent as html_tr
										in (row := rw,
											if (rw.X = 0.) (rw.X := x, rw.Y := y),
											if (rw.group.Y = 0.)
												(rw.group.X := x,
												rw.group.Y := y)),
										rowheight :max (colbox.height - spacing * span-1) / span)
								else rowheight :max (td.height - spacing * span-1) / span))),
				case row
					(html_tr
						(row.height := rowheight,
						row.group.height :max (row.group.Y - (row.Y - rowheight)))),
				x := oldx,
				y :- rowheight,
				for c in (1 .. self.ncols)
					when td := self[r, c]
					in (if (td != self[r, c - 1])
					 		(if (td.rowspan = 1) process_cell_height(td, rowheight)
							else if (td = self[r - 1, c]) process_cell_height(td, td.Y - y)))),
		y :- spacing + bbottom + mbottom,
		self.height := self.Y - y,
		self.width := total_spacing,
		for colw in colwidths self.width :+ colw,
		if (self.width > wb.width)
			apply_scale(self, self.X, self.Y, wb.width / self.width),
		freebox.height :+ self.height)]




// *********************************************************************
// *   Part 12: automated page break                                   *
// *********************************************************************

//@cat Driving page break algorithm
// The auto-break algorithm may be driven by a set of attribute allowed
// for any HTML element. These attributes are inspired by CSS. The goal
// of the auto-page-break algorithm is to maximize the amount of elements
// rendered on a single page. Notice that the page-break algorithm would
// only be applied on the main HTML stream, the one which is inserted
// with print_in_html/end_of_html.
// A set of the following attribute policies
// are used constrain the breaking policy of an element :
// \ul
// \li \b page-break-before\/b  can take value "auto", "avoid" or "always"
// \li \b page-break-inside\/b  can take value "auto" or "avoid"
// \li \b page-break-after\/b  can take value "auto", "avoid" or "always"
// \/ul
// For instance the h1 element (title level 1) have by default the attribute
// page-break-before set to always, which means that the auto-page-break algorithm
// have to insert a page break before each h1 element.\br
// Other elements would have by default the "auto" policy for each before/inside/after
// attributes.\br
// For instance if we had a paragraph that explain something followed by a table that
// illustrate that thing we may need to avoid page break inside and between the two
// elements, we would write :
// \code
// (print_in_html(doc)
// 	?><p style='page-break-inside: avoid; page-break-after: avoid'>
// 		This paragraph shows key aspect concerning the following results...
// 	</p>
// 	<table border=1 style='page-break-inside: avoid'>
// 		<tr>
// 			<th>implementation<th>CPU<th>overhead
// 		<tr>
// 			<td>C++<td>12<td>4
//
// 		...
//
// 	</table><?
// end_of_html(doc))
// \/code
// The above group of element (p + table) makes un unbreakable entity unless
// an overflow occurs which would force a page break to occur.\br
// Notice that the before policy and the after policy are someway related for
// a pair of contiguous elements, and a contradiction appends when an element avoids
// after page-breaks and that the following one requires before page-breaks
// (or vice versa). In case of such contradiction the avoid policy takes precedence
// over the always one.
//@cat

//      +--------+           +--------+
//      |  +--+  |           |  +--+  |
//      |  |  |  |           |  |  |  |          |
//      |  +--+  |-+---------|  +--+  |----------v--
//      |  |  |  |  \        +--------+       padding
//      |  |  |  |   `-------|  +--+  |----------^--
//      |  +--+  |           |  |  |  |          |
//      |  |  |  |           |  |  |  |  
//      |  |  |  |           |  +--+  |  


page_break_context <: ephemeral_object(
		ref_doc:pdf_document,			//<sb> pdf document target (where new pages are added)
		empty?:boolean = true,			//<sb> tell if the last operation was a page break (and not a page_add)
		page_height:float,				//<sb> the height of single page (constant)
		page_offset:float,
		page_remaining_height:float,
		current_page_height:float,
		top_paddings:list[float],
		bottom_paddings:list[float],
		entities:list[any],
		pagenum:integer = 1,
		body:html_placed_block,
		target_section:pdf_section,
		page:list[ephemeral_object])			//<sb> elements that have been placed on the current page (flat list)


		self_print(self:page_break_context) : void ->
			printf("<PG(offset ~S, Hrem ~S, [~A] [~A] [~A])",
					self.page_offset, self.page_remaining_height,
					self.entities, self.top_paddings, self.bottom_paddings)

		self_print(self:html_placed_line) : void ->
			printf("<H:~S>", self.height)
		self_print(self:html_placed_block) : void ->
			printf("<~S H:~S Y:~S>", owner(self.target), self.height, self.Y)

[not_empty!(self:page_break_context) : void ->
	self.empty? := false,
	for e in self.entities
		(case e
			(html_placed_entity
				(if not(e % self.page) self.page add e)))]

[fit_page?(pg:page_break_context, h:float) : boolean =>
	(known?(CURRENT_XOBJECT) | h < pg.page_remaining_height)]

[update_link(self:html_entity, y:float) : void ->
	when p := get(hparent, self)
	in case p
		(html_a (p.pageid := get_current_page(p.ref_doc), p.Ypage :max y),
		html_inline_element update_link(p, y))]

on_page_before :: property(open = 3)
on_page_after :: property(open = 3)

[break_page(self:page_break_context) : void ->
	if unknown?(CURRENT_XOBJECT)
		(new_page(self.ref_doc),
		try on_page_before(self.ref_doc,
						get_section_name(self.ref_doc.catalog.current_section))
		catch selector_error[selector = on_page_before] none),
	self.page_offset :+ self.page_height,
	self.page_offset :- self.page_remaining_height,
	if (unknown?(CURRENT_XOBJECT) & known?(body, self))
		self.body.height :+ self.page_remaining_height,
	for v in self.bottom_paddings
		self.page_offset :- v,
	let l := copy(self.entities),
		tm := copy(self.top_paddings),
		bm := copy(self.bottom_paddings),
		pgelems := self.page,
		len := length(pgelems)
	in (while self.entities pop_element(self),
		self.page_remaining_height := self.page_height,
		if (unknown?(CURRENT_XOBJECT) & bm)
			add_page_footer(self, bm),
		self.empty? := true,
		for i in (1 .. len)
			let e := pgelems[i]
			in case e (html_placed_block
							(if (e.target % html_table & e.add_footer?)
								insert_footer(e, self))),
		if known?(CURRENT_XOBJECT)
			(CURRENT_XOBJECT as pdf_form_xobject).xobject_elements := self.page
		else pdf_html_operation(ref_doc = self.ref_doc, html_page_elements = self.page),
		for e in self.page
			(case e
				(html_placed_line
					(for w in (e.target as html_line).words
						(case w
							(html_word_chunk update_link(w, w.Y + w.ascender),
							html_embeded_element update_link(w, w.Y)),
					if known?(CURRENT_XOBJECT)
						lazy_layout(e, -1, -1))),
				html_placed_word update_link(e.target, e.height),
				html_placed_block
					(if (e.target % html_h)
						(e.target.pageid := get_current_page(e.target.ref_doc),
						e.target.Ypage := e.Y)
					else if (e.target % html_annotation)
						(e.target.placedbox := e,
						self.ref_doc.current_page.annots add e.target.ref_annot),
					update_link(e.target, e.Y),
					if unknown?(CURRENT_XOBJECT)
						when a := get_block_a_href(e.target)
						in let lk := pdf_html_link!(e.target, a["href"])
							in (self.ref_doc.current_page.annots add lk,
								lk.linkrect := rectangle!(e.target.X, e.Y,
												e.target.X + e.target.width,
												e.Y - e.height))))),
		self.page := list<ephemeral_object>(),
		self.pagenum :+ 1,
		if (unknown?(CURRENT_XOBJECT) & bm)
			add_page_header(self),
		self.empty? := true,
		for i in (1 .. length(l))
			let e := l[i]
			in case e
				(html_placed_entity push_vertical_padding(e.target, self),
				float push_vertical_padding(self, tm[i], bm[i], 0.)),
		for v in self.top_paddings
			self.page_offset :- v),
		try on_page_after(self.ref_doc,
				get_section_name(self.ref_doc.catalog.current_section))
		catch selector_error[selector = on_page_after] none]

[set_current_page_height(self:page_break_context) : void ->
	self.current_page_height := self.page_height,
	if known?(body, self)
		self.current_page_height :-
			css_get_surrounding_top(self.body.target) +
			css_get_surrounding_bottom(self.body.target),
	if (self.target_section.footer_docs)
		let n := self.pagenum min length(self.target_section.footer_docs),
			htdoc := self.target_section.footer_docs[n]
		in self.current_page_height :- htdoc.height,
	if (self.target_section.header_docs)
		let n := self.pagenum min length(self.target_section.header_docs),
			htdoc := self.target_section.header_docs[n]
		in self.current_page_height :- htdoc.height]

[add_page_header(self:page_break_context) : void ->
	if (self.target_section.header_docs)
		let n := self.pagenum min length(self.target_section.header_docs),
			htdoc := self.target_section.header_docs[n],
			po := self.page_offset
		in (self.page_offset := self.page_height,
			place!(htdoc, self, true),
			self.page_remaining_height :- htdoc.height,
			self.page_offset := po - htdoc.height)]

[push_footer_padding(self:page_break_context) : void ->
	if self.target_section.footer_docs
		let htdoc := self.target_section.footer_docs[1]
		in push_vertical_padding(self, 0., htdoc.height, 0.)]

[add_page_footer(self:page_break_context, l:list[float]) : void ->
	let vpad := 0., tpad := 0.
	in (if (self.target_section.footer_docs)
			let len := length(self.target_section.footer_docs),
				n := self.pagenum min len,
				n+1 := (self.pagenum + 1) min len,
				htdoc := self.target_section.footer_docs[n],
				po := self.page_offset
			in (self.page_offset := htdoc.height,
				place!(htdoc, self, true),
				l[1] := self.target_section.footer_docs[n+1].height,
				self.page_offset := po))]


[place!(self:html_line, pg:page_break_context, copy?:boolean) : void ->
	not_empty!(pg),
	if copy?
		let cpy := copy(self),
			e := html_placed_line(target = cpy)
		in (cpy.words := make_list(ephemeral_object, length(self.words)),
			pg.page add e,
			e.height := self.lineheight,
			for w in self.words
				case w
					(html_word_chunk
						cpy.words add html_placed_word(target = w, X = w.X, height = w.Y + pg.page_offset),
					html_lazy_element
						let cw := copy(w)
						in (cw.Y := w.Y + pg.page_offset,
							cpy.words add cw),
					html_embeded_element
						cpy.words add html_placed_word(target = w, X = w.X, height = w.Y + pg.page_offset)))
	else
		let e := html_placed_line(target = self)
		in (e.height := self.lineheight,
			for w in self.words
				case w
					(html_word_chunk w.Y :+ pg.page_offset,
					html_embeded_element w.Y :+ pg.page_offset),
			pg.page add e)]


[place!(self:html_inline_content, pg:page_break_context, copy?:boolean) : void ->
	for l in self.lines place!(l, pg, copy?)]

[place!(self:html_entity, pg:page_break_context, copy?:boolean) : void -> none]

[place!(self:html_inline_element, pg:page_break_context, copy?:boolean) : void -> none]

[place!(self:html_table_group, pg:page_break_context, copy?:boolean) : void ->
	for c in self.hchildren place!(c, pg, copy?)]

[place!(self:html_table, pg:page_break_context, copy?:boolean) : void ->
	let e := html_placed_block(target = self)
	in (not_empty!(pg),
		e.Y := self.Y + pg.page_offset,
		e.height := self.height,
		pg.page add e,
		e.add_footer? := false,
		when x := get(thead, self) in place!(x, pg, copy?),
		for g in self.body_groups place!(g, pg, copy?),
		when x := get(tfoot, self) in place!(x, pg, copy?))]

[place!(self:html_block_element, pg:page_break_context, copy?:boolean) : void ->
	let e := html_placed_block(target = self)
	in (not_empty!(pg),
		e.Y := self.Y + pg.page_offset,
		e.height := self.height,
		pg.page add e,
		for c in self.hchildren
			place!(c, pg, copy?))]

[pop_element(pg:page_break_context) : void ->
	rmlast(pg.top_paddings),
	rmlast(pg.bottom_paddings),
	let l := pg.entities,
		len := length(l)
	in (if (len > 1)
			let elen := l[len],
				elen-1 := l[len - 1] 
			in (case elen
					(html_placed_entity
						case elen-1
							(html_placed_entity elen-1.height :+ elen.height,
							float l[len - 1] := elen-1 + elen.height),
					float
						case elen-1
							(html_placed_entity elen-1.height :+ elen,
							float l[len - 1] := elen-1 + elen)))),
	rmlast(pg.entities)]

[push_vertical_padding(pg:page_break_context, tpad:float, vpad:float, h:float) : void ->
	pg.page_remaining_height :- tpad + vpad,
	pg.top_paddings add tpad,
	pg.bottom_paddings add vpad,
	pg.entities add h]


[push_vertical_padding(self:html_line, pg:page_break_context) : void ->
	not_empty!(pg),
	let e := html_placed_line(target = self)
	in (e.height := self.lineheight,
		pg.page_remaining_height :- e.height,
		for w in self.words
			case w
				(html_word_chunk w.Y :+ pg.page_offset,
				html_embeded_element w.Y :+ pg.page_offset),
		pg.page add e,
		pg.entities add e,
		pg.top_paddings add 0.,
		pg.bottom_paddings add 0.)]

[push_vertical_padding(self:html_block_element, pg:page_break_context) : void ->
	let e := html_placed_block(target = self),
		ht := css_get_surrounding_top(self) * self.scale,
		hb := css_get_surrounding_bottom(self) * self.scale
	in (e.Y := pg.page_remaining_height,
		for v in pg.bottom_paddings
			e.Y :+ v,
		pg.page_remaining_height :- ht + hb,
		e.height := ht + hb,
		pg.entities add e,
		pg.top_paddings add ht,
		pg.bottom_paddings add hb,
		e)]

[push_vertical_padding(self:html_document, pg:page_break_context) : void ->
	push_vertical_padding@html_block_element(self, pg),
	if unknown?(CURRENT_XOBJECT)
		pg.body := last(pg.entities),
	set_current_page_height(pg)]

[push_vertical_padding(self:html_table, pg:page_break_context) : void ->
	let e := html_placed_block(target = self),
		mtop := css_scaled_get(self, css_margin-top),
		mbottom := css_scaled_get(self, css_margin-bottom),
		btop := css_scaled_get(self, css_border-top-width),
		bbottom := css_scaled_get(self, css_border-bottom-width),
		spacing := css_scaled_get(self, css_border-spacing)
	in (pg.entities add e,
		e.Y := pg.page_remaining_height,
		for v in pg.bottom_paddings
			e.Y :+ v,
		pg.top_paddings add (mtop + btop),
		when tf := get(tfoot, self) in bbottom :+ tf.height + spacing,
		pg.bottom_paddings add (mbottom + bbottom),
		pg.page_remaining_height :- mtop + btop + mbottom + bbottom,
		e.height := mtop + btop + mbottom + bbottom)]

[process_page_breaks(self:html_document, h:float, prem:float) : void ->
	let pg := page_break_context(ref_doc = self.ref_doc)
	in (pg.target_section := self.target_section,
		pg.page_height := h,
		pg.page_remaining_height := prem,
		pg.page_offset := h,
		if unknown?(CURRENT_XOBJECT)
			(push_footer_padding(pg),
			add_page_header(pg)),
		pg.empty? := true,
		process_page_breaks(self, pg),
		if not(pg.empty?) break_page(pg))]

[process_page_breaks(self:html_entity, pg:page_break_context) : void -> none]

[process_page_breaks(self:html_inline_element, pg:page_break_context) : void -> none]

[process_page_breaks(self:html_inline_content, pg:page_break_context) : void ->
	let h := 0
	in for l in self.lines
		(if not(fit_page?(pg, l.lineheight))
			break_page(pg),
		push_vertical_padding(l, pg),
		pop_element(pg))]

[process_page_breaks(self:html_block_element, pg:page_break_context) : void ->
	break_before_if_needed(self, pg),
	let h0 := self.height
	in (if lazy_layout_height(self, pg.current_page_height)
			(push_vertical_padding(pg, 0., 0., self.height),
			place!(self, pg, false),
			pop_element(pg),
			pg.page_offset :- self.height - h0,
			pg.page_remaining_height :- self.height)
		else if (not(self.hchildren) | css_get(self, css_height) != "auto")
			(if not(fit_page?(pg, self.height)) break_page(pg),
			place!(self, pg, false),
			pg.page_remaining_height :- self.height,
			push_vertical_padding(pg, 0., 0., self.height),
			pop_element(pg))
		else
			(push_vertical_padding(self, pg),
			for e in self.hchildren
				process_page_breaks(e, pg),
			pop_element(pg)))]


[fill_appearence(self:html_appearance, pg:page_break_context) : void ->
	CURRENT_XOBJECT := self.ref_xobject,
	push_resource_target(self.ref_xobject),
	let xpg := copy(pg)
	in (xpg.entities := list<any>(),
		xpg.top_paddings := list<float>(),
		xpg.bottom_paddings := list<float>(),
		xpg.page := list<ephemeral_object>(),
		place!(self, xpg, true),
		break_page(xpg)),
	CURRENT_XOBJECT := unknown,
	pop_resource_target(self.ref_doc)]


[process_page_breaks(self:html_annotation, pg:page_break_context) : void ->
	break_before_if_needed(self, pg),
	not_empty!(pg),
	when N := get(normal, self) in fill_appearence(N, pg),
	when R := get(rollover, self) in fill_appearence(R, pg),
	when D := get(down, self) in fill_appearence(D, pg),
	let e := html_placed_block(target = self, height = self.height)
	in (e.Y := pg.page_remaining_height,
		for v in pg.bottom_paddings
			e.Y :+ v,
		pg.page_remaining_height :- e.height,
		pg.page add e,
		pg.entities add e,
		pg.top_paddings add 0.,
		pg.bottom_paddings add 0.,
		pop_element(pg))]


[process_page_breaks(self:html_table_group, pg:page_break_context, spacing:float) : void ->
	if not(fit_page?(pg, self.height + spacing))
		(push_vertical_padding(pg, 0., 0., spacing),
		pop_element(pg),
		break_page(pg),
		insert_header(self.hparent, pg, true, spacing)),
	push_vertical_padding(pg, 0., 0., self.height + spacing),
	place!(self, pg, false),
	pop_element(pg),
	pg.page_remaining_height :- self.height + spacing]

[insert_header(self:html_table, pg:page_break_context, inner?:boolean, spacing:float) : void ->
	when th := get(thead, self)
	in (let po := pg.page_offset,
			ft := pg.top_paddings[length(pg.entities) - 1],
			e := pg.entities[length(pg.entities) - 1]
		in (push_vertical_padding(pg, 0., 0., th.height + spacing),
			if inner? pg.page_offset := -(th.Y) + e.Y - ft - spacing,
			place!(th, pg, true),
			if inner?
				pg.page_offset := po - th.height - spacing,
			pop_element(pg),
			pg.page_remaining_height :- th.height + spacing))]

[insert_footer(self:html_placed_block, pg:page_break_context) : void ->
	let t := self.target as html_table
	in (when tf := get(tfoot, t) 
		in let po := pg.page_offset,
				spacing := css_scaled_get(t, css_border-spacing),
				mbottom := css_scaled_get(t, css_margin-bottom),
				bbottom := css_scaled_get(t, css_border-bottom-width)
			in (pg.page_offset := -(tf.Y) + self.Y - self.height + tf.height + spacing + bbottom + mbottom,
				place!(tf, pg, true),
				pg.page_offset := po))]

[process_page_breaks(self:html_table, pg:page_break_context) : void ->
	let spacing := css_scaled_get(self, css_border-spacing),
		vmin := 3. * spacing,
		h0 := self.height
	in (break_before_if_needed(self, pg),
		if lazy_layout_height(self, pg.current_page_height)
			(push_vertical_padding(pg, 0., 0., self.height),
			place!(self, pg, false),
			pop_element(pg),
			pg.page_offset :- self.height - h0,
			pg.page_remaining_height :- self.height)
		else if fit_page?(pg, self.height)
			(push_vertical_padding(pg, 0., 0., self.height),
			place!(self, pg, false),
			pop_element(pg),
			pg.page_remaining_height :- self.height)
		else
			(if not(pg.empty?)
				(when th := get(thead, self) in vmin :+ th.height,
				when tf := get(tfoot, self) in vmin :+ tf.height,
				if self.body_groups
					vmin :+ self.body_groups[1].height,
				if not(fit_page?(pg, vmin))
					break_page(pg)),
			push_vertical_padding(self, pg),
			push_vertical_padding(pg, 0., spacing, 0.),
			insert_header(self, pg, false, spacing),
			for e in self.body_groups
				(if e.hchildren
					process_page_breaks(e, pg, spacing)),
			pop_element(pg),
			push_vertical_padding(pg, 0., 0., spacing),
			pop_element(pg),
			pop_element(pg)))]




[next_element(self:html_entity) : (html_entity U {unknown}) ->
	when p := get(hparent, self)
	in (while (p % html_inline_element) p := p.hparent,
		let pc := p.hchildren,
			len := length(pc),
			i := get(pc, self)
		in (if (i = len) next_element(p)
			else let n := pc[i + 1]
				in (case n
						(html_inline_element next_element(n),
						any n as html_entity))))
	else unknown]


[prev_element(self:html_entity) : (html_entity U {unknown}) ->
	when p := get(hparent, self)
	in (while (p % html_inline_element) p := p.hparent,
		let pc := p.hchildren,
			len := length(pc),
			i := get(pc, self)
		in (if (i = 1) prev_element(p)
			else let n := pc[i - 1]
				in (case n
						(html_inline_element prev_element(n),
						any n as html_entity))))
	else unknown]




[chain_height(self:html_inline_content, pg:page_break_context) : float ->
	if (css_get(self, css_page-break-inside) = "avoid" | not(breakable?(self)))
		self.height +
			(when n := next_element(self)
			in (case css_get(self, css_page-break-after)
				({"avoid"} chain_height(n, pg),
				{"always"} 0.,
				any (if (css_get(n, css_page-break-before) = "avoid")
						chain_height(n, pg)
					else min_height(n, pg))))
			else 0.)
	else min_height(self, pg)]

[chain_height(self:html_element, pg:page_break_context) : float ->
	if (css_get(self, css_page-break-inside) = "avoid" | not(breakable?(self)))
		(let ch := css_get(self, css_height)
		in (if (ch != "auto")
				case ch
					(css_percentage ch.value * pg.current_page_height / 100.,
					float ch,
					any self.height) else self.height)) +
			(when n := next_element(self)
			in (case css_get(self, css_page-break-after)
				({"avoid"} chain_height(n, pg),
				{"always"} 0.,
				any (if (css_get(n, css_page-break-before) = "avoid")
						chain_height(n, pg)
					else min_height(n, pg))))
			else 0.)
	else min_height(self, pg)]

[break_before_if_needed(self:html_element, pg:page_break_context) : void -> 
	if (unknown?(CURRENT_XOBJECT) & not(pg.empty?))
		(case css_get(self, css_page-break-after)
			({"always"} none,
			{"avoid"}
				(if not(fit_page?(pg, chain_height(self, pg)))
					break_page(pg)),
			any when prev := prev_element(self)
				in (let pafter := css_get(prev, css_page-break-after)
					in (if (pafter = "always")
							break_page(pg)
						else if (pafter != "avoid" & css_get(self, css_page-break-before) = "always")
							break_page(pg)
						else if not(fit_page?(pg, chain_height(self, pg)))
							break_page(pg)))
				else (if not(fit_page?(pg, chain_height(self, pg)))
						break_page(pg))))]

[min_height(self:html_entity, pg:page_break_context) : float -> 0.]

[min_height(self:html_block_element, pg:page_break_context) : float ->
	let ch := css_get(self, css_height)
	in (if (ch != "auto")
			case ch
				(css_percentage ch.value * pg.current_page_height / 100.,
				float ch,
				any self.height)
		else
			(case css_get(self, css_page-break-inside)
				({"avoid"} self.height,
				any
					(css_get_surrounding_top(self) +
							(if self.hchildren min_height(self.hchildren[1], pg)
							else 0.) +
						css_get_surrounding_bottom(self)))))]

[min_height(self:html_inline_content, pg:page_break_context) : float -> self.lines[1].lineheight]

[min_height(self:html_inline_element, pg:page_break_context) : float ->
	(if self.hchildren min_height(self.hchildren[1], pg)
	else 0.)]

[min_height(self:html_table, pg:page_break_context) : float ->
	let ch := css_get(self, css_height)
	in (if (ch != "auto")
			case ch
				(css_percentage ch.value * pg.current_page_height / 100.,
				any self.height)
		else case css_get(self, css_page-break-inside)
			({"avoid"} self.height,
			any
				let spacing := css_get(self, css_border-spacing)
				in (css_get_surrounding_top(self) +
						spacing + 
							(when th := get(thead, self) in th.height + spacing else 0.) +
						(if (self.body_groups)
							(self.body_groups[1].height + spacing)
						else 0.) +
					css_get_surrounding_bottom(self))))]

[breakable?(self:html_entity) : boolean -> false]

[breakable?(self:html_block_element) : boolean ->
	let n := 0, cb? := false
	in (for c in self.hchildren
			(case c
				(html_inline_content
					(n :+ 1,
					cb? := breakable?(c)),
				html_block_element
					(n :+ 1,
					cb? := breakable?(c))),
			if (n > 1 | cb?)
				break(true)))]

[breakable?(self:html_inline_content) : boolean -> length(self.lines) > 1]

[breakable?(self:html_inline_element) : boolean ->
	exists(c in self.hchildren|breakable?(c))]

[breakable?(self:html_table) : boolean -> length(self.body_groups) > 1]


