# Soap

Services et clients SOAP/WSDL construits sur `Wcl`, `Xmlo` et `Openssl`.

## Dépendances

- `Wcl`, `Xmlo`, `Openssl`.

## API principale

- Service : `Soap/wsdl!`, `Soap/service_name`, `Soap/set_service_name`,
  `Soap/service_url`, `Soap/handleSoapMessage`, `Soap/makeSoapCall`,
  `Soap/schema!`.
- Sécurité : `Soap/security_context`, `Soap/handleSigned`, signature XML.
- Client : `Soap/makeSoapCall`, parsing des réponses et fautes SOAP
  (`response_parse.cl`, `soap_call.cl`, `soap_scall.cl`).
- Intégration WCL : chargement `*.wsdl` (`claire/load_wcl`).

## Build et tests

```sh
cd Soap && claire -os 3 -cm
```

Pas de tests dédiés actuellement.
