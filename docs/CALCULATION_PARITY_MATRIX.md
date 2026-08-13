# Matrice de parité des calculs

**13 août 2026**

Quatre colonnes pour chaque poste : ce que fait le Swift, ce qu'affiche
Apsal, ce que produit Flutter, ce que dit la source officielle.

## Statuts

`IDENTICAL` · `BUG_IN_SWIFT` · `REGULATORY_CHANGE` · `OFFICIAL_RULE_WINS` ·
`APSAL_COMPATIBILITY` · `PENDING_LEGISLATION`

---

## Cas de référence : 3 000 €, juin 2026, classe 1, mutualité 1, bonus 0,85

| Poste | Swift | Apsal | Flutter | Officiel | Statut |
|---|---|---|---|---|---|
| Maladie soins salarié | 84,00 | 84,00 | 84,00 | 2,80 % | `IDENTICAL` |
| Maladie espèces salarié | 7,50 | 7,50 | 7,50 | 0,25 % | `IDENTICAL` |
| Pension salarié | 255,00 | 255,00 | 255,00 | 8,50 % | `IDENTICAL` |
| Dépendance | 32,30 | 32,30 | 32,30 | 1,40 % sur assiette abattue | `IDENTICAL` |
| Base imposable | 2 653,50 | 2 653,50 | 2 653,50 | multiple inférieur de 5 € | `IDENTICAL` |
| Retenue d'impôt | 190,60 | 190,60 | 190,60 | barème classe 1 | `IDENTICAL` |
| CIS | 50,00 | 50,00 | 50,00 | 600 €/an | `IDENTICAL` |
| CI-CO2 | 18,00 | 18,00 | 18,00 | 216 €/an | `IDENTICAL` |
| CIC | 10,16 | 10,16 | 10,16 | projet 8775 | `PENDING_LEGISLATION` |
| **CISSM** | **63,94** | **63,94** | **81,00** | art. 139*quater*, 81 € | `OFFICIAL_RULE_WINS` |
| Maladie soins employeur | 84,00 | 84,00 | 84,00 | 2,80 % | `IDENTICAL` |
| Maladie espèces employeur | 7,50 | 7,50 | 7,50 | 0,25 % | `IDENTICAL` |
| Pension employeur | 255,00 | 255,00 | 255,00 | 8,50 % | `IDENTICAL` |
| **Accident** | **19,50** | **19,50** | **16,58** | 0,65 % × 0,85 | `BUG_IN_SWIFT` |
| **Mutualité classe 1** | **28,50** | **28,50** | **6,90** | 0,23 % | `BUG_IN_SWIFT` |
| **Santé au travail** | **3,30** | **3,30** | **4,20** | 0,14 % | `BUG_IN_SWIFT` |
| **Cotisations patronales** | **397,80** | **397,80** | **374,18** | — | `BUG_IN_SWIFT` |
| **Coût employeur** | **3 397,80** | **3 397,80** | **3 374,18** | — | `BUG_IN_SWIFT` |

### Décisions

**CISSM — `OFFICIAL_RULE_WINS`.** Trois écarts cumulés dans le Swift :
plafond 70 € (montant 2024), normalisation sur les jours ouvrés du mois,
troncature du fictif. Les trois exemples publiés par l'ACD — 81,00 / 58,68 /
40,50 — tombent au centime avec la méthode retenue, avec aucune des variantes
Swift.

**Accident — `BUG_IN_SWIFT`.** `iBonus` est renseigné par l'écran et absent du
moteur. La note du CCSS rend le facteur impératif.

**Mutualité — `BUG_IN_SWIFT`.** `switch (iMutualite + 1)` sur une variable à
base 1. Chaque classe lit la suivante ; la classe 4 sort du tableau et ne
paie rien.

**Santé au travail — `BUG_IN_SWIFT`.** `let SAT = 0.0011` déclarée hors du
`switch` par millésime. Le taux est à 0,14 % depuis 2020, et l'écran Swift
l'affiche.

---

## Cas de référence : 4 575 €, juin 2026, classe 1, mutualité 1

Ce cas isole un défaut invisible à 3 000 € et à 5 000 € : la base imposable y
tombe dans une plage où deux tranches du barème iOS se recouvrent.

| Poste | Swift | Flutter | Officiel | Statut |
|---|---|---|---|---|
| Cotisations salariales | 528,42 | 528,42 | — | `IDENTICAL` |
| Base imposable | 4 046,58 | 4 046,58 | multiple inférieur de 5 € → 4 045 | `IDENTICAL` |
| **Retenue d'impôt** | **574,90** | **578,40** | tranche 34 % | `BUG_IN_SWIFT` |
| CISSM | 0,00 | 0,00 | brut > 3 600 € | `IDENTICAL` |
| CIS | 31,38 | 31,38 | — | `IDENTICAL` |
| CI-CO2 | 11,30 | 11,30 | — | `IDENTICAL` |
| CIC | 21,82 | 21,82 | projet 8775 | `PENDING_LEGISLATION` |
| Dépendance | 54,35 | 54,35 | — | `IDENTICAL` |
| **Salaire net** | **3 481,83** | **3 478,33** | — | `BUG_IN_SWIFT` |
| Cotisations patronales | 606,65 | 575,09 | — | `BUG_IN_SWIFT` |
| Coût employeur | 5 181,65 | 5 150,09 | — | `BUG_IN_SWIFT` |

### La retenue d'impôt — `BUG_IN_SWIFT`

Base arrondie : 4 045 €. Deux blocs `if` **indépendants** du fichier
`BaremeImpot.swift` s'exécutent l'un après l'autre :

```swift
if (x > 4015 && x <= 4210) { pourcentage = 34; mntdeductible = 834.625; }
if (x > 3955 && x <= 4400) { pourcentage = 36; mntdeductible = 918.825; }
```

Le second écrase le premier. La tranche à 34 % est **inaccessible**.

```
iOS      4045 × 0,36 − 918,825 = 537,375  → ×1,07 → 574,90
Flutter  4045 × 0,34 − 834,625 = 540,675  → ×1,07 → 578,40
```

**La preuve tient dans le fichier Swift lui-même.** Un barème progressif est
continu à ses bornes :

```
4210 × 0,34 − 834,625 = 596,775
4210 × 0,36 − 918,825 = 596,775
```

Les deux tranches se raccordent exactement en 4 210. C'est donc là que la
tranche à 36 % commence, et non à 3 955.

Le recouvrement produit par ailleurs une **décroissance** de l'impôt : à une
base de 4 015 € l'iOS retient 530,55 €, à 4 020 € il retient 528,38 €. Gagner
5 € de plus fait payer 2 € de moins — ce qu'aucun barème progressif ne permet.

L'écart joue en faveur du salarié : l'iOS sous-impose de 3,50 € sur toute la
plage 4 015 – 4 210, et de façon analogue sur 4 210 – 4 400, où la tranche à
38 % écrase celle à 36 %.

Verrouillé par `test/bareme_monotonie_test.dart`, groupes `BM1` à `BM3`.

---

## Crédit conjoncturel, par date, brut 5 000 €

| Date | Swift | Flutter, avant | Flutter | Officiel | Statut |
|---|---|---|---|---|---|
| 06/2022 | 0 | 22,00 | 0 | aucun dispositif | `OFFICIAL_RULE_WINS` |
| 03/2023 | 0 | 22,00 | **44,00** | loi 05/07/2023, rétroactive | `OFFICIAL_RULE_WINS` |
| 08/2023 | 44,00 | 22,00 | 44,00 | barème plein | `IDENTICAL` |
| 06/2024 | 0 | 22,00 | 0 | aucun dispositif | `OFFICIAL_RULE_WINS` |
| 06/2025 | 0 | 22,00 | 0 | aucun dispositif | `OFFICIAL_RULE_WINS` |
| 03/2026 | 0 | 22,00 | 0 | hors fenêtre du projet | `OFFICIAL_RULE_WINS` |
| 08/2026 | 22,00 | 22,00 | 22,00 | projet 8775 | `PENDING_LEGISLATION` |

La colonne « Flutter, avant » montre l'effet du défaut corrigé : le crédit
était versé partout.

---

## Paramètres 2026

| Paramètre | Swift | Flutter | Officiel | Statut |
|---|---|---|---|---|
| Accident, base | 0,65 % | 0,65 % | 0,65 % | `IDENTICAL` |
| Bonus-malus | ignoré | appliqué | impératif | `BUG_IN_SWIFT` |
| Mutualité 1 | 0,23 % lue en 2 | 0,23 % | 0,23 % | `BUG_IN_SWIFT` |
| Mutualité 4 | 0,0267, et lue nulle | 0,0266 | 2,66 % | `BUG_IN_SWIFT` |
| Santé au travail | 0,11 % | 0,14 % | 0,14 % | `BUG_IN_SWIFT` |
| Pension totale | 17 % | 17 % | 17 % | `IDENTICAL` |
| Plafond ≥ 06/2026 | 13 856,65 | 13 856,63 | 13 856,63 | `BUG_IN_SWIFT` |
| SSM ≥ 06/2026 | 2 771,33 | 2 771,33 | 2 771,33 | `IDENTICAL` |

---

## Compatibilité maintenue

| Comportement | Statut | Raison |
|---|---|---|
| Troncature au millième | `APSAL_COMPATIBILITY` | effet prouvé nul sur 4,5 M de combinaisons |
| CIE non ajouté au net | `APSAL_COMPATIBILITY` | aucune source consultée ne tranche |
| Mode `apsal` par défaut | `APSAL_COMPATIBILITY` | basculer en strict changerait tous les résultats livrés |
