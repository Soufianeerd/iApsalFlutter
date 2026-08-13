# Stratégie de test

**13 août 2026**

## Le principe

Un test qui compare le moteur à lui-même ne prouve rien. Toutes les anomalies
trouvées pendant la migration étaient **silencieuses** : un taux périmé ne
plante pas, il calcule faux.

La suite est donc construite autour d'**oracles externes** — des exemples
chiffrés publiés par les administrations luxembourgeoises.

## Hiérarchie des preuves

| Rang | Type | Force |
|---|---|---|
| 1 | Exemple chiffré publié par l'ACD ou le CCSS | preuve |
| 2 | Table officielle transcrite indépendamment | preuve |
| 3 | Démonstration arithmétique exhaustive | preuve |
| 4 | Invariant structurel | garde |
| 5 | Relevé sur l'application iOS | indice, jamais preuve |

## Les oracles

| Oracle | Points | Fichier |
|---|---:|---|
| Calculateur officiel ACD, 2022-2026 | 1 327 | `conformite_legale_test.dart` |
| Table « Paramètres sociaux » du CCSS | ~120 | `parametres_ccss_test.dart` |
| Exemples officiels CISSM | 3 | `conformite_legale_test.dart` |
| Exemple ACD de gratification | 3 | `remuneration_non_periodique_test.dart` |
| Circulaire 154*quater*, exemples 1 et 2 | 36 | `annualisation_credits_test.dart` |
| Exemples CCSS d'abattement dépendance | 3 | `conformite_legale_test.dart` |
| Barème CIC 2023 et 2026 | 21 | `cic_temporel_test.dart` |

## La double transcription

`parametres_ccss_test.dart` contient une **seconde transcription** de la table
du CCSS, écrite indépendamment du référentiel. Si les deux divergent, l'une
des deux lectures est fausse et le test échoue.

C'est le seul contrôle possible sur des valeurs qu'aucun raisonnement ne
permet de retrouver.

## Écrire un attendu

**Jamais en `double`.** Quatre oracles se sont révélés faux dans ce projet
pour cette seule raison : ils passaient par la virgule flottante dont ils
prétendaient protéger.

Écrire en arithmétique entière :

```dart
// Faux : l'attendu subit le même défaut que le code testé.
expect(s.dCotisCMS, closeTo(2771.33 * 0.028, 0.02));

// Juste : centimes entiers, taux en fraction.
expect(s.dCotisCMS, closeTo(cotisationAttendue(277133, 28, 1000), 0.0005));
```

La tolérance de deux centimes du premier exemple le rendait par ailleurs
**aveugle** à l'erreur d'un centime qu'il aurait dû détecter.

## Les tests de non-régression

`regressions_swift_test.dart` ne mesure aucune conformité. Il empêche la
réintroduction de défauts précis qu'on pourrait recréer en cherchant à
« retrouver les chiffres d'Apsal ».

Le plus structurel est `UI_RATE_01` : pour les dix lignes du décompte, il
recalcule le montant à partir de l'assiette et du taux **affichés**. Un taux
montré différent du taux appliqué fait tomber le test, quelle qu'en soit la
cause.

## Commandes

```bash
flutter test
flutter test --coverage
flutter test --name 'MUTU_REG'
flutter test test/parametres_ccss_test.dart
```
