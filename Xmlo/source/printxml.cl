
//************************************************************************************************
// API contextualisées
//************************************************************************************************


[printSimple(ctx:context,self:(string U char U boolean U integer U float U port)) : void ->
	case self
		(string princ(url_encode(self)),
		char princ(url_encode(make_string(1, self))),
		blob (encode64(self,cout(),64),
			set_index(self,0)),
		port (
			encode64(self,cout(),64)),
		(integer U boolean U float) print(self))]


[printXmlOneKey(ctx:context, p:property, self:(string U char U boolean U integer U float), key:any) : void ->
	let pnm! := p.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~IEntry ~Ikey=\"~I\">~I</~I:~IEntry>", 
				printXmlName(pnm!),
				printXmlName(p),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf("xmlns:~I=~S ",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				printSimple(ctx,key),
				printSimple(ctx,self),
				printXmlName(pnm!),
				printXmlName(p)),
		if addns? ctx.xmlns?[pnm!] := false)]

[printXmlTwoKey(ctx:context, p:property, self:(string U char U boolean U integer U float), key1:any, key2:any) : void ->
	let pnm! := p.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~IEntry ~Ikeys=\"~I,~I\">~I</~I:~IEntry>",
				printXmlName(pnm!),
				printXmlName(p),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf("xmlns:~I=~S ",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				printSimple(ctx,key1),
				printSimple(ctx,key2),
				printSimple(ctx,self),
				printXmlName(pnm!),
				printXmlName(p)),
		if addns? ctx.xmlns?[pnm!] := false)]

[printXmlOneKey(ctx:context, p:property, self:bag, key:any) : void ->
	let pnm! := p.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~IEntry ~Ikey=\"~I\">~I</~I:~IEntry>", 
			printXmlName(pnm!),
			printXmlName(p),
			printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf("xmlns:~I=~S ",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
			printSimple(ctx,key),
			(for i in self printXml(ctx, i)),
			printXmlName(pnm!),
			printXmlName(p)),
		if addns? ctx.xmlns?[pnm!] := false)]

[printXmlTwoKey(ctx:context, p:property, self:bag, key1:any, key2:any) : void ->
	let pnm! := p.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~IEntry ~Ikeys=\"~I,~I\">~I</~I:~IEntry>", 
			printXmlName(pnm!),
			printXmlName(p),
			printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf("xmlns:~I=~S ",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
			printSimple(ctx,key1),
			printSimple(ctx,key2),
			(for i in self printXml(ctx, i)),
			printXmlName(pnm!),
			printXmlName(p)),
		if addns? ctx.xmlns?[pnm!] := false)]




[printXml(ctx:context, self:property, val:(integer U float U boolean)) : void ->	
	let pnm! := self.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~I~I>~S</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				val,
				printXmlName(pnm!),
				printXmlName(self)),
		if addns? ctx.xmlns?[pnm!] := false)]

[printXml(ctx:context, self:property, val:(string U char)) : void ->	
	let pnm! := self.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~I~I>~A</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				(case val (char url_encode(string!(val)),
							any url_encode(val))),
				printXmlName(pnm!),
				printXmlName(self)),
		if addns? ctx.xmlns?[pnm!] := false)]

[printXml(ctx:context, self:property, val:port) : void ->	
	let pnm! := self.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~I~I>~I</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				(encode64(val,cout(),76), if (val % blob) set_index(val,0)),
				printXmlName(pnm!),
				printXmlName(self)),
		if addns? ctx.xmlns?[pnm!] := false)]



[printXml(ctx:context, self:(string U char U boolean U integer U float U port)) : void ->
	let own := owner(self), pnm! := own.name.module!, addns? := not(ctx.xmlns?[pnm!]) in
		(printf("<~I:~I~I>~I</~I:~I>", 
				printXmlName(pnm!),
				printXmlName(own),
				printNamespaces(ctx), //  (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S ",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				printSimple(ctx,self),
				printXmlName(pnm!),
				printXmlName(own)),
		if addns? ctx.xmlns?[pnm!] := false)]

//<sb> allow a custom convertion of a object to tag (e.g. Soap)
objectToEnterTag :: property(open = 3)
objectToLeaveTag :: property(open = 3)

[objectToEnterTag(ctx:context,self:object) : boolean ->
	let own := owner(self), pnm! := own.name.module!, addns? := not(ctx.xmlns?[pnm!])
	in (printf("~I:~I~I",
				printXmlName(pnm!),
				printXmlName(own),
				printNamespaces(ctx)),
		true)]
				
[objectToLeaveTag(ctx:context, self:object) : void ->
	let own := owner(self), pnm! := own.name.module!
	in (printf("~I:~I",
				printXmlName(pnm!),
				printXmlName(own)),
		if (ctx.xmlnso?[self]) ctx.xmlns?[pnm!] := false,
		true)]


[printXml(ctx:context, self:any) : void ->
	let own := owner(self),
		allProps := xmlizedTree?(ctx,own)
	in printf("<~I>~I</~I>", 
				(objectToEnterTag(ctx,self) as boolean),
				(for i in {s in (own.slots but (isa @ object)) |
							(allProps & not(xmlized?(ctx,i.selector,own))) |
							xmlized?(ctx,i.selector,own)}
					printXml(ctx, i.selector, get(i.selector, self))),
				objectToLeaveTag(ctx,self))]


[printXml(ctx:context,self:list) : void ->
	printf("<claire:list~I~I>~I</claire:list>", 
			(if of(self) printf(" of=\"~I/~I\"",printXmlName(of(self).name.module!),printXmlName(of(self)))),
			printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := false, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
			for i in self printXml(ctx,i))]
	
[printXml(ctx:context,self:tuple) : void ->
	for i in self printXml(ctx,i)]

[printXml(ctx:context,self:property, val:table) : void ->	
	let pnm! := self.name.module!,
		addns?:boolean := not(ctx.xmlns?[pnm!])
	in
		(printf("<~I:~I~I>~I</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := false, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				(for i in (1 .. length(val.mClaire/graph))
					(if (((i + 2) mod 2) = 1 & known?(val.mClaire/graph[i]))
						(if (domain(val) % tuple)
							printXmlTwoKey(ctx,self,val.mClaire/graph[i + 1],
											val.mClaire/graph[i][1],
											val.mClaire/graph[i][2])
						else printXmlOneKey(ctx,self,val.mClaire/graph[i + 1],
											val.mClaire/graph[i])))),
				printXmlName(pnm!),
				printXmlName(self)),
		if addns? ctx.xmlns?[pnm!] := false)]		

[printXml(ctx:context,self:property, val:bag) : void ->	
	let pnm! := self.name.module!,
		addns?:boolean := not(ctx.xmlns?[pnm!])
	in (printf("<~I:~I~I>~I</~I:~I>",
			printXmlName(pnm!),
			printXmlName(self),
			printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
			(for i in val printXml(ctx,i)),
			printXmlName(pnm!),
			printXmlName(self)),
		if addns? ctx.xmlns?[pnm!] := false)]

[sortbyclass(a:any,b:any) : boolean -> Core/Oid(a.isa) < Core/Oid(b.isa)]
// [sortbyclass(a:any,b:any) : boolean -> a.isa.name.name < b.isa.name.name]


[implode(s:set[string],sep:string) : string
-> let f? := true,
		str := ""
	in (for x in s 
			(if f? f? := false else str :/+ sep, 
			str :/+ x),
		str)]

[implode(s:list[string],sep:string) : string
-> let f? := true,
		str := ""
	in (for x in s 
			(if f? f? := false else str :/+ sep, 
			str :/+ x),
		str)]



[printXmlCsv(ctx:context,self:property, val:bag) : void ->	
	if (length(val) > 0)
		let pnm! := self.name.module!,
			addns?:boolean := not(ctx.xmlns?[pnm!])
		in (printf("<~I:~I~I>~I==\n</Xmlo:CsvList></~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				(let c_class := any,
					properties:list[slot] := nil
				in (for o in sort(sortbyclass @ any,val)
						(if (o.isa != c_class) (
							if (c_class != any) printf("==\n</Xmlo:CsvList>"),
							c_class := o.isa,
							properties := list{x in c_class.slots | Xmlo/xmlized?( ctx, selector(x), c_class)},
							printf("<Xmlo:CsvList of=\"~I:~I\" properties=\"~I\">",
									printXmlName(c_class.name.module!),
									printXmlName(c_class),
									(let sep := "" in (
										for x in properties (printf("~A~I:~I",sep,printXmlName(x.selector.name.module!),printXmlName(selector(x))), sep := ";"))))),
						let first? := true 
						in for p in properties
							let val := get(selector(p),o)
							in (if first? (first? := false) else princ(";"),
								case val (string princ(url_encode(val)),
											boolean princ((if val "true" else "false")),
											(integer U float) princ(val),
											bag princ(url_encode(implode(val,";"))))),
						princ("\n"),
						none))),
				printXmlName(pnm!),
				printXmlName(self)),
			if addns? ctx.xmlns?[pnm!] := false)]



[printXml(ctx:context,self:property, val:list[(integer U string U integer U float U port U boolean U char)]) : void ->	
	let pnm! := self.name.module!,
		addns?:boolean := not(ctx.xmlns?[pnm!])
	in (printf("<~I:~I~I>~I</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				(for i in val (
					if known?(i)
					printf("<~I>~I</~I>",
						printBaseType(ctx,i),
						printSimple(ctx,i),
						printBaseType(ctx,i)))),
				printXmlName(pnm!),
				printXmlName(self)),
		if (addns?) ctx.xmlns?[pnm!] := false)]


[printBaseType(ctx:context,x:integer) : void -> printf("claire:integer")]
[printBaseType(ctx:context,x:string) : void -> printf("claire:string")]
[printBaseType(ctx:context,x:float) : void -> printf("claire:float")]
[printBaseType(ctx:context,x:port) : void -> printf("claire:binary")]
[printBaseType(ctx:context,x:boolean) : void -> printf("claire:boolean")]
[printBaseType(ctx:context,x:char) : void -> printf("claire:integer")]

[printXml(ctx:context,self:property, val:set[(integer U string U float U port U boolean U char)]) : void ->	
	let pnm! := self.name.module!,
		addns?:boolean := not(ctx.xmlns?[pnm!])
	in (printf("<~I:~I~I>~I</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx), // (if addns? (ctx.xmlns?[pnm!] := true, printf(" xmlns:~I=~S",printXmlName(pnm!),nsurl!(ctx,pnm!)))),
				(for i in val (
					if known?(i)
					printf("<~I>~I</~I>",
						printBaseType(ctx,i),
						printSimple(ctx,i),
						printBaseType(ctx,i)))),
				printXmlName(pnm!),
				printXmlName(self)),
			
		if (addns?) ctx.xmlns?[pnm!] := false)]


[printNamespaces(ctx:context) : void
-> (if not(ctx.xmlns?[claire])
        (ctx.xmlns?[claire] := true,
         for m in XML_MODULES
            (if not(ctx.xmlns?[m])
                (ctx.xmlns?[m] := true,
                 printf(" xmlns:~I=~S", printXmlName(m), nsurl!(ctx,m))))))]

[printXml(ctx:context,self:property, val:any) : void ->	
	let pnm! := self.name.module!
	 in (if known?(val)
			let addns?:boolean := not(ctx.xmlns?[pnm!]) in (
			printf("<~I:~I~I>~I</~I:~I>",
				printXmlName(pnm!),
				printXmlName(self),
				printNamespaces(ctx),
				printXml(ctx,val),
				printXmlName(pnm!),
				printXmlName(self)),
				if addns? ctx.xmlns?[pnm!] := false))]

[xml!(self:object, p:port) : void -> 
	let ctx := context(),
		old := use_as_output(p)
	in (try (printXml(ctx,self), use_as_output(old))
		catch any (use_as_output(old), close(exception!())))]

[xmlInFile!(path:string, self:any) : void ->
	let f:port := fopen(path, "w")
	in (try (xml!(self,f), fclose(f))
		catch any (fclose(f), close(exception!())))]

[xml!(self:any) : string ->
	let p:port := port!(),
		op:port := use_as_output(p),
		res := (try xml!(self,p)
			   catch any (use_as_output(op), fclose(p), close(exception!())),
			   string!(p))
	in (use_as_output(op),fclose(p), res)]
