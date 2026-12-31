// init file for module Casper
// created Wed Oct  1 14:04:32 2003 by claire v3.3.29

(use_module("Wcl"))

Casper :: module(
	uses = list(Wcl, FastCgi),
	made_of = list("main.cl", "<pwd.h>", "<time.h>"),
	source = "source",
	version = "v1.1.0")

(load(Casper))
