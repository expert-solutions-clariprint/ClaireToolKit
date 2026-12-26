
// *********************************************************************
// * CLAIRE                                            Sylvain Benilan *
// * png.cl                                                            *
// * Copyright (C) 2000 - 2004 xl. All Rights Reserved                 *
// *********************************************************************

// *********************************************************************
// *   Part 1: png tools                                               *
// *   Part 2: png api                                                 *
// *********************************************************************


// *********************************************************************
// *   Part 1: png tools                                               *
// *********************************************************************

[ord(self:char) : integer ->
	let n := integer!(self)
	in (if (n < 0) n := -(n),
		if (n > 255) n - 256
		else n)]


[private/png_abs(x:integer) : integer -> if (x < 0) -(x) else x]

[private/png_paeth(a:integer, b:integer, c:integer) : integer ->
	let p := a + b - c,
		pa := png_abs(p - a),
		pb := png_abs(p - b),
		pc := png_abs(p - c)
	in (if (pa <= pb & pa <= pc) a
		else if (pb <= pc) b
		else c)]

[private/png_inflate(data:string) : string ->
	let src := port!(),
		out := port!()
	in (fwrite(data, src),
		set_index(src, 0),
		let inf := Zlib/deflater!(src) in
			(freadwrite(inf, out),
			 fclose(inf),
			 fclose(src),
			 string!(out)))]

[private/png_deflate(data:string) : string ->
	let out := port!() in
	(let def := Zlib/deflater!(out) in
		(fwrite(data, def),
		 fclose(def)),
	 string!(out))]

// Split an inflated PNG scanline stream of color type 4 (gray+alpha) or
// 6 (RGBA), unfiltering PNG rows, into color scanlines and alpha scanlines
// (each row is prefixed with filter type 0 for PDF Predictor 15).
[private/png_split_alpha(raw:string, width:integer, height:integer, colortype:integer) : tuple(string,string) ->
	let bpp := (if (colortype = 6) 4 else 2),
		rowbytes := width * bpp,
		color_rowbytes := (if (colortype = 6) width * 3 else width),
		expected := (rowbytes + 1) * height,
		color := make_string((color_rowbytes + 1) * height, char!(0)),
		alpha := make_string((width + 1) * height, char!(0)),
		prev := make_string(rowbytes, char!(0)),
		cur := make_string(rowbytes, char!(0)),
		tmp := make_string(rowbytes, char!(0)),
		rawpos := 1,
		cpos := 1,
		apos := 1
	in (if (length(raw) < expected)
			error("PNG: truncated image data (~S < ~S bytes)", length(raw), expected),
		for y in (1 .. height)
			let ft := ord(raw[rawpos]) in
			(rawpos :+ 1,
			 for x in (1 .. rowbytes)
				(let val := ord(raw[rawpos + x - 1]),
					a := (if (x > bpp) ord(cur[x - bpp]) else 0),
					b := ord(prev[x]),
					c := (if (x > bpp) ord(prev[x - bpp]) else 0)
				in (if (ft = 1) val :+ a
					else if (ft = 2) val :+ b
					else if (ft = 3) val :+ ((a + b) / 2)
					else if (ft = 4) val :+ png_paeth(a, b, c)
					else if (ft != 0) error("PNG: unsupported filter type ~S", ft),
					cur[x] := char!(val mod 256))),
			 rawpos :+ rowbytes,
			 color[cpos] := char!(0), cpos :+ 1,
			 alpha[apos] := char!(0), apos :+ 1,
			 if (colortype = 6)
				(for px in (1 .. width)
					let p := (px - 1) * 4 + 1 in
					(color[cpos] := cur[p], cpos :+ 1,
					 color[cpos] := cur[p + 1], cpos :+ 1,
					 color[cpos] := cur[p + 2], cpos :+ 1,
					 alpha[apos] := cur[p + 3], apos :+ 1))
			 else
				(for px in (1 .. width)
					let p := (px - 1) * 2 + 1 in
					(color[cpos] := cur[p], cpos :+ 1,
					 alpha[apos] := cur[p + 1], apos :+ 1)),
			 tmp := prev,
			 prev := cur,
			 cur := tmp),
		tuple(color, alpha))]

[getbytes(data:string, pos:integer, num:integer) : integer ->
	let ret := 0, i := 0
	in (while (i < num)
			(ret :* 256,
			ret :+ ord(data[pos + i]),
			i :+ 1), ret)]


// @doc Images
[png_image_size(self:string) : tuple(float,float) ->
	let fp := fopen(self,"r"),
		header := string!(char!(137)) /+ "PNG" /+ string!(char!(13)) /+ string!(char!(10)) /+ string!(char!(26)) /+ string!(char!(10)),
		data := fread(fp, 256),
		width := 0.0,
		height := 0.0
	in (fclose(fp),
		if (substring(data, 1, 8) != header)
      		error("The file ~A does not have a valid PNG header", self),
		let chunkLen := getbytes(data, 9, 4),
      		chunkType := substring(data, 13, 16)
      	in (if (chunkType = "IHDR")
      			(width := float!(getbytes(data, 17, 4)),
			  	height := float!(getbytes(data, 21, 4))),
			tuple(width,height)))]

// *********************************************************************
// *   Part 2: png api                                                 *
// *********************************************************************

DOC_IMAGES[self:pdf_document, src:string] : (pdf_image U {unknown}) := unknown

[load_png(self:pdf_document, f:string) : pdf_image ->
	f := realpath(f),
	if (isfile?(f /+ "8")) load_png(self, (f /+ "8"))
	else when png := DOC_IMAGES[self, f]
		in (use_resource(png),
			png)
		else let fp := fopen(f,"r"),
				png := load_png(self, fp)
				in (fclose(fp),
					DOC_IMAGES[self, f] := png,
				png)]

[load_png(self:pdf_document, fp:port) : pdf_png ->
	//[-100] load_jpg(),
	let png := pdf_png(doc = self),
		header := string!(char!(137)) /+ "PNG" /+ string!(char!(13)) /+ string!(char!(10)) /+ string!(char!(26)) /+ string!(char!(10)),
		data := "", idata := "", pdata := "",
		p := 9, len := 0,
		haveHeader? := false,
		transparency? := false
	in (while not(eof?(fp)) data :/+ fread(fp,1024),
		if (substring(data,1,8) != header)
			error("The port ~S does not have a valid PNG header", fp),
		len := length(data),
		self.current_image_id :+ 1,
		png.imid := self.current_image_id,
		while (p < len)
			let chunkLen := getbytes(data, p, 4)
			in (case substring(data,p + 4, p + 7) // chunk type
					({"IHDR"} // this is where all the file information comes from
						(png.imwidth := float!(getbytes(data, p + 8, 4)),
						png.imheight := float!(getbytes(data, p + 12, 4)),
						png.bitdepth := ord(data[p + 16]),
						png.colortype := ord(data[p + 17]),
						png.m_compression := ord(data[p + 18]),
						png.m_filter := ord(data[p + 19]),
						png.m_interlaced := ord(data[p + 20]),
						haveHeader? := true,
						if (png.m_compression != 0)
							error("unknown compression method for PNG file ~S", fp),
						if (png.m_filter != 0)
							error("unsupported filter method for PNG file ~S", fp)),

					{"PLTE"} pdata :/+ substring(data, p + 8, p + 7 + chunkLen),

					{"IDAT"} idata :/+ substring(data, p + 8, p + 7 + chunkLen),

					{"tRNS"} //this chunk can only occur once and it must occur after the PLTE chunk and before IDAT chunk 
						(transparency? := true,
						case png.colortype
							// indexed color, rbg 	
							// corresponding to entries in the plte chunk 
							//  Alpha for palette index 0: 1 byte 
							//  Alpha for palette index 1: 1 byte 
							//  etc... 
							// there will be one entry for each palette entry. up until the last non-opaque entry.
							// set up an array, stretching over all palette entries which will be o (opaque) or 1 (transparent)
							({3} let trans := 0, i := chunkLen
								in (png.t_type := "indexed",
									while (i >= 0)
										(if (ord(data[p + 8 + i]) = 0) trans := i,
										i :- 1),
									png.t_data := trans),
						
							// grayscale 
							// corresponding to entries in the plte chunk 
							//  Gray: 2 bytes, range 0 .. (2 ^ bitdepth) - 1 
							{0} (png.t_type := "indexed",
								png.t_data := ord(data[p + 9])),

							// truecolor 
							// corresponding to entries in the plte chunk 
							//  Red: 2 bytes, range 0 .. (2 ^ bitdepth) - 1 
							//  Green: 2 bytes, range 0 .. (2 ^ bitdepth) - 1 
							//  Blue: 2 bytes, range 0 .. (2 ^ bitdepth) - 1 
							{2} (png.t_r := getbytes(data,p + 8,2), // r from truecolor 
								png.t_g := getbytes(data,p + 10,2), // g from truecolor 
								png.t_b := getbytes(data,p + 12,2)), // b from truecolor 
							any
								//unsupported transparency type 
								error("unsupported transparency type for PNG file ~S", fp)))),
				p :+ chunkLen + 12),
		if not(haveHeader?)
			error("Information header is missing for PNG file ~S", fp),
		if (known?(m_interlaced, png) & png.m_interlaced > 0)
			error("There appears to be no support for interlaced images in pdf for PNG file ~S", fp),
		if (png.bitdepth > 8)
			error("Only bit depth of 8 or less is supported for PNG file ~S", fp),
		if not(png.colortype % {0,2,3,4,6})
			error("Unsupported PNG color type ~S for PNG file ~S", png.colortype, fp),
		if ((png.colortype = 4 | png.colortype = 6) & png.bitdepth != 8)
			error("Only 8-bit alpha PNG images are supported for PNG file ~S", fp),
		let cs := pdf_image_colorspace(doc = self, spdata = pdata)
		in (case png.colortype
				({3} (cs.space := "DeviceRGB", png.ncolor := 1),
				{2} (cs.space := "DeviceRGB", png.ncolor := 3),
				{0} (cs.space := "DeviceGray", png.ncolor := 1),
				{6} (cs.space := "DeviceRGB", png.ncolor := 3),
				{4} (cs.space := "DeviceGray", png.ncolor := 1)),
			if (png.colortype = 4 | png.colortype = 6)
				let raw := png_inflate(idata),
					split := png_split_alpha(raw, integer!(png.imwidth), integer!(png.imheight), png.colortype)
				in (png.pngdata := png_deflate(split[1]),
					png.smask := pdf_image_alpha(doc = self,
												alphadata = png_deflate(split[2]),
												imwidth = png.imwidth,
												imheight = png.imheight,
												bitdepth = 8))
			else png.pngdata := idata,
			png.colorspace := cs),
		use_resource(png),
		png)]
	

[show_image(self:pdf_image, x:float, y:float, w:float, h:float) : void ->
	if (w = 0.0) w := h / self.imheight * self.imwidth,
	if (h = 0.0) h := w * self.imheight / self.imwidth,
	self.doc.current_content.operations :add
		pdf_image_show(ref_doc = self.doc, im = self, imx = x, imy = y, imwidth = w, imheight = h)]

[show_image(self:pdf_image, x:float, y:float) : void =>
	show_image(self, x, y, self.imwidth, self.imheight)]

[show_image(self:pdf_image, r:rectangle) : void =>
	self.doc.current_content.operations :add
		pdf_image_show(ref_doc = self.doc, im = self, imx = r.left, imy = r.bottom, imwidth = width(r), imheight = height(r))]


[normalize(self:pdf_image, w:float, h:float) : tuple(float, float) ->
	let WoverH := self.imwidth / self.imheight,
		woverh := w / h,
		f := WoverH / woverh
	in (if (f > 1.)
			tuple(w, h / f)
		else tuple(w * f, h))]


// *********************************************************************
// *   Part 2: jpg api                                                 *
// *********************************************************************

[load_jpg(self:pdf_document, f:string) : pdf_image ->
	f := realpath(f),
	if (isfile?(f /+ "8")) load_jpg(self, (f /+ "8"))
	else when png := DOC_IMAGES[self, f]
		in (use_resource(png),
			png)
		else let fp := fopen(f,"r"),
				png := load_jpg(self, fp)
				in (fclose(fp),
					DOC_IMAGES[self, f] := png,
				png)]

/*

function jpegProps(data) {          // data is an array of bytes
    var off = 0;
    while(off<data.length) {
        while(data[off]==0xff) off++;
        var mrkr = data[off];  off++;
        
        if(mrkr==0xd8) continue;    // SOI
        if(mrkr==0xd9) break;       // EOI
        if(0xd0<=mrkr && mrkr<=0xd7) continue;
        if(mrkr==0x01) continue;    // TEM
        
        var len = (data[off]<<8) | data[off+1];  off+=2;  
        
        if(mrkr==0xc0) return {
            bpc : data[off],     // precission (bits per channel)
            h   : (data[off+1]<<8) | data[off+2],
            w   : (data[off+3]<<8) | data[off+4],
            cps : data[off+5]    // number of color components
        }
        off+=len-2;
    }
}
*/
//
[jpegProps(fp:blob) : (tuple U {unknown})
-> set_index(fp,0),
	let res:(tuple U {unknown}) := unknown
	in (while not(eof?(fp))
		let mrkr := integer!(getc(fp))
		in (while (mrkr = \xFF & not(eof?(fp))) mrkr := integer!(getc(fp)),
			if (mrkr = \xd8) none					// SOI
			else if (mrkr = \xd9) break()				// EOI
			else if (\xd0 <= mrkr & mrkr <= \xd7) none	// RSTn
			else if (mrkr = \x01) none				// TEM
			else
				let hi := integer!(getc(fp)),
					lo := integer!(getc(fp)),
					len := (hi << 8) + lo
				in (// SOF markers: C0..CF except C4 (DHT), C8 (JPG), CC (DAC)
					if (mrkr % {192,193,194,195,197,198,199,201,202,203,205,206,207})
						let bpc := integer!(getc(fp)),
							h1 := integer!(getc(fp)),
							h2 := integer!(getc(fp)),
							w1 := integer!(getc(fp)),
							w2 := integer!(getc(fp)),
							ncol := integer!(getc(fp))
						in (res := tuple(bpc, (h1 << 8) + h2, (w1 << 8) + w2, ncol),
							break())
					else fskip(fp, len - 2))),
		set_index(fp,0),
		res)]

//
[load_jpg(self:pdf_document, fp:port) : pdf_jpg ->
	//[-100] load_jpg(),
	let fb := (if (fp % blob) fp else blob!(fp)) in 
	when jpgProps := jpegProps(fb)
	in let (bpc,h,w,ncol) := jpgProps in 
		let jpg:pdf_jpg := pdf_jpg(doc = self, imwidth = float!(w), imheight = float!(h), bitdepth = bpc, colortype = ncol, ncolor = 3)
	in (
		self.current_image_id :+ 1,
		jpg.imid := self.current_image_id,
	
		if not(jpg.colortype % {1,3,4})
			error("Unsupported JPEG component count ~S for jpg file ~S", jpg.colortype, fp),
		let cs := pdf_image_colorspace(doc = self, space = "DeviceRGB")
		in (case jpg.colortype
				({1} (cs.space := "DeviceGray", jpg.ncolor := 1),
				{3} (cs.space := "DeviceRGB", jpg.ncolor := 3),
				{4} (cs.space := "DeviceCMYK", jpg.ncolor := 4)),
			jpg.jpgdata := fb,
			jpg.colorspace := cs),
		use_resource(jpg),
		jpg)
	else (	error("Unable to extract jpg properties from jpg file ~S",fp),
			pdf_jpg())]

[private/looks_like_jpeg?(fp:blob) : boolean ->
	set_index(fp, 0),
	let ok? := false in
	(if not(eof?(fp))
		let b1 := integer!(getc(fp)) in
		(if (b1 = 255 & not(eof?(fp)))
			let b2 := integer!(getc(fp)) in
			(if (b2 = 216) ok? := true)),
	set_index(fp, 0),
	ok?)]

[load_pngUjpg(self:pdf_document, fp:port) : (pdf_jpg U pdf_png)
-> let fb := (if (fp % blob) fp else blob!(fp)) in
	(set_index(fb, 0),
	if looks_like_jpeg?(fb) load_jpg(self, fb)
	else load_png(self, fb))]

[load_pngUjpg(self:pdf_document, f:string) : pdf_image ->
	f := realpath(f),
	if (isfile?(f /+ "8")) load_pngUjpg(self, (f /+ "8"))
	else when png := DOC_IMAGES[self, f]
		in (use_resource(png),
			png)
		else let fp := fopen(f,"r"),
				png := load_pngUjpg(self, fp)
				in (fclose(fp),
					DOC_IMAGES[self, f] := png,
				png)]
