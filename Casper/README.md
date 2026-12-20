# Casper

`Casper` est un serveur HTTP pré-forké pour WebClaire (`Wcl`). Le processus
parent écoute les connexions, applique un filtrage IP optionnel, gère les
timeouts et délègue chaque requête à un processus enfant.

## Options

| Option | Description |
|---|---|
| `-casper` | Lance la boucle serveur Casper |
| `-su <user>` | Change les privilèges vers l'utilisateur indiqué |
| `-allow-ip <mask>` | Filtre les connexions selon un masque d'adresse IP |
| `-listen <port>` | Port d'écoute (défaut : `10000`) |
| `-unix-socket <path>` | Écoute sur un socket de domaine UNIX |
| `-maxchild <n>` | Nombre maximal d'enfants simultanés (`0` = mode debug sans fork) |
| `-timeout <ms>` | Durée maximale d'une requête avant arrêt de l'enfant (défaut : `30000`) |
| `-log-file <path>` | Fichier de log |
| `-pid-file <path>` | Écrit le PID du processus parent dans un fichier |

## Comportement

- `SIGHUP` arrête l'acceptation de nouvelles connexions, attend la fin des
  requêtes en cours puis termine proprement le serveur. Le handler est
  enregistré au démarrage.
- `SIGINT` tue les enfants et les connexions en attente avant de quitter.
- Le fichier PID est créé au démarrage (hors mode debug), écrasé s'il est
  obsolète, puis supprimé à l'arrêt.
- Au démarrage, Casper trace le mode d'écoute : socket UNIX (`UNIX_SOCKET`) ou
  port TCP (`LISTEN_PORT`).
- L'environnement envoyé par le client Casper est filtré avant `setenv` :
  seuls les noms de variables valides sont acceptés et les variables
  dangereuses (`LD_*`, `DYLD_*`, `BASH_ENV`, `PYTHONPATH`, etc.) sont
  ignorées. Le nombre de variables et la taille des entrées sont bornés.

## Build et tests

Depuis le dossier du module :

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Casper -f tests/test.cl -q
```

Les tests vérifient le filtrage de l'environnement distant et la création du
fichier PID.

## Notes

- Dépend du module `Wcl`.
- Cible les systèmes UNIX (utilise `pwd.h`, `fork`, signaux et sockets).
- `source/server.cl`, ancien doublon mort, a été supprimé.
