# Jdf

JDF/JMF tools (exchange formats for the printing industry): JDF templates, a
JMF server, and JMF calls.

## Requirements

- `Dom3`, `Wcl`.

## API

- `Jdf/jmf_server!(port)`: starts a JMF server on a CLAIRE port.
- `Jdf/jmf_call`, `Jdf/handle_request`, `Jdf/process_request`,
  `Jdf/send_response`, `Jdf/error_response`.
- `Jdf/setup_jdf_doc`, `Jdf/setup_jmf_doc`, `Jdf/setup_response_element`,
  `Jdf/list_jmf_services`.

## Build and Tests

```sh
cd Jdf && claire -os 3 -cm
```

There are currently no dedicated tests.
