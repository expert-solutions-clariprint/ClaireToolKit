# Sax

Event-driven SAX XML parser written in pure CLAIRE.

## Requirements

- `Core`.

## API

- `Sax/sax(port, xml_begin_element, xml_end_element)`: parses an XML stream with
  handlers declared through restrictions (`sax_begin`, `sax_end`, `sax_comment`,
  `sax_cdata`, `sax_doctype`, `sax_decl`).
- `Sax/sax_parser`, `Sax/set_handler`, `Sax/close`.
- `Sax/decode_xml_entities`, `Sax/xml_read_upto`, `Sax/parse_one_attr`.
- Default charsets: `Sax/set_default_core_charset`,
  `Sax/set_default_file_charset`.

## Examples

```claire
[my_begin(parser:Sax/sax_parser, data:list[string], tag:string, attrs:table) : list[string] ->
  data :add tag, data]

[my_end(parser:Sax/sax_parser, data:list[string], tag:string, cdata:string) : void ->
  data :add ("/" /+ tag)]

(let p := port!() in
  (fwrite("<root>ok</root>", p), set_index(p, 0),
   printf("~S\n", Sax/sax(p, my_begin, my_end))))
```

## Build and Tests

```sh
./scripts/run-tests.sh Sax
```

The suite covers 24 checks: events, attributes, entities, CDATA, comments,
doctype, handlers, exceptions, and errors.

## Notes

- Historical HTML documentation: `archive/legacy-docs/Sax/Sax.html`.
