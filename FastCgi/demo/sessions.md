# Sessions WCL concurrentes

Observations sous Linux amd64, CLAIRE 3.8.1, Nginx et cinq enfants FastCGI.
Les fichiers de session sont sur un tmpfs local. Les mesures ne couvrent
ni un stockage partagé entre hôtes ni les autres systèmes d’exploitation.

## Comportement actuel

Depuis FastCgi/demo, après la [préparation de CLAIRE](README.md), exécuter
`sh tests/run.sh` pour la suite complète ou `sh tests/run.sh --sessions`
pour cibler les verrous. Les deux commandes sont strictes.

Pour modifier un compteur, ouvrir la session normalement.

```claire
(session_cookie(),
 let n := (if $SESSION["visits"] $SESSION["visits"] else 0)
 in register("visits", n + 1))
```

Les ouvertures en écriture par cookie ou URL prennent un verrou exclusif
avant le test d’existence et le chargement. La sauvegarde automatique
précède la libération. Un appel manuel à `session_save()` conserve le verrou
jusqu’à la fin de la requête. `session_lock()` reste idempotent.
`Wcl/session_auto_save(false)` supprime uniquement la sauvegarde automatique.
La destruction libère le verrou après suppression des données.
En cas d’erreur de script, la fin de requête libère le verrou sans
sauvegarde automatique. Une sauvegarde manuelle antérieure reste effective.

Pour consulter une session, choisir le mode dès la première ouverture.

```claire
(session_read_only(),
 princ($SESSION["visits"]))
```

Le lecteur attend un éventuel écrivain, charge une copie sous verrou partagé
puis libère immédiatement le verrou. Les valeurs locales peuvent devenir
périmées. La requête ne sauvegarde rien. Les API d’enregistrement, de retrait,
de nettoyage, de sauvegarde, de destruction et de passage en écriture
refusent les modifications. Les objets CLAIRE en mémoire ne sont pas figés.

### Exploitation

Chaque fichier de session possède un fichier voisin portant le suffixe
`.lock`. Cette séparation évite de perdre le verrou POSIX lors de la
fermeture du fichier de données et protège aussi les créations et suppressions.
Le répertoire doit permettre la création des verrous, même en lecture seule.
Les fichiers de verrou persistent après destruction. Ne les nettoyer que
lorsque tous les processus concernés sont arrêtés. Les anciennes et nouvelles
versions de WCL ne se synchronisent pas entre elles. Déployer la même version
sur tous les processus qui partagent le répertoire.

Une longue requête en écriture retarde les autres requêtes de la même
session. Aucun délai maximal spécifique au verrou n’est configuré.
Le verrou ne garantit pas la récupération des données après une interruption
en pleine écriture.

### Contrôles d’ordre

Le pilote attend un marqueur après ouverture par A puis un second avant
ouverture par B. Il contrôle que B attend, que le fichier reste non vide et
de taille inchangée et qu’une autre session avance. Il vérifie aussi la lecture
après sauvegarde, la sauvegarde manuelle, la désactivation de la sauvegarde
et le cas où B finit avant la libération de la requête A en lecture seule.

## Diagnostic historique avant correction

Les observations suivantes correspondent au commit `a2682d0`. La suite stricte du
diagnostic échouait sur le compteur partagé.

## Deux requêtes sur le même compteur

Chaque essai commence avec un compteur à 1. Le script [probe.wcl](tests/scripts/probe.wcl)
charge la session A, signale sa disponibilité puis attend un marqueur.
Le [pilote](tests/session_probe.py) effectue B avec le même cookie, vérifie
la valeur persistée avec une lecture sans sauvegarde et libère A. Les deux
lectures de contrôle ne modifient pas le compteur.

| Action de A après B | Après B | Après A | Attendu |
|---|---:|---:|---:|
| Incrément | 2 | 2 | 3 |
| session_lock() puis lecture de $SESSION et incrément | 2 | 2 | 3 |
| Lecture seule avec sauvegarde automatique | 2 | 1 | 2 |
| Lecture seule sans sauvegarde automatique | 2 | 2 | 2 |

La première expérience reproduit la perte même si les sauvegardes se
succèdent sans chevauchement. La deuxième montre que la prise explicite
du verrou ne recharge pas les données. Les deux dernières isolent
l'effet de la sauvegarde automatique en l’absence de modification métier.

## Chemin d’exécution

1. Dans [session_start](../../Wcl/source/session.cl), session_cookie()
   charge le fichier ouvert en mode r. Le runtime Linux utilise un verrou
   de lecture fcntl. La fermeture après désérialisation termine cette protection.
2. Chaque enfant travaille sur sa copie de $SESSION et des champs enregistrés.
   [session_lock](../../Wcl/source/session.cl) exige une session démarrée,
   ouvre en mode a et attend un verrou exclusif sans relire le fichier.
3. [terminate_wcl_response](../../Wcl/source/cgi.cl) sauvegarde les sessions
   démarrées si la sauvegarde automatique est active et si le script
   n’a signalé aucune erreur. Aucun changement de valeur n’est exigé.
4. [session_save](../../Wcl/source/session.cl) ouvre en mode w avant
   de demander le verrou si nécessaire. Dans l’archive CLAIRE 3.8.1,
   disk_file_I_string1 utilise O_TRUNC pour w et flock_port1 appelle
   fcntl avec F_SETLKW. Le verrou ne protège donc pas la troncature.

## Expérience sur le fichier

Un premier enfant charge la session et attend. Un second appelle
session_lock() et conserve son verrou sans sauvegarde automatique.
Le pilote libère le premier et mesure la taille après 250 ms, pendant que
le second reste bloqué sur son marqueur. La réponse du premier est
toujours en attente. Le fichier passe de 29 à 0 octet, puis à 29 après
libération du second enfant. Ces tailles dépendent du contenu sérialisé.
Cette expérience montre une fenêtre de fichier vide. Elle ne démontre
pas qu’une autre requête a désérialisé ce fichier vide.
