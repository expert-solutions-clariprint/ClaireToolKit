
// init file for module WebLocale
// created Tue Oct 18 10:09:55 2005 by claire v3.3.36
(use_module("LibLocale"))
(use_module("WclSite"))



WebLocale :: module(
	part_of =  LibLocale,
	uses = list(Core,LibLocale,WclSite),
	made_of = list("model.cl"),
	source = "source",
	version = "v1.0.0")


(load(WebLocale))
