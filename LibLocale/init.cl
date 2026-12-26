// init file for module LibLocale
// created Tue May 31 18:43:34 2005 by claire v3.3.35

(use_module("Sax"))

LibLocale :: module(
	uses = list(Core, Language, Sax),
	made_of = list("model.cl", "persistence.cl", "locks.h", "locks.cpp"),
	source = "source",
	version = "v1.1.0")

(load(LibLocale))
