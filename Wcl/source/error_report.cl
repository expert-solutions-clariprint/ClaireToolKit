// *********************************************************************
// *   Part 7: reporting of errors                                     *
// *********************************************************************

//<sb> prints a link to an editable source file.
// one may define a WCL_EDITOR environment variable
// that should contain a shell command function of
// variables $(FILE) and $(LINE)
// for instance, (Mac OS X / TextWrangler.app):
//		edit +$(LINE) '$(FILE)'
[print_location(self:port, html?:boolean) : void ->
	(if (html? & isenv?("WCL_EDITOR"))
		let (f, l) := Core/get_location(self)
		in printf("<a href='claire://source-edit?file=~A&line=~S&editor=~A'>",
					url_encode(pwd() / last(explode(f, *fs*))),
					l,
					url_encode(getenv("WCL_EDITOR"))),
	Core/print_source_location(self),
	if (html? & isenv?("WCL_EDITOR"))
		princ("</a>"))]


[report_error(self:wcl_handler, last_exception:exception) : void ->
	let p := use_as_output(self.report),
		c := (printf("<a name='error~S~S'>", getpid(), self.script_error_count),
				color(2))
	in (if (last_exception % wcl_breakpoint)
			printf("``RED============== Breakpoint ~S ==============",
						last_exception.data)
		else printf("``RED============== Error ~S ==============",
						self.script_error_count),
		color(0),
		printf("</a><br>\n"),
		if self.file_stack
			printf("stop reading at ~I<br>\n", print_location(last(self.file_stack), true)),
		color(2),
		printf("~S", last_exception),
		color(c),
		use_as_output(p))]


// *********************************************************************
// *   Part 8: report dump                                             *
// *********************************************************************


//<sb> defines the javascript function used to show the
// content of an object in a popup window
[dump_javascripts() : void ->
?><!--

    -------------------------------------------------------------------
    -                    Debugger javascript tools                    -
    -------------------------------------------------------------------

--><script>
function pop_info(txt, id) {
	win = window.open('', id, 'menubar=0,width=300px,height=400px,resizable=yes');
	win.document.write(txt);
	win.document.close();
	win.focus();
}
function changeMode(obj) {
	obj.style.display = (obj.style.display != 'none') ? 'none' : 'table-row';
}
</script>
<? ]

//<sb> make a basic html completion - attempt to
// reach a toplevel html element by adding closing
// elements, it also ensure that a pending attribute
// is closed
[complete_html() : void ->
?>>'>"></script></textarea></input>
</p></li></ul></table>
</li></ul></table>
<!--





*******************************************************************************
*                     Report attached by the Wcl debugger                     *
*******************************************************************************


-->
<div <? ?>>
<? ]


[debug_style(scope:{"jump to error"}) : void ->
	printf("style='font-size: 10pt;
	font-family: Monaco, Courier, fixed;
	text-align: left;
	vertical-align: center;
	border: none;
	background-color: none;
	color: red;'")]

[debug_style(scope:{"error intro"}) : void ->
	printf("style='font-size: 14pt;
	font-family: Monaco, Courier, fixed;
	font-weight: bold;
	text-align: left;
	vertical-align: center;
	border: none;
	background-color: none;
	color: red;'")]


[private/sensitive_env_name?(env_name:string) : boolean ->
	let n := upper(env_name)
	in (find(n, "PASS") > 0 | find(n, "SECRET") > 0 | find(n, "TOKEN") > 0 |
		find(n, "COOKIE") > 0 | find(n, "SESSION") > 0 | find(n, "AUTH") > 0 |
		find(n, "API_KEY") > 0 | find(n, "PRIVATE") > 0 | find(n, "CREDENTIAL") > 0)]

//<sb> in debug we also have an environment dump (sensitive values are redacted)
[dump_environment(self:wcl_handler) : void ->
	?><!--

    -------------------------------------------------------------------
    -                        Environment dump                         -
    -------------------------------------------------------------------

--><table class=WCL_DEBUG bgcolor="CCCCFF" cellspacing=0 cellpadding=2>
		<tr style="cursor: pointer;" onclick="javascript: changeMode(document.getElementById('env<?= self.pid_path ?>'));">
			<td>&nbsp;&nbsp;<b>+</b> <b>Environment</b>
		<tr id="env<?= self.pid_path ?>" name="env<?= self.pid_path ?>" style="display: none;">
			<td style="border-style: solid;border-color: black;border-width: 1px"> 
				<table cellspacing=0 cellpadding=2><?
					for i in (1 .. maxenv())
						let e := environ(i),
							pos= := find(e, "="),
							env_name := substring(e, 1, pos= - 1),
							env_val := (if (pos= < length(e)) substring(e, pos= + 1, length(e)) else "")
						in ( ?><tr><td><?== env_name
								?><td><? if (length(env_val) = 0)
											( ?><font color=red>empty</font><? )
										else if (sensitive_env_name?(env_name))
											( ?><i>********</i><? )
										else ( ?><?== env_val ?><? ))
				?></table>
	</table><? ]


//<sb> and a dump of $ family table (form vars)
[dump_$(self:wcl_handler) : void ->
	?><!--

    -------------------------------------------------------------------
    -                              $ dump                             -
    -------------------------------------------------------------------

--><table class=WCL_DEBUG bgcolor="CCFFCC" cellspacing=0 cellpadding=2>
		<tr style="cursor: pointer;" onclick="javascript: changeMode(document.getElementById('dollar<?= self.pid_path ?>'));">
			<td align=left>&nbsp;&nbsp;<b>+</b> <b>$ table</b>
		<tr id="dollar<?= self.pid_path ?>" name="dollar<?= self.pid_path ?>" style="display: none;">
			<td style="border-style: solid;border-color: black;border-width: 1px">
				<table cellspacing=0 cellpadding=1>
					<tr><?
					for i in (1 .. length($.mClaire/graph))
						(if (i mod 2 = 1 & known?($.mClaire/graph[i]))
							let v := $.mClaire/graph[i],
								val := $.mClaire/graph[i + 1]
							in ( ?><tr><td><font color=green><?== v
									?></font><td><? val_link(val)))
				?></table>
		<tr style="cursor: pointer;" onclick="javascript: changeMode(document.getElementById('dollar_keys<?= self.pid_path ?>'));">
			<td align=left>&nbsp;&nbsp;<b>+</b> <b>$keys table</b>
		<tr id="dollar_keys<?= self.pid_path ?>" name="dollar_keys<?= self.pid_path ?>" style="display: none;">
			<td style="border-style: solid;border-color: black;border-width: 1px">
				<table cellspacing=0 cellpadding=1>
					<tr><?
					for i in (1 .. length($keys.mClaire/graph))
						(if (i mod 2 = 1 & known?($keys.mClaire/graph[i]))
							let v := $keys.mClaire/graph[i],
								val := $keys.mClaire/graph[i + 1]
							in ( ?><tr><td><font color=green><?== v
									?></font><td><? val_link(val)))
				?></table>
		<tr style="cursor: pointer;" onclick="javascript: changeMode(document.getElementById('dollar_values<?= self.pid_path ?>'));">
			<td align=left>&nbsp;&nbsp;<b>+</b> <b>$values table</b>
		<tr id="dollar_values<?= self.pid_path ?>" name="dollar_values<?= self.pid_path ?>" style="display: none;">
			<td style="border-style: solid;border-color: black;border-width: 1px">
				<table cellspacing=0 cellpadding=1>
					<tr><?
					for i in (1 .. length($value.mClaire/graph))
						(if (i mod 2 = 1 & known?($value.mClaire/graph[i]))
							let v := $value.mClaire/graph[i],
								val := $value.mClaire/graph[i + 1]
							in ( ?><tr><td><font color=green><?== v
									?></font><td><? val_link(val)))
				?></table>
	</table><? ]
	
		
//<sb> print back the report to the end of the HTML
// page


[new_parent_report(self:wcl_handler) : void ->
	let b := blob!()
	in (self.reports :add wcl_parent_report_item(report = b),
		self.report := report_indenter!(b))]

[add_child_report(self:wcl_handler, sock:socket) : void ->
	self.reports :add wcl_child_report_item(child_socket = sock),
	new_parent_report(self)]


[parent_and_children_ok?(self:wcl_handler) : boolean ->
	if not(isenv?("WCL_DEBUG"))
		self.script_error_count = 0
	else
		(for c in self.reports
			case c
				(wcl_child_report_item
					(if unknown?(childok?, c)
						c.childok? := (getc(c.child_socket) != 'E'))),
		self.script_error_count = 0 &
			forall(r in self.reports |
						(case r (wcl_child_report_item r.childok?, any true))))]


[dump_reports(self:wcl_handler) : void ->
	dump_environment(self),
	dump_$(self),
	?><!--

    -------------------------------------------------------------------
    -                           Report dump                           -
    -------------------------------------------------------------------

--><?
	for r in self.reports
		case r
			(wcl_child_report_item
				(if not(r.childok?)
					( ?><table>
						<tr><td><?
							for i in (1 .. Core/current_frame.Core/num)
								fwrite("&nbsp;", cout())
						?><td><?
							freadwrite(r.child_socket, cout()),
					?></table><? ),
				fclose(r.child_socket)),
			wcl_parent_report_item
				(freadwrite(r.report, cout()),
				fclose(r.report))),
	shrink(self.reports, 0),
	put(report, self, unknown)]


[dump_parent_report(self:wcl_handler) : void ->
	use_as_output(self),
	complete_html(),
	dump_javascripts()
	?><hr><hr>
	<table bgcolor="white" cellspacing=0 cellpadding=0>
		<tr><td><p <? debug_style("error intro") ?>>
						The script issued
							<?= self.script_error_count ?>
									unhandled exception(s) :&nbsp;&nbsp;</p>
			<tr>
				<td><? 
					dump_reports(self)
			?></table>
	</table><? ]


[dump_soap_report(self:wcl_handler) : void ->
	?><table bgcolor="#CCCCCC" cellspacing=0 cellpadding=0>
		<tr style="cursor: pointer;" onclick="javascript: changeMode(document.getElementById('script<?= self.pid_path ?>'));">
			<td><p <? debug_style("error intro") ?>>
				&nbsp;&nbsp;+ The SOAP server-side script issued
					<?= self.script_error_count ?> 
						unhandled exception(s) :&nbsp;&nbsp;</p>
			<tr id="script<?= self.pid_path ?>" name="script<?= self.pid_path ?>" style="display: none;">
				<td><? 
					dump_reports(self)
			?></table><? ]

[dump_child_report(self:wcl_handler) : void ->
	let p := use_as_output(self.parent_socket)
	in ( ?>E<table bgcolor="#CCCC99" cellspacing=0 cellpadding=0>
			<tr style="cursor: pointer;" onclick="javascript: changeMode(document.getElementById('script<?= self.pid_path ?>'));">
				<td><p <? debug_style("error intro") ?>>
					&nbsp;&nbsp;+ The <? (if self.soap_request?
								?>SOAP server-side<? ) ?>
						child script <?= self.pid_path ?> issued
							<?= self.script_error_count ?>
								unhandled exception(s) :&nbsp;&nbsp;</p>
			<tr id="script<?= self.pid_path ?>" name="script<?= self.pid_path ?>" style="display: none;">
				<td><?
					dump_reports(self)
			?></table><?
		fclose(self.parent_socket),
		use_as_output(p))]



[dump_report(self:wcl_handler) : void ->
	if isenv?("WCL_DEBUG")
		let ok? := parent_and_children_ok?(self)
		in (if self.child?
				(if ok?
					(putc('N', self.parent_socket),
					fclose(self.parent_socket))
				else dump_child_report(self))
			else if not(ok?)
				(if self.soap_request? dump_soap_report(self)
				else dump_parent_report(self)))]

