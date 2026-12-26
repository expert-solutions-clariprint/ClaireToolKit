// init file for module Wcl
// created Sun Oct  2 13:06:36 2005 by claire v3.3.35

(use_module("Sys"))
(use_module("Http"))

Wcl :: module(
	uses = list(Sys, Http, Reader),
	made_of = list("cgi.cl", "trace.cl", "error.cl", "error_report.cl", "session.cl"),
	source = "source",
	version = "v1.1.0")

(load(Wcl))
