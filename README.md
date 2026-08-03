# iApsal — simulateur de paie luxembourgeois

Application Flutter multiplateforme (iOS, Android, Web, macOS, Windows, Linux)
de simulation Brut → Net et Net → Brut selon la réglementation luxembourgeoise.

Migration de l'application Swift native publiée sur l'App Store.

## État

| | |
|---|---|
| Tests | **184**, tous verts |
| Analyse statique | `No issues found!` |
| Conformité fiscale | **1 327 points** confrontés au calculateur officiel de l'ACD, **0 divergence** |
| Périodes couvertes | 2022 → 2026, paramètres datés |
| Langues | 10, avec détection automatique et choix manuel |

## Développement

```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

Lancer dans un navigateur :

```bash
flutter run -d chrome
```

## Build web

```bash
flutter build web --release --base-href /
```

Les artefacts sont produits dans `build/web/`.

## Déploiement

Le fichier `netlify.toml` décrit le build complet — installation du SDK Flutter,
analyse, tests, puis compilation web. **Un test en échec bloque le déploiement.**

## Périmètre

La simulation couvre une **rémunération mensuelle ordinaire** d'un salarié
affilié au CCSS luxembourgeois, employé par une entreprise privée
luxembourgeoise.

Non couverts : frontalier avec ventilation fiscale, télétravail international,
travail entièrement à distance depuis l'étranger, régime impatrié, fiche
additionnelle, secteur public, employeurs multiples, revenus non périodiques,
heures supplémentaires, treizième mois, absence de fiche de retenue, entrée ou
sortie en cours de mois.

Cette mention est affichée dans l'application et reprise dans le PDF exporté,
dans les dix langues.

## Sources réglementaires

* [Paramètres sociaux — CCSS](https://ccss.public.lu/fr/parametres-sociaux.html)
* [Barèmes d'impôt — ACD](https://saturn.etat.lu/cobar/)
* [Administration des contributions directes](https://impotsdirects.public.lu/)

## Licence

© Proximus NXT Apsal.
