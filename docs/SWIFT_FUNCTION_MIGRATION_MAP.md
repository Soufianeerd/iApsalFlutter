# Correspondance des fonctions Swift

**13 août 2026**

Corpus analysé, version du 13/08/2026 : `CalculSalaire.swift`, `Calcul.swift`,
`Salaire.swift`, `clsMaths.swift`, `Impots.swift`, `BaremeImpot.swift`,
`Brut_Net.swift`, `Net_Brut.swift`, `Resultat.swift`, `Infos.swift`,
`APropos.swift`, `Extensions.swift`, `AppDelegate.swift`.

Statuts : `PARITE` · `CORRIGE` · `ABSENT` · `AJOUT`

---

## Moteur

| Fonction Swift | Fichier | Équivalent Flutter | Statut | Différence et raison |
|---|---|---|---|---|
| `CalculSalaire(voSalaire:)` | `CalculSalaire.swift` | `CalculSalaire._calculSalaire` | `CORRIGE` | assiettes différenciées par branche ; bonus-malus appliqué ; taux 2024-2026 corrigés |
| `CalculCotis(dMntCotisable:Taux:)` | `CalculSalaire.swift:300` | `ClsMaths.montantCotisation` | `CORRIGE` | arithmétique entière : le flottant décidait le dernier centime une ligne sur 167 |
| `CalculCISSM(...)` | `CalculSalaire.swift:310` | `CalculSalaire._calculCISSM` | `CORRIGE` | plafond 81 € et non 70 ; mensualisation 173 h et non jours ouvrés ; pas de troncature du fictif |
| `HMC_Secu(Annee:Mois:)` | `CalculSalaire.swift:680` | — | `ABSENT` | comptait les jours ouvrés du mois pour normaliser le CISSM. Sans fondement dans l'art. 139*quater* |
| `CalculCI(dMntBrut:Annee:)` | `CalculSalaire.swift` | `CalculSalaire._calculCI` | `PARITE` | — |
| `CalculCICO2(dMntBrut:Annee:)` | `CalculSalaire.swift:345` | `CalculSalaire._calculCICO2` | `PARITE` | — |
| `CalculCIC(dMntBrut:)` | `CalculSalaire.swift` | `BaremeCic.plein2023` | `CORRIGE` | fenêtre : année 2023 entière, rétroactivité ACD, et non `iMois >= 6` |
| `CalculCIC_2026(dMntBrut:)` | `CalculSalaire.swift` | `BaremeCic.demi2026` | `PARITE` | barème identique aux huit bornes |
| `CalculCIE(dMntBrut:)` | `CalculSalaire.swift` | `CalculSalaire._calculCIE` | `PARITE` | — |
| `CalculBrutNet(voSalaire:)` | `Calcul.swift` | `CalculSalaire.calculBrutNet` | `PARITE` | — |
| `CalculNetBrut(voSalaire:)` | `Calcul.swift` | `CalculSalaire.rechercherBrutPourNet` | `CORRIGE` | dichotomie au centime au lieu d'une montée par paliers ; revérification du résultat |
| `PartsTrav()` | `Salaire.swift:101` | `Salaire.partsTrav` | `PARITE` | — |
| `PartsPtronales()` | `Salaire.swift:105` | `Salaire.cotisationsPatronales` | `CORRIGE` | mêmes postes ; `dCotisSecuPatr`, toujours nul côté Swift, retiré |
| `CoutPtronales()` | `Salaire.swift:109` | `Salaire.coutEmployeur` | `PARITE` | — |

## Arrondis

| Fonction Swift | Équivalent | Statut | Différence |
|---|---|---|---|
| `myRound(dbVal:nPlaces:)` | `ClsMaths.myRound` | `PARITE` | comportement identique, vérifié sur 2,4 M de valeurs |
| `RoundUP(dbVal:Decplace:)` | `ClsMaths.roundUP` | `CORRIGE` | ajoutait un centime aux montants tombant pile sur un centime |
| — | `ClsMaths.planchierCinqEuros` | `AJOUT` | multiple inférieur de 5 €, explicite |
| — | `ClsMaths.planchierDixCentimes` | `AJOUT` | multiple inférieur de 0,10 €, explicite |
| — | `ClsMaths.montantCotisation` | `AJOUT` | arithmétique entière |

## Fiscalité

| Fonction Swift | Équivalent | Statut | Différence |
|---|---|---|---|
| `Impots.calculImpot()` | `Impots.calculImpot` | `PARITE` | — |
| `BaremeImpot` | `BaremeImpot` | `CORRIGE` | onze bornes fausses, dont une absorbant deux tranches |

## Interface

| Élément Swift | Équivalent | Statut | Différence |
|---|---|---|---|
| `Brut_Net.swift` | `brut_net_page.dart` | `CORRIGE` | quatre champs sans effet retirés ; taux accident en lecture seule |
| `Net_Brut.swift` | `net_brut_page.dart` | `CORRIGE` | idem |
| `Resultat.swift` | `resultat_page.dart` | `CORRIGE` | parts salariales et patronales séparées ; coût employeur ; avertissements |
| `Infos.swift` | `infos_page.dart` | `PARITE` | — |
| `APropos.swift` | `apropos_page.dart` | `PARITE` | — |
| `videosList.swift` | — | `ABSENT` | vidéos d'aide, non migrées |

## Ajouts sans équivalent Swift

| Composant | Objet |
|---|---|
| `ReferentielParametres` | onze périodes datées au lieu de constantes par année |
| `MatriceAssiettesCcss` | 42 cellules de la matrice officielle |
| `ReferentielCic` | fenêtres de validité du crédit conjoncturel |
| `MoteurAnnualisationCredits` | circulaire 154*quater* |
| `AbattementMaintienVieProfessionnelle` | art. 129*g*, dispositif 2026 |
| `RetenueSansFiche` | barème classe 1 et plancher de 33 % |
| `BaremeNonPeriodique` | rémunérations non périodiques |
| `ValidationEntrees` | refus explicite des saisies invalides |
| `ModeMoteur` | distinction entre texte promulgué et projet |

## Défauts Swift non reproduits

| Défaut | Où | Décision |
|---|---|---|
| `switch (iMutualite + 1)` | `CalculSalaire.swift:207` | non reproduit — chaque classe paierait le tarif de la suivante, la classe 4 rien |
| `iBonus` jamais lu | `CalculSalaire.swift` | non reproduit — le facteur est appliqué |
| `SAT = 0.0011` hors du `switch` | `CalculSalaire.swift:28` | non reproduit — 0,14 % depuis 2020 |
| `Mutu4 = 0.0267` | `CalculSalaire.swift:43` | non reproduit — le CCSS publie 2,66 % |
| `PlafondSecu = 13856.65` | `CalculSalaire.swift:51` | non reproduit — le CCSS publie 13 856,63 € |
| Taux 2024 reconduits de 2023 | `CalculSalaire.swift:62-67` | non reproduit |
| CIC 2023 limité à `iMois >= 6` | `CalculSalaire.swift` | non reproduit — rétroactivité confirmée par l'ACD |
| CISSM plafonné à 70 € | `CalculSalaire.swift:319` | non reproduit — 81 € depuis l'année d'imposition 2025 |
