

// respond to GET /request/show
[api(req:Http/http_handler,
        http_method:{"get"},
        action:{"request"},
        action2:{"show"}) : void
-> //[0] Request URL: ~S // req,

   for h in req.Http/headers_in printf("Header: ~S\n", h)
    ]

[api(req:Http/http_handler, http_method:{"get"}, path:{"tong"}) : void
-> printf("tang\n")]

[Harbor/api(req:Http/http_handler, http_method:string, path:{"cha"}) : void
-> printf("cha")]

(setAuthMode("allow-all"))
(printf("loading base_api.cl\n"))