# Mail

Message creation, MIME serialization, message reading, and sending via SMTP.

## Requirements

- `Http`.

## API

- `Mail/email!`, `Mail/email!(from, to)`, `Mail/email!(from, tos)`.
- `Mail/print_in_email`, `print_in_multipart`, `print_in_related`,
  `print_in_alternative`, `end_of_part`, `add_attachment`.
- `Mail/set_subject`, `get_subject`, `get_from`, `get_to`, `get_cc`.
- `Mail/print_email(e, escapedot?)`: complete serialization with dot-stuffing
  for SMTP.
- `Mail/smtp_send(e, server, ...)`: sends via SMTP (AUTH PLAIN and custom ports
  are supported; STARTTLS is not currently supported).

## Examples

```claire
(let e := Mail/email!("from@example.com", "to@example.com") in
  (Mail/set_subject(e, "Hello"),
   Mail/print_in_email(e, "text/plain", "7bit"),
   fwrite("Message content", cout()),
   Mail/end_of_part(e),
   Mail/print_email(e, false)))
```

## Build and Tests

```sh
./scripts/run-tests.sh Mail
```

The test suite covers 16 checks: headers, multiple recipients, dot-stuffing,
attachments, dates, MIME parsing, and errors.
