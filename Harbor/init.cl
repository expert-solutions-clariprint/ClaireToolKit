// init file for module Harbor

(use_module("Wcl"))
(use_module("Json"))
(use_module("Openssl"))


Harbor :: module(
	uses = list(Wcl, Json, Openssl),
	made_of = list("model.cl", "server.cl"),
	source = "source",
	version = "v1.2.0")

(load(Harbor))
