# Sax

Parseur XML SAX événementiel en CLAIRE pur.

## Dépendances

- `Core`.

## API principale

- `Sax/sax(port, xml_begin_element, xml_end_element)` : parse un flux XML avec
  des handlers déclarés par restrictions (`sax_begin`, `sax_end`, `sax_comment`,
  `sax_cdata`, `sax_doctype`, `sax_decl`).
- `Sax/sax_parser`, `Sax/set_handler`, `Sax/close`.
- `Sax/decode_xml_entities`, `Sax/xml_read_upto`, `Sax/parse_one_attr`.
- Charsets par défaut : `Sax/set_default_core_charset`,
  `Sax/set_default_file_charset`.

## Exemple

```claire
[my_begin(parser:Sax/sax_parser, data:list[string], tag:string, attrs:table) : list[string] ->
  data :add tag, data]

[my_end(parser:Sax/sax_parser, data:list[string], tag:string, cdata:string) : void ->
  data :add ("/" /+ tag)]

(let p := port!() in
  (fwrite("<root>ok</root>", p), set_index(p, 0),
   printf("~S\n", Sax/sax(p, my_begin, my_end))))
```

## Build et tests

```sh
./scripts/run-tests.sh Sax
```

La suite couvre 24 checks : événements, attributs, entités, CDATA, commentaires,
doctype, handlers, exceptions et erreurs.

Documentation HTML historique : `archive/legacy-docs/Sax/Sax.html`.
