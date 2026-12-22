// init file for module Harbor

(use_module("Wcl"))
(use_module("Json"))


Harbor :: module(
	uses = list(Wcl, Json),
	made_of = list("model.cl", "server.cl"),
	source = "source",
	version = "v1.1.0")

(load(Harbor))
