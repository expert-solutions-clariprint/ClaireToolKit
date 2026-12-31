# Déployer WCL derrière Apache ou Nginx avec systemd

Cette configuration cible Debian 13 (trixie) sur ARM64 et x86_64.
Choisir [Apache avec mod_proxy_fcgi](wcl-apache.conf) sur `127.0.0.1:18090`
ou [Nginx](wcl.conf) sur `127.0.0.1:18089`. Le frontal transmet uniquement
`/` au serveur WCL par le socket Unix `/run/wcl/wcl.sock`.
Le script exécuté est `/srv/wcl/index.wcl`. Les autres chemins renvoient
404, y compris `/index.wcl`. Aucun port FastCGI n’est exposé.

Les exemples supposent une installation neuve et un frontal exécuté sous
`www-data`. Exécuter les commandes depuis la racine de ClaireToolKit.
Utiliser directement [wcl.service](wcl.service).
L’ancien générateur expérimental `-systemd-install` ne produit pas cette unité.

## Construire le binaire

Sur la machine de compilation, placer une seule archive source
`xlclaire-v3.8.1.tgz` dans `FastCgi/demo/compiler/` comme pour le
[démonstrateur](../../demo/README.md). Choisir `arm64` ou `amd64` selon
le serveur cible. Docker BuildKit exporte uniquement le binaire Linux.

```sh
arch=arm64
docker build --platform "linux/$arch" \
  --build-context compiler_src=FastCgi/demo/compiler \
  -f FastCgi/demo/Dockerfile --target wcl-binary \
  --output "type=local,dest=dist/$arch" .
file "dist/$arch/wcl"
```

Si le serveur est distinct, y transférer le binaire sous le même chemin,
l’unité systemd, la configuration du frontal et le script de démonstration. Docker n’est pas requis
sur le serveur. Le binaire dépend des bibliothèques de Debian trixie.

## Installer sur le serveur

La configuration crée un service local. Avant de la rendre publique, définir
le nom de domaine, le frontal TLS et les routes de l’application. Adapter
la limite des requêtes (1 Mio) et le délai de lecture (30 s) dans le frontal choisi.

```sh
set -e
arch=$(dpkg --print-architecture)
config=FastCgi/deploy/debian
sudo apt-get update
sudo apt-get install -y procps curl libedit2 libssl3t64 libstdc++6 zlib1g
sudo useradd --system --no-create-home --home-dir /srv/wcl \
  --gid www-data --shell /usr/sbin/nologin wcl
sudo install -d -o root -g root -m 0755 /srv/wcl
sudo install -m 0755 "dist/$arch/wcl" /usr/local/bin/wcl
sudo install -m 0644 FastCgi/demo/index.wcl /srv/wcl/index.wcl
sudo install -m 0644 "$config/wcl.service" /etc/systemd/system/wcl.service
sudo systemd-analyze verify /etc/systemd/system/wcl.service
sudo systemctl daemon-reload
sudo systemctl enable --now wcl.service
```

### Option Apache

Le module `proxy_fcgi` active aussi sa dépendance `proxy` via `a2enmod`.
Le mode `GENERIC` et les paramètres FastCGI fixent le script à exécuter
hors du répertoire public d’Apache. WCL traite une requête par connexion,
d’où `enablereuse=off`. Avec `retry=0`, la requête suivante peut réessayer
dès que le socket redevient disponible.

Sur Debian, Apache écoute également sur le port 80 par défaut. Si un autre
frontal occupe ce port, adapter `ports.conf` et les sites activés avant
de démarrer Apache. La directive `Listen` du site WCL ajoute le port 18090.

```sh
sudo apt-get install -y apache2
sudo a2enmod proxy_fcgi
sudo install -m 0644 "$config/wcl-apache.conf" /etc/apache2/sites-available/wcl-apache.conf
sudo a2ensite wcl-apache
sudo apache2ctl configtest
sudo systemctl enable --now apache2
sudo systemctl reload apache2
systemctl is-active wcl apache2
url=http://127.0.0.1:18090/
```

### Option Nginx

```sh
sudo apt-get install -y nginx
sudo install -m 0644 "$config/wcl.conf" /etc/nginx/conf.d/wcl.conf
sudo nginx -t
sudo systemctl enable --now nginx
sudo systemctl reload nginx
systemctl is-active wcl nginx
url=http://127.0.0.1:18089/
```

## Vérifier et exploiter

```sh
stat -c '%U:%G %a %n' /run/wcl/wcl.sock
curl -fsS "$url"
curl -fsS -d test=1 "$url"
sudo journalctl -u wcl -n 40 --no-pager
```

Le socket doit appartenir à `wcl:www-data` avec le mode 770. Si le frontal
renvoie 502 ou 503, vérifier en priorité le service, ce chemin et le groupe des
processus du frontal. Le binaire tourne au premier plan sans `-watch-dev`.

| Opération | Commande | Effet |
|---|---|---|
| Renouveler les enfants | `sudo systemctl reload wcl` | SIGHUP au maître, binaire inchangé |
| Charger un nouveau binaire | `sudo systemctl restart wcl` | Brève interruption possible |
| Arrêter | `sudo systemctl stop wcl` | SIGTERM au maître, cinq secondes pour finir les requêtes |

Pour remplacer le binaire, installer le nouveau fichier sous un nom temporaire
puis le renommer dans le même répertoire avant le redémarrage. Après modification
de l’unité, relancer `sudo systemctl daemon-reload`.

`KillMode=mixed` laisse le maître arrêter ses enfants. systemd dispose de
dix secondes avant de forcer l’arrêt du groupe. Une défaillance du maître
déclenche une tentative de redémarrage après deux secondes.
Le répertoire `/run/wcl` est temporaire, y compris les fichiers reçus dans
`uploads`. Les sessions et verrous restent dans `/var/lib/wcl`, réservé au
compte WCL. Ne pas supprimer les verrous pendant le fonctionnement du service.
Les scripts applicatifs sont en lecture seule pour WCL.

## Tests isolés

```sh
sh FastCgi/deploy/debian/tests/run.sh arm64
sh FastCgi/deploy/debian/tests/run.sh amd64
```

Les tests construisent une image Debian et la lancent sans réseau externe.
Ils vérifient l’unité avec `systemd-analyze verify` et les deux configurations avec
`nginx -t` et `apache2ctl configtest`. Ils lancent les deux frontaux et WCL sous les identités
prévues, puis vérifient les permissions, GET, POST, les 404, SIGHUP, SIGTERM,
la suppression du socket et la persistance du compteur de session au redémarrage.
Le script de test remplace la page de démonstration uniquement dans cette image.

Le conteneur reproduit les répertoires, le masque et les variables de l’unité.
La suite suivante vérifie le comportement de systemd lui-même.

## Démarrage et reprise sur un système Linux complet

Depuis la racine du dépôt, avec les mêmes prérequis Docker et CLAIRE,
lancer un ou les deux scénarios.

```sh
sh FastCgi/deploy/debian/tests/boot-test.sh arm64
sh FastCgi/deploy/debian/tests/boot-test.sh amd64
```

Le lanceur construit un système Debian trixie avec le noyau cloud de
l’architecture cible, son initramfs, systemd, Apache, Nginx et WCL. Il exporte
le système de fichiers dans un disque ext4 temporaire et lance deux fois
QEMU sur ce disque. QEMU utilise l’émulation logicielle TCG, deux processeurs
virtuels et 1 Gio de mémoire. La VM n’a pas de carte réseau. Les échanges
HTTP restent sur sa boucle locale. Aucun conteneur privilégié ni accès à
KVM ne sont nécessaires. La construction initiale télécharge les paquets
Debian et les images de base.

Seul le lanceur `boot-test.sh` est destiné à la machine de développement.
Le service `boot.service` et le script `boot.sh` sont réservés à la VM
jetable. Ils provoquent une panne du maître et éteignent l’invité.

1. Au premier démarrage, le test vérifie que systemd est PID 1, que les trois
   services sont activés et actifs et que le socket appartient à wcl:www-data.
   Un GET via Nginx ouvre la session (1), puis un POST via Apache la poursuit (2).
2. Le test envoie SIGKILL au maître WCL uniquement. Sans lancer de commande
   de démarrage, il attend un nouveau PID, vérifie que NRestarts vaut 1
   et que les anciens enfants ont disparu. Avec le même cookie, le POST via Nginx
   doit renvoyer 3 et le GET via Apache doit renvoyer 4.
3. Après un arrêt demandé par systemctl, le service doit rester inactif
   au-delà des deux secondes de RestartSec et le socket doit disparaître.
   La VM s’éteint.
4. Le second démarrage doit avoir un nouvel identifiant de boot. Les trois
   services démarrent seuls. Le même cookie doit donner 5 via Nginx et 6 via Apache.

Le lanceur exige les deux marqueurs `WCL-BOOT PASS first` et
`WCL-BOOT PASS second`. Il renvoie une erreur en cas de dépassement
du délai de 180 secondes par démarrage.

### Résultats de phase 3

Les deux scénarios ont réussi sur Debian 13, noyau cloud 6.12.123 et
CLAIRE 3.8.1. Les PID sont ceux de cette exécution de référence.

| Architecture | PID avant → après panne | Relances systemd | Session avant panne → après reprise → second boot |
|---|---|---:|---|
| ARM64 | 303 → 484 | 1 | 1, 2 → 3, 4 → 5, 6 |
| x86_64 | 331 → 552 | 1 | 1, 2 → 3, 4 → 5, 6 |

Le test démontre la reprise après panne. Il ne garantit pas la disponibilité
pendant le délai de redémarrage ni la conservation d’une écriture interrompue.

## Charge et concurrence HTTP

```sh
sh FastCgi/deploy/debian/tests/run.sh arm64 load
sh FastCgi/deploy/debian/tests/run.sh amd64 load
```

Le mode `load` exécute les contrôles fonctionnels puis démarre un même
serveur WCL pour les neuf scénarios. Python est ajouté uniquement à l’image
de charge. Les clients attendent une barrière commune, puis chacun alterne
GET et POST sans pause, avec une connexion HTTP par requête et sans réessai.
Chaque scénario mesure 192 requêtes, hors initialisation et contrôle final.
Le scénario mixte répartit les clients à parts égales entre les frontaux.

Le test vérifie HTTP 200, la méthode, le formulaire, les cookies distincts,
la suite des compteurs et leur valeur persistée. Pour une session partagée,
l’ordre des réponses peut varier, mais chaque incrément doit apparaître
exactement une fois. Le débit et le 95e centile de latence portent sur les
réponses valides. Toute erreur fait échouer le lanceur après le bilan.

### Première mesure sous Docker Desktop

Nombre de réponses valides sur 192 par scénario, avant correction.

| Clients et sessions | Nginx ARM64 | Apache ARM64 | Nginx x86_64 | Apache x86_64 |
|---|---:|---:|---:|---:|
| 1 client | 192 | 192 | 192 | 192 |
| 8 sessions distinctes | 191 | 192 | 191 | 192 |
| 24 sessions distinctes | 134 | 192 | 48 | 192 |
| 24 clients, session commune | 145 | 192 | 51 | 192 |

Avec 12 clients par frontal et une session commune, 152 réponses sur 192
sont valides sur ARM64 et 101 sur x86_64. Toutes les erreurs HTTP observées
sont des 502 côté Nginx. Aucun écart de compteur sur les requêtes servies.
Les valeurs fluctuent entre exécutions. Le client et les serveurs partagent
le même conteneur et x86_64 est émulé. Ces essais courts servent à reproduire
une anomalie et ne permettent pas de dimensionner un serveur.

Nginx signale `connect() ... failed (11: Resource temporarily unavailable)`
sur le socket Unix. Un second passage avec `ss -xln` indique une limite
de file d’attente de 5 (Send-Q). Une saturation transitoire est probable.
Avant correction, dans [model.cl](../../source/model.cl), `-listen-queue-depth` consommait son
argument sans le conserver. [server.cl](../../source/server.cl) appelait
`server!(CGI_SOCKET)` sans profondeur explicite.

### Régler la file d’attente FastCGI

WCL demande désormais une profondeur de **256** à la création du socket
Unix ou TCP. Pour la modifier, insérer `-listen-queue-depth` avant
`-fastcgi` dans la ligne `ExecStart` de l’unité, puis recharger systemd
et redémarrer WCL. Exemple avec une profondeur de 32, en conservant
les autres paramètres de l’unité fournie.

```ini
ExecStart=/usr/local/bin/wcl -wcl-fastcgi -cgi-socket /run/wcl/wcl.sock -listen-queue-depth 32 -fastcgi
```

La valeur doit être un entier positif de neuf chiffres maximum. Linux peut
la plafonner à `net.core.somaxconn`. Vérifier la colonne `Send-Q` avec
`ss -xln | grep /run/wcl/wcl.sock`. La file absorbe les connexions en
attente sans augmenter le nombre de processus WCL. Un rechargement SIGHUP
ou une recompilation en mode `-watch-dev` conserve le socket existant.

### Comparer les profondeurs

```sh
sh FastCgi/deploy/debian/tests/run.sh arm64 matrix
sh FastCgi/deploy/debian/tests/run.sh amd64 matrix
```

Le mode `matrix` redémarre WCL pour chaque profondeur et contrôle la valeur
effective avant de lancer les neuf scénarios. Les frontaux, les cinq workers
et la charge restent identiques. Une erreur HTTP fait échouer la commande
après les quatre séries, y compris si elle se produit uniquement à 5.
Utiliser `load` pour contrôler séparément la valeur par défaut.

### Mesures après correction

Deux passages par architecture, chacun avec 1 728 requêtes par profondeur.
Les erreurs couvrent les neuf scénarios. Le débit (requêtes réussies/s)
et la latence p95 (ms) concernent le scénario à 24 sessions distinctes.
Chaque paire de valeurs donne les passages 1 et 2 dans cet ordre.

| Linux | File | HTTP 502 | Débit Nginx | p95 Nginx | Débit Apache | p95 Apache |
|---|---:|---:|---:|---:|---:|---:|
| ARM64 | 5 | 149 / 159 | 3459.1 / 3345.9 | 8.25 / 8.18 | 3725.6 / 3651.9 | 9.39 / 8.82 |
| ARM64 | 32 | 0 / 0 | 3748.0 / 3731.8 | 7.57 / 7.93 | 3689.0 / 3527.0 | 7.12 / 8.19 |
| ARM64 | 100 | 0 / 0 | 3873.0 / 3750.0 | 7.11 / 7.89 | 3817.1 / 3835.9 | 6.94 / 6.83 |
| ARM64 | 256 | 0 / 0 | 3716.3 / 3559.1 | 7.76 / 7.68 | 3781.8 / 3812.6 | 7.18 / 7.69 |
| x86_64 | 5 | 369 / 385 | 440.1 / 432.2 | 29.51 / 25.96 | 522.0 / 503.5 | 48.29 / 77.85 |
| x86_64 | 32 | 0 / 0 | 465.4 / 519.8 | 63.05 / 48.24 | 530.4 / 532.7 | 47.11 / 46.93 |
| x86_64 | 100 | 0 / 0 | 516.6 / 533.2 | 51.92 / 47.12 | 527.3 / 515.9 | 48.04 / 50.05 |
| x86_64 | 256 | 0 / 0 | 519.2 / 530.1 | 48.32 / 47.75 | 532.6 / 516.1 | 47.24 / 48.69 |

Seul Nginx a renvoyé des 502 à 5. Aucun écart de compteur observé.
Les trois autres profondeurs ont absorbé la charge sur les deux architectures.
Lors de ces mesures, le défaut était encore de 100. Les deux contrôles sans
option ont donné 1 728 succès chacun. Les essais suivants à 200 clients ont
motivé le passage à 256.

### Charge à 50, 100 et 200 clients

```sh
sh FastCgi/deploy/debian/tests/run.sh arm64 stress
sh FastCgi/deploy/debian/tests/run.sh amd64 stress
sh FastCgi/deploy/debian/tests/run.sh arm64 stress 100
sh FastCgi/deploy/debian/tests/run.sh amd64 stress 100
```

Le troisième argument facultatif fixe la profondeur à 5, 32, 100 ou 256.
Sans argument, le lanceur vérifie le défaut de 256. Chaque commande teste
successivement les trois niveaux, avec des sessions distinctes puis une
session commune, sur Nginx et Apache séparément. Comme pour `load`, toute
erreur entraîne un code de sortie non nul à la fin de la série.

Chaque scénario envoie 800 requêtes, soit 16, 8 et 4 par client selon
le palier, réparties également entre GET et POST. Les clients partent
ensemble puis attendent chaque réponse avant la requête suivante.
Le champ `peak` mesure le maximum d’appels HTTP qui se chevauchent côté
client, connexion comprise. Les cinq workers WCL restent inchangés.
Les temps incluent le coût du générateur dans le conteneur. Ces rafales
courtes ne mesurent pas la capacité en régime soutenu.

#### Résultats sous Docker Desktop

Un passage par combinaison. Chaque cellule donne les succès sur 800, le débit
en requêtes réussies par seconde et la latence p95 en ms des succès.
Le pic mesuré atteint la cible dans chaque scénario. Les mesures x86_64
sont réalisées en émulation.

| Linux | File | Clients | Sessions | Nginx | Apache |
|---|---:|---:|---|---|---|
| ARM64 | 100 | 50 | distinctes | 800 · 3740.9 · 15.61 | 800 · 3712.2 · 15.51 |
| ARM64 | 100 | 50 | commune | 800 · 3924.4 · 14.66 | 800 · 3890.7 · 14.86 |
| ARM64 | 100 | 100 | distinctes | 800 · 3679.8 · 28.93 | 800 · 3782.7 · 28.52 |
| ARM64 | 100 | 100 | commune | 800 · 3831.6 · 28.67 | 800 · 3783.8 · 28.62 |
| ARM64 | 100 | 200 | distinctes | 667 · 3435.0 · 66.60 | 800 · 3630.8 · 61.56 |
| ARM64 | 100 | 200 | commune | 705 · 3592.4 · 67.70 | 800 · 3663.2 · 63.22 |
| ARM64 | 256 | 50 | distinctes | 800 · 3816.7 · 14.71 | 800 · 3748.8 · 15.14 |
| ARM64 | 256 | 50 | commune | 800 · 3949.4 · 14.19 | 800 · 3936.4 · 14.74 |
| ARM64 | 256 | 100 | distinctes | 800 · 3818.8 · 28.02 | 800 · 3935.3 · 27.25 |
| ARM64 | 256 | 100 | commune | 800 · 3886.0 · 27.90 | 800 · 3928.6 · 27.62 |
| ARM64 | 256 | 200 | distinctes | 800 · 3727.3 · 63.27 | 800 · 3676.2 · 63.93 |
| ARM64 | 256 | 200 | commune | 800 · 3778.0 · 63.85 | 800 · 3794.8 · 61.06 |
| x86_64 | 100 | 50 | distinctes | 800 · 508.1 · 106.27 | 800 · 513.5 · 111.26 |
| x86_64 | 100 | 50 | commune | 800 · 439.7 · 117.78 | 800 · 439.8 · 115.63 |
| x86_64 | 100 | 100 | distinctes | 800 · 524.7 · 195.69 | 800 · 511.9 · 198.81 |
| x86_64 | 100 | 100 | commune | 800 · 438.1 · 236.08 | 800 · 433.6 · 234.25 |
| x86_64 | 100 | 200 | distinctes | 382 · 510.0 · 219.24 | 800 · 456.3 · 498.58 |
| x86_64 | 100 | 200 | commune | 403 · 407.5 · 271.32 | 800 · 434.0 · 464.42 |
| x86_64 | 256 | 50 | distinctes | 800 · 536.8 · 95.11 | 800 · 523.5 · 102.59 |
| x86_64 | 256 | 50 | commune | 800 · 440.1 · 119.03 | 800 · 442.7 · 114.36 |
| x86_64 | 256 | 100 | distinctes | 800 · 535.4 · 190.08 | 800 · 512.0 · 205.35 |
| x86_64 | 256 | 100 | commune | 800 · 440.0 · 229.60 | 800 · 430.7 · 235.67 |
| x86_64 | 256 | 200 | distinctes | 800 · 529.3 · 381.43 | 800 · 516.4 · 401.14 |
| x86_64 | 256 | 200 | commune | 800 · 434.1 · 459.92 | 800 · 409.5 · 482.96 |

À 200 clients, avec la file de 100, Nginx a renvoyé 228 erreurs 502 sur
ARM64 et 815 sur x86_64, sur 1 600 requêtes par architecture. Les journaux
indiquent une indisponibilité temporaire du socket Unix lors de la connexion.
Aucun écart de compteur détecté. Avec 256, les deux frontaux ont servi
toutes les requêtes. La valeur de 256 est désormais appliquée par défaut.
Les commandes explicites à 100 reproduisent la configuration précédente.

#### Validation du nouveau défaut

Après recompilation, sans option explicite, `ss` indique une file de 256
sur les deux architectures. Les pics de 50, 100 et 200 clients sont atteints.

| Série | ARM64 | x86_64 émulé |
|---|---:|---:|
| `load` | 1 728 / 1 728 | 1 728 / 1 728 |
| `stress` | 9 600 / 9 600 | 9 600 / 9 600 |

Les tests WCL, HTTP, sessions, cycle de vie, rechargement en développement
et les deux démarrages sous systemd passent sur chaque architecture.
Les essais comparatifs restent stricts et renvoient un code non nul en cas
de saturation. À 5, la matrice reproduit 128 erreurs 502 sur ARM64 et 381
sur x86_64. À 32, 100 et 256, elle passe jusqu’à 24 clients. À 200 clients,
`stress 100` reproduit 221 erreurs 502 sur ARM64 et 825 sur x86_64 sous Nginx.

### Charge soutenue

```sh
sh FastCgi/deploy/debian/tests/run.sh arm64 sustained
sh FastCgi/deploy/debian/tests/run.sh amd64 sustained
```

Chaque commande vérifie la file par défaut de 256 puis sollicite Nginx
pendant 60 secondes et Apache pendant 60 secondes, sur le même service
WCL à cinq workers. Exécuter les architectures successivement pour éviter
la concurrence entre les deux bancs de mesure.

Les 100 clients partent ensemble. Cinquante utilisent un cookie commun,
les cinquante autres ont chacun leur session. Chaque client alterne GET et
POST, avec une nouvelle connexion par appel et sans pause entre deux
réponses. Le débit dépend donc du temps de réponse. Les créations de session
et les lectures de contrôle sont hors mesure.

Le rapport regroupe les appels par tranche de 10 secondes selon leur heure
de départ. Il indique le nombre de succès sur le total, le débit de succès
et le p95 des latences des réponses valides. Le débit global inclut le temps
nécessaire pour terminer les dernières requêtes. Le lanceur échoue en cas
d’erreur HTTP ou de transport, de réponse invalide, de client inactif, de
tranche vide ou d’écart dans les incréments et les compteurs persistés.

Le générateur et les deux frontaux partagent le conteneur. Le test conserve
les mesures en mémoire et les traces WCL dans le conteneur jusqu’à sa
suppression. Ce contrôle d’une minute par frontal ne mesure pas l’endurance
sur plusieurs heures.

#### Mesures avec la file par défaut de 256

Un passage sous Docker Desktop. Chaque cellule donne le débit de succès
en requêtes/s puis la latence p95 en millisecondes.

| Temps | ARM64 Nginx | ARM64 Apache | x86_64 émulé Nginx | x86_64 émulé Apache |
|---|---:|---:|---:|---:|
| 0–10 s | 3693.8 / 29.92 | 2774.1 / 37.64 | 526.4 / 200.10 | 519.1 / 210.47 |
| 10–20 s | 3108.5 / 33.85 | 2978.3 / 35.95 | 516.2 / 201.42 | 514.1 / 201.09 |
| 20–30 s | 2989.8 / 35.65 | 2720.1 / 37.83 | 516.8 / 201.46 | 511.0 / 212.85 |
| 30–40 s | 2852.1 / 37.42 | 2880.8 / 36.78 | 505.8 / 210.88 | 527.6 / 195.08 |
| 40–50 s | 2699.0 / 38.02 | 2867.0 / 37.04 | 505.6 / 212.13 | 490.4 / 239.26 |
| 50–60 s | 2789.2 / 38.79 | 2819.4 / 36.95 | 504.4 / 212.91 | 507.2 / 205.51 |
| Global | 3020.2 / 37.26 | 2838.3 / 37.16 | 510.7 / 207.64 | 509.8 / 211.94 |
| Requêtes réussies | 181324 | 170397 | 30752 | 30694 |

Les 413167 requêtes mesurées ont réussi. Aucun écart de session détecté.
Sur ARM64, le débit Nginx baisse entre le début et la fin du passage.
Le protocole utilise un ordre fixe et des ressources partagées. Il ne permet
pas d’attribuer cette variation au frontal ou au serveur WCL.

### Endurance et ressources WCL

Une commande exécute dix minutes de charge sur un seul frontal. Les tests
fonctionnels précèdent la mesure et le lanceur vérifie la file de 256.
Chaque commande utilise un conteneur éphémère sans réseau externe.

```sh
sh FastCgi/deploy/debian/tests/run.sh arm64 endurance nginx
sh FastCgi/deploy/debian/tests/run.sh arm64 endurance apache
sh FastCgi/deploy/debian/tests/run.sh amd64 endurance nginx
sh FastCgi/deploy/debian/tests/run.sh amd64 endurance apache
```

Le scénario reprend les 100 clients de la charge soutenue, dont 50
partagent une session. Le script de test ajoute le PID du worker à la
réponse uniquement dans le conteneur d’endurance. Les traces détaillées
de WCL sont désactivées pendant la mesure. Chaque client alterne GET et
POST sans pause. La charge commence à la libération de la barrière.
Les appels en cours à 600 secondes se terminent avant le bilan.

Pour conserver les mesures, rediriger la sortie standard vers un fichier.
Les lignes préfixées par `baseline`, `sample` et `summary` contiennent
un objet JSON après le premier espace. Les 60 échantillons regroupent les
réponses terminées par tranche de 10 secondes. Le bilan inclut un relevé
après les lectures de contrôle des sessions. Les histogrammes de latence
utilisent des millisecondes arrondies. Seul le contrôle des incréments
partagés garde un octet par valeur reçue sur la durée du test.

| Champ | Mesure |
|---|---|
| `master`, `birth` | PID et instant de création du maître dans `/proc/PID/stat`, en ticks depuis le démarrage |
| `rss_kib` | Mémoire résidente du maître en Kio, pages partagées comprises |
| `fds` | Nombre d’entrées dans `/proc/PID/fd` du maître |
| `cpu_pct` | Variation des temps utilisateur et système du maître et des enfants récupérés par waitpid, divisée par le temps écoulé. 100 % représente un cœur |
| `workers` | Enfants directs visibles à l’instant du relevé. Le nombre varie au cours des remplacements |
| `worker_pids` | PID distincts ayant produit une réponse valide dans la tranche. Un PID peut être réutilisé entre tranches |
| `requests`, `rps`, `p95_ms` | Succès dans la tranche, succès par seconde et 95e centile des latences des succès |
| `errors` | Nombre cumulé d’anomalies pendant la charge, puis détail par catégorie au bilan |

Les relevés de mémoire et de descripteurs ciblent le processus durable.
Ils ne couvrent pas les pics des enfants éphémères, le frontal HTTP ou le
générateur. Les compteurs CPU des workers sont imputés lors de leur collecte.
Les contrôles portent sur l’identité du maître, l’activité des clients,
les erreurs de transport et HTTP, le contenu des réponses, la continuité
des incréments et les compteurs persistés. Aucun seuil arbitraire de
consommation des ressources ne détermine le succès du test.

#### Résultats sur dix minutes

Les [240 relevés CSV](endurance.csv) proviennent de quatre conteneurs
lancés en parallèle sous Docker Desktop, avec 100 clients chacun.
Le système x86_64 utilise Rosetta. Les quatre séries se partagent
les ressources de la machine, contrairement aux passages successifs
d’une minute. Le CPU indiqué est la moyenne des 60 tranches.

| Linux | Frontal | Succès | Req/s | p95 (ms) | CPU (%) | RSS initiale → finale (Kio) | FD |
|---|---|---:|---:|---:|---:|---:|---:|
| ARM64 | Nginx | 455 481 | 759,0 | 231 | 188,4 | 19 216 → 30 480 | 4 |
| ARM64 | Apache | 432 880 | 721,3 | 234 | 178,5 | 21 340 → 30 812 | 4 |
| x86_64 | Nginx | 97 383 | 162,2 | 971 | 330,2 | 24 468 → 36 152 | 16 |
| x86_64 | Apache | 92 986 | 154,8 | 1 017 | 318,4 | 17 992 → 29 720 | 16 |

Les 1 078 730 requêtes ont réussi sans écart de session. Chaque maître a
gardé son identité et le même nombre de descripteurs à chaque relevé.
La RSS a augmenté, puis est restée constante sur les deux dernières minutes
dans les quatre séries. Dans chaque tranche, autant de PID distincts que
de réponses valides ont été observés. Sur ARM64, certains instantanés ont
capté zéro enfant pendant le renouvellement, avec des réponses dans
toutes les tranches.

#### Point de suivi différé — baisse du débit en endurance

Le débit a baissé sur les quatre séries vers la troisième minute.
Par exemple, Nginx sur ARM64 est passé de 1 614 req/s la première minute
à 462 la cinquième, puis 590 la dernière. La cause reste indéterminée.

Les quatre conteneurs partageaient le même hôte. Les relevés de PID
confirment le renouvellement des workers sans en mesurer le coût.

Travaux prévus ultérieurement pour préciser le diagnostic

- Rejouer chaque couple frontal et architecture séparément sur une machine
  dédiée, à charge identique, en suivant la charge et la fréquence CPU de l’hôte.
- Mesurer la durée de `fork()` côté maître et le délai entre la fin d’un
  worker et le moment où son remplaçant est prêt à accepter une requête.
- Comparer ces durées au débit et à la latence p95 par tranche de dix secondes.
