# Mail

Création, sérialisation MIME, lecture de messages et envoi SMTP.

## Dépendances

- `Http`.

## API principale

- `Mail/email!`, `Mail/email!(from, to)`, `Mail/email!(from, tos)`.
- `Mail/print_in_email`, `print_in_multipart`, `print_in_related`,
  `print_in_alternative`, `end_of_part`, `add_attachment`.
- `Mail/set_subject`, `get_subject`, `get_from`, `get_to`, `get_cc`.
- `Mail/print_email(e, escapedot?)` : sérialisation complète avec dot-stuffing
  pour SMTP.
- `Mail/smtp_send(e, server, ...)` : envoi SMTP (AUTH PLAIN et port personnalisé
  disponibles ; pas de STARTTLS actuellement).

## Exemple

```claire
(let e := Mail/email!("from@example.com", "to@example.com") in
  (Mail/set_subject(e, "Bonjour"),
   Mail/print_in_email(e, "text/plain", "7bit"),
   fwrite("Contenu du message", cout()),
   Mail/end_of_part(e),
   Mail/print_email(e, false)))
```

## Build et tests

```sh
./scripts/run-tests.sh Mail
```

La suite couvre 16 checks : en-têtes, destinataires multiples, dot-stuffing,
pièces jointes, dates, parsing MIME et erreurs.
