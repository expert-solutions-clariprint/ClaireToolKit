# Sessions WCL concurrentes

Observations sous Linux amd64, CLAIRE 3.8.1, Nginx et cinq enfants FastCGI.
Les fichiers de session sont sur un tmpfs local. Les mesures ne couvrent
ni un stockage partagé entre hôtes ni les autres systèmes d’exploitation.

## Reproduire

Depuis FastCgi/demo, après la [préparation de CLAIRE](README.md), lancer
les deux commandes séparément.

```sh
sh tests/run.sh --sessions
sh tests/run.sh
```

La première commande lance les tests de base puis un diagnostic descriptif.
La seconde conserve les assertions strictes. Au commit bb51dad, dix tests
Python passent et le test partagé échoue. Cinq incréments parallèles
renvoient tous 2. La visite suivante affiche 3 au lieu de 7.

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

1. Dans [session_start](../../Wcl/source/session.cl#L131), session_cookie()
   charge le fichier ouvert en mode r. Le runtime Linux utilise un verrou
   de lecture fcntl. La fermeture après désérialisation termine cette protection.
2. Chaque enfant travaille sur sa copie de $SESSION et des champs enregistrés.
   [session_lock](../../Wcl/source/session.cl#L202) exige une session démarrée,
   ouvre en mode a et attend un verrou exclusif sans relire le fichier.
3. [terminate_wcl_response](../../Wcl/source/cgi.cl#L487) sauvegarde les sessions
   démarrées si la sauvegarde automatique est active et si le script
   n’a signalé aucune erreur. Aucun changement de valeur n’est exigé.
4. [session_save](../../Wcl/source/session.cl#L290) ouvre en mode w avant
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

## Critères pour comparer les stratégies

- Garantir une lecture à jour avant modification et éviter qu’une ancienne
  copie en lecture seule écrase une mise à jour. Retarder la seule troncature
  laisserait subsister les pertes observées dans les essais ordonnés.
- Comparer un verrou par session avant chargement et une détection de conflit
  par version. Le premier peut bloquer les requêtes longues du même client.
  La seconde exige une politique explicite en cas de conflit, notamment si
  le script a déjà produit des effets externes.
- Vérifier les chemins de sortie avec erreur, destruction, sauvegarde manuelle
  ou désactivée, ainsi que l’indépendance des sessions distinctes. Si un
  fichier de verrou séparé est envisagé, examiner sa durée de vie lors de
  la suppression ou du remplacement du fichier de données.
- Conserver le test strict comme critère de validation. Les marqueurs du
  diagnostic supposent que B peut entrer après le chargement de A. Si un
  futur verrou bloque B dès l’ouverture, adapter cette orchestration avant
  d’interpréter son délai maximal comme une panne.
