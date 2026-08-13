# Crédits d'impôt — chronologie

**13 août 2026**

Un crédit d'impôt est un dispositif **daté**. Le défaut le plus coûteux
rencontré pendant la migration venait d'avoir traité l'un d'eux comme une
règle permanente : le crédit conjoncturel était versé sur les onze périodes du
référentiel, alors qu'il n'existe que sur deux fenêtres.

D'où cette règle, appliquée à tous les crédits sans exception : **aucune règle
ne dépend d'un `if (annee >= …)` approximatif.** Chacune porte ses dates.

## Statuts

| Statut | Signification |
|---|---|
| `LEGAL_CONFIRMED` | texte promulgué, lu à la source |
| `OFFICIAL_ADMINISTRATIVE_RULE` | règle publiée par l'ACD ou le CCSS |
| `PENDING_LEGISLATION` | projet ou proposition, non promulgué |
| `UNCONFIRMED` | comportement repris sans source vérifiée |

---

## Vue chronologique

```
2022        2023              2024      2025      2026
 │           │                 │         │         │  01   06        12
 │           │                 │         │         │   │    │         │
CIS ─────────────────────────────────────────────────────────────────────►  permanent
CISSM ───────────────────────────────────────────────────────────────────►  permanent
CI-CO2                    ├──────────────────────────────────────────────►  depuis 2024
CIE      ├──┤ (jan–mars 2023)
CIC      ····├──────────────┤ (année 2023 entière)      ┊    ├─────────┤   projet 8775
AMVP                                                     ├───────────────►  depuis 2026
CIM      (jamais implémenté)
```

---

## Table

| Crédit | Début | Fin | Formule | Statut | Source |
|---|---|---|---|---|---|
| **CIS** — crédit d'impôt salarié | permanent | — | 600 €/an ; dégressif de 40 000 à 80 000 € de brut annuel présumé, pente 0,015 | `LEGAL_CONFIRMED` | art. 139*bis* L.I.R. ; ACD, « CIS et CI-CO2 salarié à partir de l'année d'imposition 2026 » |
| **CISSM** — salaire social minimum | permanent | — | 81 €/mois entre 1 800 et 3 000 € de brut mensuel fictif ; dégressif jusqu'à 3 600 € ; 70 € jusqu'à l'année d'imposition 2024 | `LEGAL_CONFIRMED` | art. 139*quater* L.I.R., texte coordonné au 01/01/2026 |
| **CI-CO2** | 01/01/2024 | — | 2024-2025 : 192 €/an, pente 0,0048 · 2026 : 216 €/an, pente 0,0054 | `LEGAL_CONFIRMED` | art. 154*quinquies* L.I.R. ; ACD, millésime 2026 |
| **CIE 2022** — énergie | 01/07/2022 | 31/12/2022 | 84 €/mois de 78 à 3 667 € ; dégressif jusqu'à 8 334 € | `LEGAL_CONFIRMED` | art. 154*septies* L.I.R. ; ACD, « CIE pour l'année d'imposition 2022 » |
| **CIE 2023** — énergie | 01/01/2023 | 31/03/2023 | barème identique | `LEGAL_CONFIRMED` | art. 154*septies* L.I.R. |
| **CIC 2023** — conjoncturel | 01/01/2023 | 31/12/2023 | barème plein, plafond 54,25 €/mois | `LEGAL_CONFIRMED` | loi du 5 juillet 2023 ; ACD, « Crédit d'impôt conjoncture salarié » |
| **CIC 2026** — conjoncturel | 01/06/2026 | 31/12/2026 | structure 2023 divisée par deux, plafond 27,13 €/mois | `PENDING_LEGISLATION` | projet de loi n° 8775, déposé le 22/07/2026, « en commission » au 13/08/2026 |
| **AMVP** — maintien dans la vie professionnelle | année d'imposition 2026 | — | abattement de revenu imposable, 750 €/mois et 9 000 €/an au maximum | `LEGAL_CONFIRMED` | art. 129*g* L.I.R., loi du 19/12/2025, Mémorial A n° 623 |
| **CIM** — monoparental | — | — | **non implémenté** | — | art. 154*ter* L.I.R. — formule non transcrite |

---

## Les deux CIC ne sont pas le même dispositif

C'est le point sur lequel il est le plus facile de se tromper, et le plus
coûteux.

| | CIC 2023 | CIC 2026 |
|---|---|---|
| Texte | loi du 5 juillet 2023 | projet de loi n° 8775 |
| Force juridique | promulgué | **en commission** |
| Fenêtre | année d'imposition 2023 entière | 01/06/2026 → 31/12/2026 |
| Tranche 4 600 – 9 500 € | 44 € | 22 € |
| Tranche 9 925 – 14 175 € | 48 € | 24 € |
| Plafond | 54,25 € | 27,13 € |
| Mode `legal` | appliqué | **écarté**, avec explication |
| Mode `apsal` | appliqué | appliqué, avec avertissement |

Le barème 2026 est la moitié exacte du barème 2023, tranche par tranche —
c'est ainsi que le projet 8775 l'écrit, en divisant chaque expression par
deux. Cette parenté rend la confusion facile ; elle ne les rend pas
interchangeables.

### Rétroactivité de 2023

L'ACD précise que les crédits dus au titre de **janvier à juillet 2023**
devaient être bonifiés au plus tard fin août 2023. Le dispositif couvre donc
l'année entière, quelle que soit la date du vote.

L'application iOS conditionne le calcul à `iMois >= 6` et prive le salarié de
cinq mois. Le comportement n'est pas reproduit — voir le test
`CIC_LEGACY_2023_MOIS_1_A_5`.

---

## Le crédit d'impôt monoparental

Le CIM figurait comme interrupteur sur les deux écrans de l'application
Flutter, comme il figure sur l'écran iOS. Dans les deux cas, `dCIM` n'est
jamais alimenté : l'interrupteur ne fait rien.

Il a été retiré plutôt que laissé en place. Le dispositif est réel — art.
154*ter* L.I.R. — mais aucune formule n'a été transcrite depuis une source
officielle, et afficher un contrôle inerte laisse croire au contraire.

Les champs `bCalculCIM` et `dCIM` restent dans le modèle, et l'affichage
conditionnel `if (dCIM > 0)` est conservé : implémenter le crédit suffira à
le faire apparaître.

---

## Ajouter un crédit

1. Déterminer ses **bornes de validité** avant sa formule. Un crédit sans
   dates n'entre pas dans le moteur.
2. Créer un référentiel daté sur le modèle de `ReferentielCic` — pas un
   drapeau porté par la période de paie.
3. Qualifier sa force juridique. Un projet de loi se déclare
   `StatutDisposition.projet` et n'est appliqué qu'en mode `apsal`, avec
   avertissement.
4. Citer le texte dans le champ `source`, assez précisément pour qu'un juriste
   le retrouve. Un test vérifie que ce champ n'est pas vague.
5. Écrire la matrice temporelle **avant** le barème : une ligne de test par
   année couverte et par année exclue.
6. Ajouter les bornes de tranches comme points de test, y compris les valeurs
   exactes de changement de tranche.

---

## Vérification

```bash
flutter test test/cic_temporel_test.dart
flutter test test/annualisation_credits_test.dart
flutter test test/fiche_retenue_test.dart
```
