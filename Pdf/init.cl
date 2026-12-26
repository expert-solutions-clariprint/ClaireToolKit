
// init file for module Pdf
// created Fri Apr 16 13:53:40 2004 by claire v3.3.33


(use_module("Zlib"))

Pdf :: module(
	uses = list(Core, Serialize, Language, Zlib),
	made_of = list("<math.h>",
					"model.cl",
					"tool.cl",
					"font.cl",
					"css.cl",
					"html.cl",
					"html_layout.cl",
					"html_flow.cl",
					"png.cl", 
					"reader.cl",
					"writer.cl",
					"api.cl"),
	source = "source",
	version = "v1.1.0")


(load(Pdf))
