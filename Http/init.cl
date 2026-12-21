// init file for module Http
// created Wed Aug 31 18:42:04 2005 by claire v3.3.35

(use_module("Zlib"))
(use_module("Openssl"))

Http :: module(
	uses = list(Zlib, Openssl, Serialize),
	made_of = list("port.cl", "http_filter.cl", "form.cl"),
	source = "source",
	version = "v1.2.0")

(load(Http))
