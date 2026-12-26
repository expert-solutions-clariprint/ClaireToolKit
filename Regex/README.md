# Regex

CLAIRE wrapper for POSIX regular expressions (`<regex.h>`).

## Requirements

- `Core` and the POSIX libc (`regex.h`).

## API

- `Regex/regular_expression!(pattern:string) : regular_expression`.
- `Regex/regexec(re, s:string) : list[string]`: returns the matches (full match,
  then parenthesized groups).
- `Regex/matches(s:string, pattern:string) : list[string]`: shortcut for
  compilation and execution.
- The `regex_error` exception and `free!` to release the pattern.

## Examples

```claire
(let groups := Regex/matches("abc123", "[0-9]+") in
  for g in groups printf("~S\n", g))
```

## Build and Tests

```sh
cd Regex && claire -os 3 -cm
```

There are currently no dedicated tests.
