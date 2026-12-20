# Md5

`Md5` fournit des fonctions de hachage MD5 pour les chaînes et les fichiers.

> **Avertissement sécurité** : MD5 est cryptographiquement cassé et ne doit
> pas être utilisé pour des mots de passe, signatures ou intégrité de données
> sensibles. Le module est conservé pour compatibilité et sommes de contrôle.

## API

```claire
Md5/md5(s:string) : string            // empreinte hexadécimale (32 caractères)
Md5/md5_digest(s:string) : string     // digest brut (16 octets)
Md5/md5_file(filename:string) : string
Md5/md5_file_digest(filename:string) : string
```

Les fonctions `md5_file` et `md5_file_digest` lisent les fichiers par blocs
de 4096 octets et ferment toujours le descripteur, y compris en cas d'erreur.
Un fichier absent déclenche une erreur explicite.

## Exemple

```claire
(use_module("Md5"))

(printf("~A\n", Md5/md5("abc")))
// 900150983cd24fb0d6963f7d28e17f72
```

## Tests

Depuis le dossier du module :

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Md5 -f tests/test.cl -q
```

Les tests vérifient les vecteurs RFC 1321, le hachage de fichiers (fixture et
fichier multi-blocs) et les cas d'erreur.

## License

Licensed under **Apache License 2.0**. See `LICENSE`.
