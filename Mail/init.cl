// init file for module Mail

(use_module("Http"))

Mail :: module(
	version = "v2.1.0",
	uses = list(Http),
	made_of = list("model2.cl", "mime.cl"),
	source = "source")

(load(Mail))
