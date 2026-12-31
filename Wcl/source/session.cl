// *********************************************************************
// *   Part 1: session vars                                            *
// *********************************************************************

// @cat Session
// Due to the architecture of client/server application we need a way to
// store server-side temporary datas between two client requests.
// These temporary datas are called session datas and are saved in a server
// side file between requests.
// A client is identified by a session ID that is transmited between the
// server and the client in each request. 
// Wcl comes with two strategies for the ID transmition :
// \ul
// \li In an HTTP cookie by session_cookie().
// \li Directly on the URL by session_url().
// \/ul
// session_cookie() or session_url() would either load an existing session
// or, if none exists at the time of the call, create a new session with a new
// session ID. Using cookie require that the client browser supports and allows
// cookies. URL sessions are smarter since they don't need configuration of the
// client broswer at all.
// Notice that a session should be started before actualy sending data an error would
// be raised othewise.\br
// Once a session is started we may add new entries in the session. Entries are
// identified by a variable name (string) and may hold any object, the register
// register method would insert a new entry in the session, for instance :
// \code
// register("counter", 0)
// \/code
// Once a variable has been registered it comes accessible through the $ table :
// \code
// (assert($["counter"] = 0))
// \/code
// When the executed script ends the session (all registered objects) is automaticaly
// saved in the session file. This operation relies on the serialize facility. 
// Sometimes we need to register an object and also the relations of that object that
// are themself objects (i.e. not primitive or bag), we call that recursive registering
// and we would use rregister. For instance let's consider the following script that
// manage a simple fruit's basket :
// \code
// item <: ephemeral_object(name:string, quantity:integer)
// basket <: ephemeral_object(items:list[item])
//
// (if ($["add_item"] & $["basket"])
// 	$["basket"].items add
// 		item(name = $["name"],
// 			quantity = integer!($["quantity"])))
//
// (session_url()) // starts a session
//
// (if not($["basket"]) // register a new basket
// 	rregister("basket", basket()))
//
// ?>Your basket :
// <table><?
// 	for i in $["basket"].items
// 		( ?><tr><td><?== i.quantity ?> <?== i.name)
// ?></table><?
//
// ?>Add item to your basket :
// <form>
// 	<select name='name'>
// 		<option value='banana'>banana
// 		<option value='orange'>orange
// 	</select>
// 	<input type=text name='quantity'>
// 	<input type=submit name='add_item'>
// </form><?
// \/code
// If we had use a simple register, the items added to the basket would not have been
// inserted in the session whereas the use of rregister tells to recurse the item objects.\br
// Writers lock before loading and keep the lock until request completion.
// session_read_only() loads a snapshot and releases the lock immediately.
// @cat

claire/$SESSION[vname:string] : any := false


session_storage <: ephemeral_object()

[session_save(self:session_storage,session_id:string, data:any) : boolean -> false]
[claire/session_exists?(self:session_storage,session_id:string) : boolean -> false]

session_default_file_storage <: session_storage()

[claire/session_file() : string => getenv("WCL_SESSION_PATH") / getenv("WCL_SESSION_NAME") /+ "-" /+ getenv("WCL_SESSION") /+ ".session"]

[claire/session_exists?(self:session_default_file_storage,session_id:string) : boolean -> isfile?(session_file())]






[claire/session_exists?() : boolean -> isfile?(session_file())]

[claire/session_started?() : boolean -> wcl_handler_instance.session_started?]


[private/session_fallback_id() : string ->
	random!(now() * float!(getpid())),
	(let v := make_string(26),
		pi := string!(getpid()),
		pl := length(pi)
	in (for i in (1 .. pl) v[i] := pi[i],
		let start := pl + 1
		in (for i in (start .. 26) v[i] := char!(integer!('0') + random(10)),
			v)))]

[new_session_id() : string ->
	if (isfile?("/dev/urandom"))
		(let rf := fopen("/dev/urandom", "rb")
		in (let id := (try
							(let bytes := fread(rf, 26)
							in (if (length(bytes) = 26)
									(let v := make_string(26)
									in (for i in (1 .. 26)
											v[i] := char!(48 + (integer!(bytes[i]) mod 10)),
										v))
								else session_fallback_id()))
						catch any
							session_fallback_id())
			in (fclose(rf),
				id)))
	else session_fallback_id()]

[rnew_session_id() : string -> new_session_id()]


[private/require_writable_session() : void ->
    if wcl_handler_instance.session_read_only? error("Read-only WCL session")]

// A separate inode survives deletion of the data file. Closing a data
// descriptor must not drop the process's POSIX lock on the guard file.
[private/acquire_session_lock(readonly?:boolean) : void ->
    let h := wcl_handler_instance,
        path := session_file() /+ ".lock"
    in (if (readonly? & not(isfile?(path))) fclose(fopen(path, "a")),
        let f := (if readonly? fopen(path, "r") else fopen(path, "a"))
        in (try flock(f) catch any (fclose(f), close(exception!())),
            h.session_locked_file := f,
            h.session_locked_path := path,
            h.session_locked? := true))]

[private/load_registered_session() : void ->
    let f := fopen(session_file(), "r"),
        h := wcl_handler_instance
    in (try (let (trees, values) := unserialize(f)
             in (for x in values
                    (h.registered_object :add x[1] as string,
                     $SESSION[x[1]] := x[2], $[x[1]] := x[2]),
                 for x in trees
                    (h.registered_tree_object :add x[1] as string,
                     $SESSION[x[1]] := x[2], $[x[1]] := x[2])))
        catch any (fclose(f), close(exception!())),
        fclose(f))]

[private/session_start(readonly?:boolean) : void ->
    let h := wcl_handler_instance,
        sid := getenv("WCL_SESSION")
    in (if h.session_started?
            (if (h.session_read_only? != readonly?) error("Session mode already selected"))
        else if h.Http/headers_out_sent?
            error("Cannot start a session after HTTP headers")
        else (if (length(sid) != 26 | not(digit?(sid)))
                  setenv("WCL_SESSION=" /+ new_session_id()),
              acquire_session_lock(readonly?),
              try (if session_exists?() load_registered_session(),
                   if not(h.session_url?)
                       let cookie := "Set-Cookie: WCL_SESSION=" /+ getenv("WCL_SESSION") /+
                                     "; Path=" /+ h.cookie_path
                       in (if known?(cookie_date, h)
                               cookie := cookie /+ "; Expires=" /+
                                   strftime("%a, %d %b %Y %H:%M:%S GMT", h.cookie_date),
                           header(cookie /+ "; HttpOnly; SameSite=Lax")))
              catch any (release_session_lock(h), close(exception!())),
              h.session_read_only? := readonly?,
              h.session_started? := true,
              if readonly? release_session_lock(h)))]

[private/session_start() : void -> session_start(false)]
[claire/session_read_only() : void -> session_start(true)]

[session_load(fsession:string) : void ->
	try let f := fopen(fsession, "r")
		in (if islocked?(f)
				//[-100] == Wait for session lock to be released [~A] // fsession,
			flock(f), //<sb> query exclusive access on the file
			try (let (regtreeobj, regobj) := unserialize(f)
				in (for x in regobj
						($[x[1]] := x[2], $SESSION[x[1]] := x[2]),
					for x in regtreeobj
						($[x[1]] := x[2], $SESSION[x[1]] := x[2])))
			catch any
				(//[-100] == Session unserialization [~A] error \n~S // fsession, exception!(),
				wcl_handler_instance.session_started? := false),
			fclose(f))
	catch any wcl_error(wcl_handler_instance, true)]

[claire/session_lock() : void ->
    require_writable_session(),
    if session_started?()
        (if not(wcl_handler_instance.session_locked?) acquire_session_lock(false)
         else if (wcl_handler_instance.session_locked_path != (session_file() /+ ".lock"))
             error("Session path changed while locked"))]

// @doc Session
// session_url() starts a client session. Unlike session-cookie(), session_url()
// transmit the session ID (which identifies the client) on the URL. It is a more
// portable way than session_cookie since it does not require that the client
// allows cookies. If a session with a matching ID already exists then its data
// are loaded in memory.
[claire/session_url() : void ->
	if wcl_handler_instance.session_url? session_start()
	else
		(session_start(),
		wcl_handler_instance.session_url? := true)]


// @doc Session
// session_cookie() starts a session. The ID of the session is transmitted in
// a cookie. The client should support and allow cookies. If a session with a
// matching ID already exists then its data are loaded in memory.
[claire/session_cookie() : void => session_start()]

[session_cookie(pth:string) : void =>
	wcl_handler_instance.cookie_path := pth,
	session_start()]
[session_cookie(nday:integer) : void ->
	wcl_handler_instance.cookie_date := date_add(now(), 'd', nday),
	session_start()]
[session_cookie(pth:string, nday:integer) : void ->
	wcl_handler_instance.cookie_date := date_add(now(), 'd', nday),
	wcl_handler_instance.cookie_path := pth,
	session_start()]
[session_cookie(d:float) : void =>
	wcl_handler_instance.cookie_date := d,
	session_start()]
[session_cookie(pth:string, d:float) : void =>
	wcl_handler_instance.cookie_date := d,
	wcl_handler_instance.cookie_path := pth,
	session_start()]

[session_auto_save(auto_save?:boolean) : void =>
	wcl_handler_instance.session_auto_save? := auto_save?]

//<sb> @doc Session
// session_destroy() destroys an existing session. If the associated file
// contains session data then it is unlinked.
[claire/session_destroy() : void ->
	require_writable_session(),
    if session_started?()
        (session_lock(),
         try (if isfile?(session_file()) unlink(session_file()))
         catch any (release_session_lock(wcl_handler_instance), close(exception!())),
         release_session_lock(wcl_handler_instance)),
	setenv("WCL_SESSION="), //<sb> erase session id
	erase($SESSION),
	wcl_handler_instance.session_started? := false,
	wcl_handler_instance.registered_tree_object := set<string>(),
	wcl_handler_instance.registered_object := set<string>()]


	
//<sb> @doc Session
// session_clean_but(l) removes all datas from a session except those
// specified in l.
[claire/session_clean_but(l:bag) : any ->
	require_writable_session(),
	if not(session_started?()) session_start(),
	for s in list{s in copy(wcl_handler_instance.registered_object)|not(s % l)}
		($[s] := false,
		$SESSION[s] := false,
		wcl_handler_instance.registered_object :delete s),
	for s in list{s in copy(wcl_handler_instance.registered_tree_object)|not(s % l)}
		($[s] := false,
		$SESSION[s] := false,
		wcl_handler_instance.registered_tree_object :delete s)]

//<sb> @doc Session
// session_clean_but(i) removes all datas from a session execpt i.
[claire/session_clean_but(i:string) : any -> session_clean_but(list(i))]

SESSION_SIGTERM?:boolean := false
[session_sigterm_handler() : void -> SESSION_SIGTERM? := true]

[private/write_session() : void ->
    let f := fopen(session_file(), "w")
    in (try serialize(f,
                list{tuple(s,$[s])|s in wcl_handler_instance.registered_object},
                list{tuple(s,$[s])|s in wcl_handler_instance.registered_tree_object})
        catch any (fclose(f), close(exception!())),
        fclose(f))]

// Explicit saves do not end the critical section.
[claire/session_save() : void ->
    require_writable_session(),
    if session_started?()
        (session_lock(),
         let p := signal(SIGTERM, session_sigterm_handler)
         in (try write_session()
             catch any (signal(SIGTERM, p), close(exception!())),
             signal(SIGTERM, p)),
         if SESSION_SIGTERM?
             (SESSION_SIGTERM? := false, raise(SIGTERM)))]

// @doc Session
// register(varname, val) adds a new entry in the current session. After this call
// we have $[varname] = val.
[claire/register(varname:string, val:any) : any -> 
	require_writable_session(),
	if not(wcl_handler_instance.session_started?)
		try error("Missing started session for register(~S, ~S)", varname, val)
		catch any wcl_error(wcl_handler_instance, true),
	when x := some(t in wcl_handler_instance.registered_object|t = varname)
	in //[-100] == Warning: register(~S,~S) overwrite its previous value ~S // varname, val, $[x]
	else wcl_handler_instance.registered_object :add varname,
	$SESSION[varname] := val,
	$[varname] := val,
	val]

// @doc Session
// rregister(varname, val) adds a new entry in the current session. After this call
// we have $[varname] = val. rregister stands for 'recursive register' which means
// that the related objects are also registered (see serialize).
[claire/rregister(varname:string, val:any) : any -> 
	require_writable_session(),
	if not(wcl_handler_instance.session_started?)
		try error("Missing started session for rregister(~S, ~S)", varname, val)
		catch any wcl_error(wcl_handler_instance, true),
	when x := some(t in wcl_handler_instance.registered_tree_object|t = varname)
	in //[-100] == Warning: rregister(~S,~S) overwrite its previous value ~S // varname, val, $[x]
	else wcl_handler_instance.registered_tree_object :add varname,
	$SESSION[varname] := val,
	$[varname] := val,
	val]


// @doc Session
// unregister(self) remove the entry self from the current session.
[claire/unregister(self:string) : void -> 
	require_writable_session(),
	if not(wcl_handler_instance.session_started?)
		try error("Missing started session for unregister(~S)", self)
		catch any wcl_error(wcl_handler_instance, true),
	when x := some(x in wcl_handler_instance.registered_object|x = self)
	in (wcl_handler_instance.registered_object :delete x,
		$SESSION[self] := false,
		$[self] := false)
	else when x := some(x in wcl_handler_instance.registered_tree_object|x = self)
	in (wcl_handler_instance.registered_tree_object :delete x,
		$SESSION[self] := false,
		$[self] := false)
	else //[-100] == Warning: unregister(~S), the variable ~S doesn't exists // self, self
	]


