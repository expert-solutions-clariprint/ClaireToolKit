# Harbor

`Harbor` est un petit serveur d'API JSON pour Claire, construit au-dessus de
`Http`/`Wcl` et de `Json`. Le processus parent écoute sur un port TCP ou un
socket UNIX, répartit les connexions sur des processus enfants pré-forkés,
récolte les enfants terminés, applique un timeout et s'arrête proprement sur
`SIGTERM`/`SIGHUP`/`SIGINT`.

## Routes

Les routes sont déclarées en surchargeant la propriété ouverte `Harbor/api`.
Le premier argument est le handler HTTP, le second la méthode HTTP en
minuscules, puis les segments décodés du chemin :

```claire
// GET /v1/items
[Harbor/api(req:Http/http_handler, m:{"get"}, v:{"v1"}, cmd:{"items"}) : void
-> Harbor/send_json(req, 200, list<any>(1, 2, 3))]

// GET /item/<id>  (id est décodé depuis l'URL)
[Harbor/api(req:Http/http_handler, m:{"get"}, dom:{"item"}, id:string) : void
-> Harbor/send_json(req, 200, id)]

// Toute méthode sur /health
[Harbor/api(req:Http/http_handler, m:string, p:{"health"}) : void
-> Harbor/send_json(req, 200, "ok")]
```

Il n'y a pas de route par défaut autre que les routes de l'application :
- `404` (`{"error":"not found"}`) si aucun chemin ne correspond ;
- `405` (`{"error":"method not allowed"}`) si le chemin existe pour une autre méthode ;
- `403` (`{"error":"forbidden"}`) si l'authentification refuse la requête ;
- `500` (`{"error":"internal server error"}`) si un handler lève une exception.

## Réponses JSON

`Harbor/send_json(req, status, valeur)` écrit une réponse encodée avec `Json`
et positionne `Content-Type: application/json; charset=utf-8`. Un handler qui
produit un autre format peut appeler `Http/header(req, "Content-Type: ...")`
avant d'écrire : son en-tête remplace le type par défaut. Les réponses sont
envoyées avec `Content-Length` et le handler peut aussi appeler
`Http/send_http_response(req, status)` directement.

## Aide-mémoire requête

- `Harbor/request_path(req)` : chemin brut sans query string.
- `Harbor/request_path_segments(req)` / `Harbor/parse_path_segments(url)` :
  segments décodés (les segments vides sont ignorés).
- `Harbor/query_params(req)` : table des paramètres de query string ;
  `Harbor/query_param(req, nom)` retourne la valeur ou `unknown`.
- `Harbor/request_body(req)` : corps brut (lu une fois et mis en cache) ;
  `Harbor/json_body(req)` : corps décodé avec `Json/decode` (`unknown` si vide,
  erreur `400` si le JSON est invalide).
- `Harbor/send_error(req, status, message)` : réponse d'erreur JSON.

## Health check intégré

Harbor expose par défaut `GET /health` (réponse JSON `200`) lorsque
l'application ne définit pas elle-même de route pour le chemin `/health`. Il
est public et ne passe pas par l'authentification applicative afin de rester
utilisable par une sonde de supervision ; une application qui veut le protéger
ou le personnaliser peut simplement déclarer sa propre route `api` sur
`{"health"}`.

Exemple de réponse :

```json
{
  "status": "ok",
  "pid": 42100,
  "worker_pid": 42107,
  "uptime_ms": 15432,
  "max_children": 10,
  "children_running": 2,
  "children_started": 5,
  "children": [
    {"pid": 42106, "age_ms": 120},
    {"pid": 42107, "age_ms": 0}
  ]
}
```

- `pid` : PID du processus parent Harbor.
- `worker_pid` : PID du processus qui répond à la requête health.
- `children_running` / `children` : enfants actuellement en cours (PID et âge
  en millisecondes) ; le worker health lui-même apparaît dans la liste.
- `children_started` : compteur global des processus enfants créés depuis le
  démarrage du serveur (les workers health sont comptés aussi).
- `uptime_ms` : durée de fonctionnement du parent en millisecondes.
- `max_children` : limite configurée (`0` en mode debug sans fork).

Une route `GET /health` personnalisée dans l'application reste prioritaire sur
ce health check intégré. Un autre verbe HTTP sur `/health` renvoie `405` quand
aucune route applicative ne le gère.

## Authentification

Le mode par défaut est `"none"` : toutes les requêtes sont refusées (`403`)
tant qu'un mode n'a pas été configuré explicitement.

| Mode | Comportement |
|---|---|
| `none` | refuse toujours (défaut) |
| `allow-all` | accepte tout |
| `list` | exige `Authorization: Bearer <token>` avec un jeton de `ALLOWED_TOKENS` |
| `bearer` | exige un jeton non vide validé par `Harbor/token_is_valid?(token)` |

`Harbor/setAuthMode(mode)` normalise et valide le mode (insensible à la casse,
espaces ignorés). L'option `-harbor-auth <mode>` passe par cette même
validation. Une application en mode `bearer` surcharge la propriété ouverte :
`[Harbor/token_is_valid?(token:string) : boolean -> ...]`.

## Options du serveur

| Option | Description |
|---|---|
| `-serve` | Lance la boucle serveur Harbor |
| `-listen <port>` | Port TCP d'écoute (défaut : `9090`) |
| `-listen-port <port>` | Alias de `-listen` |
| `-listen-socket <path>` | Écoute sur un socket de domaine UNIX |
| `-unix-socket <path>` | Alias de `-listen-socket` |
| `-maxchild <n>` | Nombre maximal de processus enfants simultanés (défaut : `10`, `0` = pas de fork, mode debug) |
| `-timeout <ms>` | Durée maximale d'une requête avant arrêt de l'enfant (défaut : `30000`, `0` = désactivé) |
| `-pid-file <path>` | Écrit le PID du processus parent dans `<path>` et le supprime à l'arrêt |
| `-log-file <path>` | Ajoute les lignes de log dans `<path>` (défaut : `stderr`) |
| `-harbor-auth <mode>` | Mode d'authentification (`none`, `allow-all`, `list`, `bearer`) |

## Cycle de vie du serveur

- Le processus parent accepte les connexions tant qu'un créneau enfant est
  disponible (`MAX_CHILDREN`) ; au-delà, il laisse les connexions dans la file
  d'attente du noyau plutôt que de les empiler en mémoire.
- Chaque connexion est traitée par un enfant (ou dans le parent si
  `-maxchild 0`), qui ignore `SIGINT`/`SIGHUP` et reprend le comportement par
  défaut de `SIGTERM` pour pouvoir être arrêté par le timeout ou le parent.
- Les enfants terminés sont récoltés par `waitpid` ; les enfants dépassant
  `-timeout` sont tués et leur socket est fermée.
- `SIGTERM` et `SIGHUP` ferment le socket d'écoute, arrêtent l'acceptation,
  laissent les enfants en cours terminer puis suppriment le fichier PID et
  sortent avec le code `0`.
- `SIGINT` tue les enfants, ferme le socket, supprime le fichier PID et sort
  avec le code `3`.
- `gc()` est appelé dans la boucle parent tous les 100 connexions acceptées
  (`GC_INTERVAL`, `0` pour désactiver) pour borner l'empreinte mémoire du
  processus qui vit longtemps.
- Le fichier PID est créé/écrasé s'il est obsolète et sa suppression est
  idempotente (un script d'arrêt peut l'avoir déjà supprimé).

## Exemple

```claire
// routes.cl
(setAuthMode("allow-all"))

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"ping"}) : void
-> Harbor/send_json(req, 200, "pong")]
```

```sh
./mon_serveur -f routes.cl -serve -listen 9090 -maxchild 4 \
  -timeout 30000 -pid-file /tmp/mon_serveur.pid -log-file /tmp/mon_serveur.log
```

## Build et tests

Depuis le dossier du module :

```sh
CLAIRE_LIBS=/chemin/vers/ClaireToolKit claire -s 7 7 -os 3 -cm
./Darwin-arm-g++21.0.0/Harbor -f tests/test.cl -q
```

Ou depuis la racine du dépôt :

```sh
./scripts/run-tests.sh Harbor
```

Les 122 tests couvrent les options, les modes d'authentification, le décodage
URL/query/JSON, les helpers PID, et des scénarios réseau réels : routage,
`403`/`404`/`405`/`400`/`500`, surcharge de `Content-Type`, health check
(enfants actifs et compteur global), timeout, limite `maxchild`, backlog,
`gc()`, logs et signaux `SIGTERM`/`SIGHUP`/`SIGINT`.
