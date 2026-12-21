# Regex

Wrapper CLAIRE des expressions régulières POSIX (`<regex.h>`).

## Dépendances

- `Core` et la libc POSIX (`regex.h`).

## API principale

- `Regex/regular_expression!(pattern:string) : regular_expression`.
- `Regex/regexec(re, s:string) : list[string]` : renvoie les correspondances
  (groupe complet puis groupes parenthésés).
- `Regex/matches(s:string, pattern:string) : list[string]` : raccourci
  compilation + exécution.
- Exception `regex_error` et `free!` pour libérer le motif.

## Exemple

```claire
(let groups := Regex/matches("abc123", "[0-9]+") in
  for g in groups printf("~S\n", g))
```

## Build et tests

```sh
cd Regex && claire -os 3 -cm
```

Pas de tests dédiés actuellement.
