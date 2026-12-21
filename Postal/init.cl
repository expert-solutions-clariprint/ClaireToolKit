
// init file for module Postal
// created Wed Aug 31 20:18:17 2005 by claire v3.3.35

(use_module("Sax"))
(use_module("WclSite"))

Postal :: module(
	uses = list(Core,Sax,WclSite),
	made_of = list("iso_3166.cl",
					"webform.cl",
					"dbupdate.cl",
					"model.cl"),
	source = "source",
	version = "v1.0.0")


(load(Postal))
