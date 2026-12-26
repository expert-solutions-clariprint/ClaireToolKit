# Soap

SOAP/WSDL services and clients built on `Wcl`, `Xmlo`, and `Openssl`.

## Requirements

- `Wcl`, `Xmlo`, `Openssl`.

## API

- Service: `Soap/wsdl!`, `Soap/service_name`, `Soap/set_service_name`,
  `Soap/service_url`, `Soap/handleSoapMessage`, `Soap/makeSoapCall`,
  `Soap/schema!`.
- Security: `Soap/security_context`, `Soap/handleSigned`, XML signatures.
- Client: `Soap/makeSoapCall`, SOAP response and fault parsing
  (`response_parse.cl`, `soap_call.cl`, `soap_scall.cl`).
- WCL integration: loading `*.wsdl` (`claire/load_wcl`).

## Build and Tests

```sh
cd Soap && claire -os 3 -cm
```

There are currently no dedicated tests.
