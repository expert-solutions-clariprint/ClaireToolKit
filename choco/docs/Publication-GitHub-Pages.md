# Publier Choco sur GitHub Pages

Le workflow [Choco Pages](../../.github/workflows/choco-pages.yml) est manuel.
Un push ou une fusion ne publie rien. Le workflow accepte uniquement la
branche par défaut du dépôt, actuellement `master`.

Adresse prévue une fois le site publié
[expert-solutions-clariprint.github.io/ClaireToolKit/choco/](https://expert-solutions-clariprint.github.io/ClaireToolKit/choco/).

GitHub Pages héberge un seul site de projet par dépôt. À la préparation,
l’API du dépôt signalait `has_pages: false`. La racine de ClaireToolKit
redirige vers `./choco/` dans le paquet prévu. Si un autre site est activé
entre-temps, intégrer Choco à son déploiement avant de lancer ce workflow.

## Prévisualisation locale

Depuis la racine de ClaireToolKit, préparer une copie dans un dossier neuf.

```sh
preview=$(mktemp -d)
sh choco/scripts/prepare-pages.sh "$preview/ClaireToolKit"
python3 -m http.server 8080 --bind 127.0.0.1 --directory "$preview"
```

Ouvrir [la racine locale](http://127.0.0.1:8080/ClaireToolKit/) et vérifier
la redirection vers le sous-dossier choco. Seuls la redirection, la page HTML,
le CSS, le JavaScript et le logo sont publiés. Aucun chemin absolu ni nom de
branche de travail ne figure dans les instructions de la page.

## Première publication

1. Intégrer la page, les tests, les scripts et le workflow à la branche par défaut.
2. Dans [Settings → Pages](https://github.com/expert-solutions-clariprint/ClaireToolKit/settings/pages),
   choisir **GitHub Actions** comme source. Vérifier les règles de déploiement
   de l’environnement `github-pages` pour la branche par défaut.
3. Dans [Actions → Choco Pages](https://github.com/expert-solutions-clariprint/ClaireToolKit/actions/workflows/choco-pages.yml),
   choisir **Run workflow** sur la branche par défaut.
4. Après le déploiement, ouvrir le lien de l’environnement, vérifier le chargement
   des ressources, parcourir les solutions et télécharger un exemple.

Pour les mises à jour, relancer le même workflow après intégration des changements.
Les réglages Pages et l’environnement ne sont pas modifiés par les scripts locaux.

## Contrôles avant déploiement

Le premier job récupère [XL CLAIRE 3.7.8](https://github.com/expert-solutions-clariprint/Claire/releases/tag/v3.7.8).
Le script [check-pages.sh](../scripts/check-pages.sh) compare l’archive à
l’empreinte SHA-256 relevée lors de la préparation, installe CLAIRE dans un
répertoire temporaire puis compile Choco avec `-cls -cm`. Le test
[site.py](../tests/site.py) exécute les quatre extraits de la page avec le
binaire et valide les 92 placements distincts. La syntaxe JavaScript est
vérifiée avant de préparer le paquet.

Le second job dépend du premier. Lui seul dispose des permissions
`pages: write` et `id-token: write`. La configuration suit le
[guide GitHub Pages pour les workflows personnalisés](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages).
