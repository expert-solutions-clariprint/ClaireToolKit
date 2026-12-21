
// init file for module ApiServer
// created Tue Jan 27 13:41:40 2026 by claire v3.7.8

(use_module("Wcl"))


Harbor :: module(
	uses = list(Wcl),
	made_of = list("model.cl","server.cl"),
	source = "source",
	version = "v1.0.0")


(load(Harbor))
