# Matrice de conformité réglementaire

**13 août 2026**

Chaque règle du moteur, son texte, sa validité, son emplacement et ses tests.

## Statuts

| Statut | Signification |
|---|---|
| `LEGAL_CONFIRMED` | texte promulgué, lu à la source |
| `OFFICIAL_ADMINISTRATIVE_RULE` | règle publiée par l'ACD ou le CCSS |
| `PENDING_LEGISLATION` | projet non promulgué |
| `APSAL_LEGACY_COMPAT` | comportement hérité, conservé délibérément |
| `INFERENCE` | déduction raisonnée, signalée |
| `UNCONFIRMED` | repris sans source vérifiée |

**Objectif de clôture : aucune règle critique en `UNCONFIRMED`.** Atteint.

---

## Cotisations sociales

| Règle | Formule | Validité | Source | Code | Tests | Statut |
|---|---|---|---|---|---|---|
| Maladie soins | 2,80 % + 2,80 % | 2022 → | CCSS | `parametres_paie.dart` | `CC1` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Maladie espèces | 0,25 % + 0,25 % | 2022 → | CCSS | idem | `CC1` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Pension | 8,00 % ×2 puis 8,50 % ×2 au 01/01/2026 | 2022 → | CCSS | idem | `CC1` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Dépendance | 1,40 % sur assiette abattue | 2022 → | CCSS | idem | `AB1`-`AB3` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Abattement dépendance | quart du SSM, valeur publiée prioritaire | 2022 → | CCSS, « Assiettes de cotisation » | `abattementDependanceComplet` | `AB2` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Accident | base × facteur bonus-malus | 2022 → | CCSS, note de table ; AAA | `tauxAccident` | `ACC_BONUS_*` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Facteurs bonus-malus | 0,85 / 1,00 / 1,10 / 1,30 / 1,50 | — | AAA, RGD 08/02/2016 | `FacteurBonusMalus` | `X5`, `CC3` | `LEGAL_CONFIRMED` |
| Mutualité, 4 classes | 0,23 / 0,95 / 1,56 / 2,66 % en 2026 | annuel | CCSS | idem | `CC1`, `MUTU_REG_*` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Nouvel affilié en classe 2 | — | — | statuts de la Mutualité, art. 6 | `tauxMutualiteNouvelAffilie` | `CC4d`, `MUTU_REG_06` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Santé au travail | 0,14 % depuis 2020 | 2022 → | CCSS | idem | `CC1`, `SAT_2026` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Minimum cotisable | SSM, proratisé au temps partiel | 2022 → | CCSS | `_minimumCotisable` | `O4` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Maximum cotisable | valeur publiée, **jamais calculée** | 2022 → | CCSS | `parametres_paie.dart` | `CC2`, `CC2y` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Matrice élément × branche | 42 cellules | — | CCSS, « Overview of elements to declare » | `MatriceAssiettesCcss` | `CM`, `CR` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Troncature au millième | avant arrondi au centime | — | — | `montantCotisation` | `AC` | `APSAL_LEGACY_COMPAT` — effet prouvé nul |

## Fiscalité

| Règle | Formule | Validité | Source | Tests | Statut |
|---|---|---|---|---|---|
| Barèmes de retenue | par classe et millésime | 2017 → 2026 | ACD | 1 327 points | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Base imposable | multiple inférieur de 5 € | — | RGD 09/01/1974 | groupe Z | `LEGAL_CONFIRMED` |
| Retenue mensuelle | multiple inférieur de 0,10 € | — | RGD 09/01/1974 | groupe Z | `LEGAL_CONFIRMED` |
| Crédits | cent supérieur | — | ACD | groupe Z | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Absence de fiche | `max(barème cl. 1 ; 33 % du semi-net)` | — | ACD, « Pourquoi avoir besoin d'une fiche » | `NF01`-`NF08` | `OFFICIAL_ADMINISTRATIVE_RULE` |
| Ordre `max` / arrondi | indifférent — monotonie | — | démonstration | `NF07` | `LEGAL_CONFIRMED` |
| Rémunérations non périodiques | barème séparé, daté | 2025 → | Mémorial A n° 590 du 24/12/2024 | `NP`, `NB`, `NM` | `OFFICIAL_ADMINISTRATIVE_RULE` — transcription partielle |

## Crédits d'impôt

| Règle | Validité | Source | Tests | Statut |
|---|---|---|---|---|
| CIS | permanent | art. 139*bis* L.I.R. ; ACD 2026 | `F`, `CQ` | `LEGAL_CONFIRMED` |
| CISSM | permanent, 81 € depuis l'année d'imposition 2025 | art. 139*quater* L.I.R. | 3 exemples ACD | `LEGAL_CONFIRMED` |
| CI-CO2 | 2024 → | art. 154*quinquies* L.I.R. | `F`, `CQ` | `LEGAL_CONFIRMED` |
| Annualisation CIS / CI-CO2 | 2025 → | circulaire L.I.R. 154*quater*/1 du 12/03/2025 | `CQ1`-`CQ4`, 36 points | `OFFICIAL_ADMINISTRATIVE_RULE` |
| CIE | 01 → 03/2023 | dispositif arrêté | groupe T | `OFFICIAL_ADMINISTRATIVE_RULE` |
| CIC 2023 | année 2023 entière | loi du 05/07/2023 ; ACD | `CIC_2023_OFFICIAL` | `LEGAL_CONFIRMED` |
| CIC 2026 | 01/06 → 31/12/2026 | projet n° 8775 | `CIC_2026_PROJET` | `PENDING_LEGISLATION` |
| AMVP | année d'imposition 2026 → | art. 129*g* L.I.R., loi du 19/12/2025, Mémorial A n° 623 | `AMVP01`-`AMVP10` | `LEGAL_CONFIRMED` |
| CIM | — | art. 154*ter* L.I.R. | — | **non implémenté** |

## Points restant ouverts

| Sujet | Statut | Effet |
|---|---|---|
| CIE ajouté au net ou non | `UNCONFIRMED` | aucun sur 2024-2026 |
| Statut du CIC 2023 période par période | résolu — `LEGAL_CONFIRMED` | — |
| Barème non périodique, transcription complète | partielle | limite le champ couvert, ne fausse rien |

Aucune règle **critique** n'est en `UNCONFIRMED`. Les deux points restants
n'affectent pas un calcul ordinaire.

Détail : [`open-questions.md`](open-questions.md).
