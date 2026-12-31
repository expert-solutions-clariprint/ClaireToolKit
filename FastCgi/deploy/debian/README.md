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
Dans [model.cl](../../source/model.cl), `-listen-queue-depth` consomme son
argument sans le conserver. [server.cl](../../source/server.cl) appelle
`server!(CGI_SOCKET)` sans profondeur explicite. L’effet d’une augmentation
de la file reste à mesurer à charge identique.
