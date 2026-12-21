# Jdf

Outils JDF/JMF (formats d'échange pour l'imprimerie) : modèles JDF, serveur JMF
et appels JMF.

## Dépendances

- `Dom3`, `Wcl`.

## API principale

- `Jdf/jmf_server!(port)` : démarre un serveur JMF sur un port CLAIRE.
- `Jdf/jmf_call`, `Jdf/handle_request`, `Jdf/process_request`,
  `Jdf/send_response`, `Jdf/error_response`.
- `Jdf/setup_jdf_doc`, `Jdf/setup_jmf_doc`, `Jdf/setup_response_element`,
  `Jdf/list_jmf_services`.

## Build et tests

```sh
cd Jdf && claire -os 3 -cm
```

Pas de tests dédiés actuellement.
