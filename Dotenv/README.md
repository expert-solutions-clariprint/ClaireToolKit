# Dotenv

**Dotenv** reads a `.env` file and defines the corresponding environment
variables.

## Supported Syntax

```dotenv
# comment
KEY=value
SPACED = value with spaces
EMPTY=
QUOTED="hello\nworld"
SINGLE='literal value'
export EXPORTED=value
INLINE=value # inline comment
```

- Spaces around `=` are ignored.
- The `export` prefix is accepted.
- Double-quoted values handle `\n`, `\r`, `\t`, `\"`, `\\`, and `\$`.
- Single-quoted values are literal.
- A `#` at the start of a line is a comment; in an unquoted value, a `#`
  preceded by a space introduces an end-of-line comment.
- A key must start with a letter or `_`; subsequent characters may be letters,
  digits, `_`, `.`, or `-`.
- A missing file or an invalid line triggers an explicit error with the file
  name and line number.

## Usage

### Command Line

Load `.env` from the current directory:

```bash
claire -dotenv
```

Load a specific file:

```bash
claire -file-env myfile
```

Multiple files can be loaded successively:

```bash
claire -file-env /etc/project.env -file-env local.env -dotenv
```

### From Code

```claire
(use_module("Dotenv"))
(Dotenv/loadenv())
(Dotenv/loadenv("config/.env"))
```

## Build and Tests

From the module directory:

```sh
claire -os 3 -f tests/test.cl
```

The script verifies the `tests/.env` and `tests/syntax.env` fixtures and error
cases, and returns a nonzero exit code on failure.

## License

Licensed under **Apache License 2.0**. See `LICENSE`.
