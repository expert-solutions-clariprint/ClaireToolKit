/**
 * Copyright (c) 2025, expert-solutions sarl
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without modification,
 * are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice, this
 * list of conditions and the following disclaimer.
 *
 * 2. Redistributions in binary form must reproduce the above copyright notice,
 * this list of conditions and the following disclaimer in the documentation and/or
 * other materials provided with the distribution.
 *
 * 3. Neither the name of the copyright holder nor the names of its contributors
 * may be used to endorse or promote products derived from this software without
 * specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
 * ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
 * WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
 */


redis_client <: ephemeral_object(
		iosock:port,
		tcp_port:integer = 6379,
		tcp_host:string = "localhost")

// @doc 
// connect a redis server
[connect(self:redis_client) : boolean
->	self.iosock := client!(self.tcp_host, self.tcp_port),
	true]

// @doc
// disconnect a redis server
[disconnect(self:redis_client) : boolean
->	if known?(iosock,self)
		(close(self.iosock),
		erase(iosock,self)),
	true]

// @doc
// use single instance most common usage 
DEFAULT_SERVER:redis_client := unknown

// @doc
// connect to the default redis server
[connect() : boolean ->
	let c := redis_client() in
	(if (isenv?("REDIS_SERVER_HOST")) c.tcp_host := getenv("REDIS_SERVER_HOST"),
	if (isenv?("REDIS_SERVER_PORT")) c.tcp_port := integer!(getenv("REDIS_SERVER_PORT")),
	if not(connect(c))
		false
	else (DEFAULT_SERVER := c,
		if (isenv?("REDIS_SERVER_LOGIN") & isenv?("REDIS_SERVER_PASSWORD"))
			(auth(getenv("REDIS_SERVER_LOGIN"), getenv("REDIS_SERVER_PASSWORD")) = "OK")
		else true))]

// @doc
// disconnect from the default redis server
[disconnect() : boolean ->
	if unknown?(DEFAULT_SERVER)
		true
	else (let ok? := disconnect(DEFAULT_SERVER) in (DEFAULT_SERVER := unknown, ok?))]


// @doc API
// print a string with redis escaping rules (for debug purpose)
[print_redis(self:string) : void
-> for i in (1 .. length(self))
	let ch := self[i]
	in (case ch 
		({'"'} (fwrite("\\\"", cout())),
		{'\r'} (fwrite("\\r", cout()), 
				none),
		{'\n'} (fwrite("\\n", cout()),
				none),
		any (putc(ch, cout()))))]


// @doc API
// print a string with redis escaping rules (for debug purpose)
redis_string_filter <: filter()

// @doc API
// a filter to print a string with redis escaping rules (for debug purpose)
redis_write(self:redis_client, p:port) : void ->
	(while (not(eof_port?(p)))
		let ch := getc(p)
		in case ch
			({'"'} fwrite("\\\"", self.iosock),
			{'\r'} (fwrite("\\r", self.iosock), 
				none),
			{'\n'} (fwrite("\\n", self.iosock),
				none),
			any (putc(ch, self.iosock))))

// @doc API
// a filter to print a string with redis escaping rules (for debug purpose)
[strdecode(encoding:string,val:string) : string -> val]

(open(strdecode))

// @doc 
// parse a reply from the redis server
[private/parse_collection(self:redis_client, len:integer) : any ->
	if (len < 0)
		unknown
	else
		let res := list<any>()
		in (while (len > 0)
				(res :add parse(self),
				len :- 1),
			res)]

[private/parse_map(self:redis_client, len:integer) : any ->
	if (len < 0)
		unknown
	else
		let res := list<any>()
		in (while (len > 0)
				(res :add tuple(parse(self), parse(self)),
				len :- 1),
			res)]

// @doc
// parse a reply from the redis server (RESP2 and common RESP3 types)
[parse(self:redis_client) : any
-> if (eof?(self.iosock))
		unknown
	else
		let ctr := getc(self.iosock)
		in (case (ctr) (
			{'+'} freadline(self.iosock),
			{'_'} (freadline(self.iosock), unknown),
			{'#'} (freadline(self.iosock) = "t"),
			{',','('} float!(freadline(self.iosock)),
			{'-'} (let x := freadline(self.iosock) in error("Redis error: ~A", x)),
			{'$'} (let len := integer!(freadline(self.iosock)) in
					(if (len < 0)
						unknown
					 else let str := (if (len > 0) fread(self.iosock, len) else "")
					 in (fread(self.iosock, 2), str))),
			{'='} (let len := integer!(freadline(self.iosock)) in
					(if (len < 0)
						unknown
					 else let str := (if (len > 0) fread(self.iosock, len) else "")
					 in (fread(self.iosock, 2),
						if (len >= 4 & substring(str, 1, 4) = "txt:")
							substring(str, 5, length(str))
						else str))),
			{':'} integer!(freadline(self.iosock)),
			{'~','>'} parse_collection(self, integer!(freadline(self.iosock))),
			{'*'} parse_collection(self, integer!(freadline(self.iosock))),
			{'%'} parse_map(self, integer!(freadline(self.iosock))),
			{'`'} freadline(self.iosock),
			any unknown))]

// @doc
// send a command
[query(self:redis_client,cmd:string) : any
-> let oldp := use_as_output(self.iosock),
		parts := list{ p in explode(trim(cmd), " ") | length(p) > 0 }
	in (resp(parts),
		use_as_output(oldp),
		parse(self))]

// @doc
// send a command to default server
[query(cmd:string) : any -> query(DEFAULT_SERVER,cmd)]


// @doc
// get a value from the redis server
[get(self:redis_client,key:string) : any
->	let oldp := use_as_output(self.iosock)
	in (resp(list("GET", key)),
		use_as_output(oldp),
		parse(self))]

// @doc
// get a value from the default redis server
[get(key:string) : any -> get(DEFAULT_SERVER,key)]



// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:(string U port), time:integer) : any
->	//[2] retain @ string U port,
	let oldp := use_as_output(self.iosock)
	in (resp(list("SET", key, val, "EX", string!(time))), // printf("SET ~A ~S EX ~A\r\n", key, val, time),
		use_as_output(oldp),
		parse(self))]

// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:(float U integer ), time:integer) : any
->	//[2] retain @ float U integer,
	let oldp := use_as_output(self.iosock)
	in (resp(list("SET",key, string!(val), "EX",string!(time))), // printf("SET ~A ~S EX ~A\r\n", key, val, time),
		use_as_output(oldp),
		parse(self))]


// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:boolean, time:integer) : any
-> let oldp := use_as_output(self.iosock)
	in (resp(list("SET",key, (if val "true" else "false"), "EX",string!(time))), // printf("SET ~A ~S EX ~A\r\n", key, val, time),
		use_as_output(oldp),
		parse(self))]

[resp(arr:bag) : void
->	printf("*~A\r\n", length(arr)),
	for i in arr resp(i)]

[resp(val:string) : void
->	printf("$~A\r\n", length(val)),
	princ(val),
	princ("\r\n")]

[resp(val:port) : void
->	printf("$~A\r\n", length(val)),
	freadwrite(val, cout(), length(val)),
	princ("\r\n")]

[resp(val:integer) : void -> resp(string!(val))]

[resp(val:float) : void -> resp(string!(val))]

[resp(val:boolean) : void -> resp((if val "true" else "false"))]


// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:(float U integer)) : any
->	let oldp := use_as_output(self.iosock)
	in (resp(list("SET",key, string!(val))), // printf("SET ~A ~S\r\n", key, val),
		use_as_output(oldp),
		parse(self))]
// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:(boolean)) : any
-> let oldp := use_as_output(self.iosock)
	in (resp(list("SET",key, (if val "true" else "false"))), // printf("SET ~A ~S\r\n", key, val),
		// printf("SET ~A ~S\r\n", key, val),
		use_as_output(oldp),
		parse(self))]


// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:string) : any
-> let oldp := use_as_output(self.iosock)
	in (
		resp(list("SET", key, val)),
		use_as_output(oldp),
		parse(self))]

// @doc
// set a value on the redis server
[retain(key:string, val:(string U float U integer U boolean U port )) : any 
-> retain(DEFAULT_SERVER, key, val)]

// @doc
// set a value on the redis server
[retain(key:string, val:(string U float U integer U boolean U port), time:integer) : any
-> retain(DEFAULT_SERVER, key, val, time)]

// @doc
// set a value on the redis server
[retain(self:redis_client, key:string, val:port) : any
-> let oldp := use_as_output(self.iosock)
	in (resp(list("SET", key, val)),
		use_as_output(oldp),
		parse(self))]


// @doc
// delete a value from the redis server
[forgot(self:redis_client, key:string) : any
-> let oldp := use_as_output(self.iosock)
	in (resp(list("DEL", key)),
		use_as_output(oldp),
		parse(self))]

// @doc
// delete a value from the default redis server
[forgot(key:string) : any
-> forgot(DEFAULT_SERVER, key)]


// @doc
// delete multiple values from the redis server
[forgot(self:redis_client, keys:list[string]) : any
-> let oldp := use_as_output(self.iosock),
		args := list<string>("DEL")
	in (for k in keys args :add k,
		resp(args),
		use_as_output(oldp),
		parse(self))]

// @doc
// delete multiple values from the default redis server
[forgot(keys:list[string]) : any
-> forgot(DEFAULT_SERVER, keys)]


// @doc
// authenticate to the redis server
[auth(self:redis_client, login:string,pass:string) : any
-> let oldp := use_as_output(self.iosock)
	in (resp(list("AUTH", login, pass)),
		use_as_output(oldp),
		parse(self))]

// @doc
// authenticate to the default redis server
[auth(login:string,pass:string) : any -> auth(DEFAULT_SERVER,login,pass)]

// @doc
// a simple lock implementation using redis SET command with NX and EX options
LOCK_TIMEOUT_S:integer :=  60
LOCK_WAIT_MS:integer := 30000
LOCK_RETRY_MS:integer := 100

// @doc
// a simple lock implementation using redis SET command with NX and EX options
[lock(self:redis_client, key:string) : boolean
-> let oldp := use_as_output(self.iosock)
	in (resp(list("SET", key, string!(getpid()), "NX", "EX", string!(LOCK_TIMEOUT_S))),
		use_as_output(oldp),
		parse(self) = "OK")]

// @doc
// atomic unlock: only deletes the key if it still holds our process token
[unlock(self:redis_client, key:string) : boolean
-> let oldp := use_as_output(self.iosock),
		script := "if redis.call('get', KEYS[1]) == ARGV[1] then return redis.call('del', KEYS[1]) else return 0 end"
	in (resp(list("EVAL", script, "1", key, string!(getpid()))),
		use_as_output(oldp),
		parse(self) = 1)]

// @doc
// a simple lock implementation using redis SET command with NX and EX options
[lock(key:string) : boolean -> lock(DEFAULT_SERVER, key)]


// @doc
// a simple lock implementation using redis SET command with NX and EX options
[unlock(key:string) : boolean -> unlock(DEFAULT_SERVER, key)]

// @doc
// a simple lock implementation
[lock!(self:redis_client, key:string, retry_ms:integer) : boolean
->	let deadline := now() + (float!(LOCK_WAIT_MS) / 1000.0)
	in (while not(lock(self,key))
			(if (now() > deadline)
				error("Redis: timeout acquiring lock ~A", key),
			sleep(retry_ms)),
		true)]

// @doc
// a simple lock implementation
[lock!(self:redis_client, key:string) : boolean -> lock!(self, key, LOCK_RETRY_MS)]

// @doc
// a simple lock implementation
[lock!(key:string) : boolean -> lock!(DEFAULT_SERVER, key, LOCK_RETRY_MS)]

// @doc
// a simple lock implementation
[lock!(key:string,retry_ms:integer) : boolean -> lock!(DEFAULT_SERVER, key, retry_ms)]



// @doc
// command line options usage to connect to a redis server
[option_usage(opt:{"-redis", "-redis-connect"}) : tuple(string, string, string) ->
	tuple("Redis client",
			"{-redis | -redis-connect <host:port>}",
			"Start a redis client on the specified host and port.")]



// @doc
// command line options to connect to a redis server with custom host and port
[option_respond(opt:{"-redis-connect"}, l:list[string]) : void
->	if not(l) invalid_option_argument(),
	let f := l[1],
		parts := explode(f, ":")
	in (if (length(parts) != 2) invalid_option_argument(),
		l << 1,
		setenv("REDIS_SERVER_HOST=" /+ parts[1]),
		setenv("REDIS_SERVER_PORT=" /+ parts[2]),
		connect())]


// @doc
// command line options to connect to a redis server with default host and port
// use env variables REDIS_SERVER_HOST and REDIS_SERVER_PORT to specify custom host and port
[option_respond(opt:{"-redis"}, l:list[string]) : void
-> connect()]


// @doc
// command line options usage to set redis authentication
[option_usage(opt:{"-redis-auth <login> <password>"}) : tuple(string, string, string) ->
	tuple("Redis client",
			"{-redis-auth <login:> <password>}",
			"Start a redis authentication with login and password. (require -redis or -redis-connect berfore)")]

[option_respond(opt:{"-redis-auth"}, l:list[string]) : void
-> if (length(l) < 2) invalid_option_argument(),
   let login := l[1],
       password := l[2]
   in (auth(login, password),
   		l << 2)]