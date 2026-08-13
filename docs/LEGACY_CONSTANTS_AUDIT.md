# Audit des constantes héritées

**13 août 2026**

Comparaison ligne à ligne des constantes de `CalculSalaire.swift` avec les
valeurs publiées par le CCSS et l'ACD, et avec le référentiel Flutter.

Les taux et les plafonds sont les seules entrées du moteur qu'aucun
raisonnement ne permet de retrouver : ils sont fixés par décision et publiés.
Une coquille y est invisible — le calcul continue, il devient simplement faux,
et sur toutes les fiches.

**Source des colonnes « officiel » :** CCSS, « Paramètres sociaux »,
https://ccss.public.lu/fr/parametres-sociaux.html, page portant la mention
« Dernière modification le 29.05.2026 », consultée le 13/08/2026.

## Statuts

| Statut | Signification |
|---|---|
| `MATCH` | Swift, officiel et Flutter concordent |
| `OUTDATED` | Swift porte une valeur d'un millésime antérieur |
| `TYPO` | Swift porte une valeur qui n'a jamais été publiée |
| `OFF_BY_ONE` | valeur juste, lue au mauvais index |
| `IGNORED_BY_SWIFT` | constante déclarée, jamais utilisée dans le calcul |
| `CORRECTED_IN_FLUTTER` | Flutter porte la valeur officielle, le Swift non |

---

## Taux de cotisation 2026

| Constante Swift | Valeur Swift | Officiel 2026 | Flutter | Statut |
|---|---|---|---|---|
| `CMS` | 0,028 | 2,80 % | 0,028 | `MATCH` |
| `CME` | 0,0025 | 0,25 % | 0,0025 | `MATCH` |
| `CMP` | 0,085 | 8,50 % | 0,085 | `MATCH` |
| `CDEP` | 0,014 | 1,40 % | 0,014 | `MATCH` |
| `ASAC` | 0,0065 | 0,65 % | 0,0065 | `MATCH` sur la valeur, `IGNORED_BY_SWIFT` sur le bonus-malus |
| `Mutu1` | 0,0023 | 0,23 % | 0,0023 | `MATCH` sur la valeur, `OFF_BY_ONE` à l'usage |
| `Mutu2` | 0,0095 | 0,95 % | 0,0095 | `MATCH` / `OFF_BY_ONE` |
| `Mutu3` | 0,0156 | 1,56 % | 0,0156 | `MATCH` / `OFF_BY_ONE` |
| `Mutu4` | **0,0267** | **2,66 %** | 0,0266 | `TYPO` → `CORRECTED_IN_FLUTTER` |
| `SAT` | **0,0011** | **0,14 %** | 0,0014 | `OUTDATED` (taux 2019) → `CORRECTED_IN_FLUTTER` |
| `PlafondSecu` (≥ 06/2026) | **13 856,65** | **13 856,63** | 13 856,63 | `TYPO` → `CORRECTED_IN_FLUTTER` |
| `PlafondSecu` (01–05/2026) | 13 518,68 | 13 518,68 | 13 518,68 | `MATCH` |

`SAT` mérite un mot : la constante est déclarée `let` **hors du `switch` par
millésime**. Elle vaut 0,11 % pour toutes les années, alors que le taux est
passé à 0,14 % en 2020. L'écran iOS affiche pourtant « 0.14 ».

---

## Taux de cotisation, millésimes antérieurs

| Millésime | Constante | Valeur Swift | Officiel | Flutter | Statut |
|---|---|---|---|---|---|
| 2025 | `ASAC` | 0,0070 | 0,70 % | 0,007 | `MATCH` |
| 2025 | `Mutu1` | **0,0070** | **0,07 %** | 0,0007 | `TYPO` (facteur 10) → `CORRECTED_IN_FLUTTER` |
| 2025 | `Mutu2` | 0,0099 | 0,99 % | 0,0099 | `MATCH` |
| 2025 | `Mutu3` | 0,0148 | 1,48 % | 0,0148 | `MATCH` |
| 2025 | `Mutu4` | 0,0264 | 2,64 % | 0,0264 | `MATCH` |
| 2025 | `CMP` | 0,08 | 8,00 % | 0,08 | `MATCH` |
| 2024 | `ASAC` | **0,0075** | **0,70 %** | 0,007 | `OUTDATED` → `CORRECTED_IN_FLUTTER` |
| 2024 | `Mutu1` | **0,0072** | **0,01 %** | 0,0001 | `OUTDATED` → `CORRECTED_IN_FLUTTER` |
| 2024 | `Mutu2` | **0,0122** | **0,01 %** | 0,0001 | `OUTDATED` → `CORRECTED_IN_FLUTTER` |
| 2024 | `Mutu3` | **0,0176** | **0,42 %** | 0,0042 | `OUTDATED` → `CORRECTED_IN_FLUTTER` |
| 2024 | `Mutu4` | **0,0284** | **1,36 %** | 0,0136 | `OUTDATED` → `CORRECTED_IN_FLUTTER` |
| 2023 | `ASAC` | 0,0075 | 0,75 % | 0,0075 | `MATCH` |
| 2023 | `Mutu1–4` | 0,0072 / 0,0122 / 0,0176 / 0,0284 | 0,72 / 1,22 / 1,76 / 2,84 % | identiques | `MATCH` |
| 2022 | `ASAC` | 0,0075 | 0,75 % | 0,0075 | `MATCH` |
| 2022 | `Mutu1–4` | 0,0060 / 0,0113 / 0,0166 / 0,0298 | 0,60 / 1,13 / 1,66 / 2,98 % | identiques | `MATCH` |
| 2022 | `PlafondSecu` | **10 355,50** | **11 566,88** (04/2022) · **11 284,77** (01/2022) | valeurs publiées | `OUTDATED` → `CORRECTED_IN_FLUTTER` |

**2024 est le millésime le plus dégradé du Swift** : il reconduit purement les
taux 2023. Or 2024 est une année atypique — la Mutualité y a ramené les
classes 1 et 2 à **0,01 %**, contre 0,72 % l'année précédente. Ces valeurs
surprennent ; elles sont publiées. Un référentiel qui reconduit l'année
précédente « parce que la nouvelle valeur semble absurde » manque exactement
ce genre de décision.

---

## Salaire social minimum et bornes

Les onze échéances du référentiel Flutter concordent au centime avec la table
publiée. Vérification exhaustive : `test/parametres_ccss_test.dart`, groupe
`CC2`.

| Échéance | Indice | SSM | Minimum | Maximum | Statut |
|---|---|---|---|---|---|
| 01/06/2026 | 992,24 | 2 771,33 | 2 771,33 | 13 856,63 | `MATCH` |
| 01/01/2026 | 968,04 | 2 703,74 | 2 703,74 | 13 518,68 | `MATCH` |
| 01/05/2025 | 968,04 | 2 703,74 | 2 703,74 | 13 518,68 | `MATCH` |
| 01/01/2025 | 944,43 | 2 637,79 | 2 637,79 | 13 188,96 | `MATCH` |
| 01/01/2024 | 944,43 | 2 570,93 | 2 570,93 | 12 854,64 | `MATCH` |
| 01/09/2023 | 944,43 | 2 570,93 | 2 570,93 | 12 854,64 | `MATCH` |
| 01/04/2023 | 921,40 | 2 508,24 | 2 508,24 | 12 541,18 | `MATCH` |
| 01/02/2023 | 898,93 | 2 447,07 | 2 447,07 | 12 235,34 | `MATCH` |
| 01/01/2023 | 877,01 | 2 387,40 | 2 387,40 | 11 936,98 | `MATCH` |
| 01/04/2022 | 877,01 | 2 313,38 | 2 313,38 | 11 566,88 | `MATCH` |
| 01/01/2022 | 855,62 | 2 256,95 | 2 256,95 | 11 284,77 | `MATCH` |

Le Swift ne modélise que quatre plafonds, indexés par année et par un `switch`
sur le mois pour 2023 : il ignore les échéances de février et d'avril 2023,
ainsi que celles de janvier et de mai 2025.

### Le maximum cotisable ne se calcule pas

`2 771,33 × 5 = 13 856,65`, alors que le CCSS publie **13 856,63**.

Le maximum vaut cinq fois le SSM **non arrondi** ; l'arrondi au centime
intervient une fois sur le SSM et une fois sur le plafond, jamais en cascade.
L'écart atteint deux centimes, dans les deux sens selon l'échéance.

Le test `CC2y` échouera si quelqu'un remplace un jour la valeur lue par un
produit.

---

## Constantes déclarées et jamais utilisées

| Constante Swift | Constat |
|---|---|
| `iBonus` | renseignée par l'écran, absente du moteur |
| `dTxASAC` | champ éditable, absent du moteur |
| `dTxSAT` | champ éditable, absent du moteur |
| `dCotisSecuPatr` | initialisée à 0 ; ses quatre affectations sont en commentaire |
| `iCotis`, `iTxImpot` | déclarées, jamais lues |
| `dCotisSurprime` | déclarée, jamais lue |
| `dImpotEQBT` | impôt d'équilibrage budgétaire, supprimé en 2017 |
| `bCalculCIM`, `dCIM` | interrupteur présent, crédit jamais calculé |
| `IMPIQBT`, `Minimum` | en commentaire dans chaque branche du `switch` |

Toutes ont été retirées du modèle Flutter, à l'exception de `iBonus`,
conservé pour relire les sauvegardes antérieures au facteur bonus-malus.

---

## Crédits d'impôt

| Constante | Swift | Officiel | Flutter | Statut |
|---|---|---|---|---|
| CIS, montant annuel | 600 | 600 €/an | 600 | `MATCH` |
| CIS, pente | 0,015 | 0,015 | 0,015 | `MATCH` |
| CI-CO2 2026 | 216 / 0,0054 | 216 €/an, 0,0054 | identique | `MATCH` |
| CI-CO2 2025 | 192 / 0,0048 | 192 €/an, 0,0048 | identique | `MATCH` |
| CISSM, plafond | **70** | **81** (à partir de l'année d'imposition 2025) | 81 | `OUTDATED` → `CORRECTED_IN_FLUTTER` |
| CISSM, normalisation | jours ouvrés × 8 | mensualisation 173 h | 173 h | `CORRECTED_IN_FLUTTER` |
| CIC 2023, plafond | 54,25 | 54,25 € | 54,25 | `MATCH` |
| CIC 2023, fenêtre | mois ≥ 6 | **année entière**, rétroactif | année entière | `CORRECTED_IN_FLUTTER` |
| CIC 2026, barème | structure 2023 / 2 | projet 8775 | identique | `MATCH` |
| CIC 2026, fenêtre | 06 → 12/2026 | 01/06 → 31/12/2026 | identique | `MATCH` |

---

## Synthèse

| Statut | Nombre |
|---|---|
| `MATCH` | 34 |
| `OUTDATED` | 9 |
| `TYPO` | 3 |
| `OFF_BY_ONE` | 4 |
| `IGNORED_BY_SWIFT` | 9 |

Sur les 59 constantes examinées, **25 divergent** de la source officielle dans
l'application iOS. Toutes portent la valeur publiée dans la version Flutter.

## Vérification

```bash
flutter test test/parametres_ccss_test.dart
```

Le fichier contient une transcription indépendante de la table publiée :
~120 assertions comparant chaque taux et chaque borne du référentiel à la
valeur du CCSS, exprimées en points de base pour éviter toute comparaison
entre `double`.
