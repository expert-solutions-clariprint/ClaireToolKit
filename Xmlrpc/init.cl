
// init file for module Xmlrpc
// created Wed Mar 24 14:59:40 2010 by claire v3.5.0

(use_module("Dom3"))
(use_module("Http"))

Xmlrpc :: module(
	uses = list(Core,Dom3,Http),
	made_of = list("model.cl"),
	source = "source",
	version = "v1.0.0")


(load(Xmlrpc))
