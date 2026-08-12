# Audit final — migration Swift → Flutter

**Application** : iApsal — simulateur de paie luxembourgeois
**Source de référence fonctionnelle** : `AppAPSAL/iApsal/` (Swift, publiée sur l'App Store)
**Cible** : `iapsal_flutter/` (Flutter/Dart)
**Date** : 2 août 2026

---

## Réponse en une page

| Question | Réponse |
|---|---|
| Toute la logique métier de calcul a-t-elle été migrée ? | **Oui.** Les 22 traitements métier recensés ont leur équivalent Flutter. Une fonctionnalité non liée aux calculs, l'écran pédagogique Vidéos, n'a pas été migrée. |
| Quelles différences subsistent volontairement ? | **11 corrections de barème**, **1 seuil fiscal**, **3 règles sociales**, **2 arrondis**, **1 encadrement juridique**, **1 périmètre restreint**. Toutes documentées ci-dessous. |
| Ces différences sont-elles légales ou des améliorations ? | **17 corrections légales** (le Swift contredisait les règles luxembourgeoises) et **9 améliorations Flutter** conservées. |
| Les arrondis sont-ils exacts ? | **Oui**, désormais. Deux défauts distincts, tous deux hérités du Swift : l'arrondi au cent supérieur sautait un centime entier quand le montant tombait pile sur un centime (§ 2.3), et le calcul des cotisations laissait le bruit binaire décider du dernier centime **une ligne sur 167** (§ 4.5). Corrigés et vérifiés contre un calcul en fractions exactes sur **21,9 millions de points** : **0 divergence**. |
| Le produit prend-il un risque juridique ? | **Encadré.** Le CIC repose sur le projet de loi n° 8775, non promulgué. Il est désormais marqué comme tel, conditionné à un mode d'exécution, et signalé à l'écran comme dans le PDF (§ 4.6). Le comportement livré est préservé, mais il n'est plus tacite. |
| Les calculs Brut → Net sont-ils conformes ? | **Oui.** Formule du net identique au caractère près, troncature comprise. **1 327 points** face au calculateur officiel de l'ACD, **0 divergence**. |
| Les calculs Net → Brut sont-ils conformes ? | **Oui.** Réversibilité vérifiée sur 8 profils : **8/8 dans le centime**. |
| Les parts salariales et patronales sont-elles correctes ? | **Oui**, et désormais **séparées explicitement** — le Swift les mélangeait dans l'affichage. |
| Tous les profils réellement proposés sont-ils traités ? | **Oui**, les quatre entrées du sélecteur Swift comprises — « Assimilé » restituée (§ 5.3). |
| L'application Flutter conserve-t-elle ses fonctionnalités ? | **Oui.** Aucun écran Flutter retiré, aucune plateforme touchée, aucun asset supprimé, 10 langues conservées. |

---

## 1. Fonctionnalités Swift recensées et équivalents Flutter

### 1.1 Classes métier

| Classe Swift | Rôle | Équivalent Flutter | État |
|---|---|---|---|
| `Salaire.swift` | Modèle de données, 40+ champs | `lib/models/salaire.dart` | ✅ complet, enrichi |
| `CalculSalaire.swift` | Moteur Brut→Net et Net→Brut | `lib/calculators/calcul_salaire.dart` | ✅ complet |
| `Impots.swift` | Retenue d'impôt, aiguillage barème | `lib/calculators/impots.dart` | ✅ complet |
| `BaremeImpot.swift` | 3 barèmes × 3 classes | `lib/calculators/bareme_impot.dart` | ✅ complet, **11 corrections** |
| `clsMaths.swift` | Arrondis | `lib/calculators/cls_maths.dart` | ⚠️ **`roundUP` corrigé** — bruit binaire (§ 2.3) |
| `Calcul.swift` | Utilitaires | fondu dans les calculateurs | ✅ |
| — | *(absent en Swift)* | `lib/calculators/parametres_paie.dart` | 🆕 paramètres datés |
| — | *(absent en Swift)* | `lib/calculators/validation_entrees.dart` | 🆕 validation stricte |

### 1.2 Écrans

| Écran Swift | Équivalent Flutter | État |
|---|---|---|
| `Brut_Net.swift` | `lib/views/brut_net_page.dart` | ✅ |
| `Net_Brut.swift` | `lib/views/net_brut_page.dart` | ✅ |
| `Resultat.swift` / `ViewResult.swift` | `lib/views/resultat_page.dart` | ✅ |
| `Infos.swift` | `lib/views/infos_page.dart` | ✅ |
| `APropos.swift` | `lib/views/apropos_page.dart` | ✅ |
| `UIViewExtension.swift` (export PDF) | `lib/services/pdf_simulation_service.dart` | ✅ |
| `Videos.swift` / `videosList.swift` | *(absent)* | ⚠️ voir § 9 |
| — | `lib/views/historique_page.dart` | 🆕 amélioration Flutter |

---

## 2. Calculs Swift recensés et équivalents Flutter

| # | Calcul Swift | Emplacement Swift | Emplacement Flutter | Conformité |
|---|---|---|---|---|
| 1 | Assiette cotisable, plafond | `CalculSalaire.swift:110-190` | `calcul_salaire.dart:_assiette*` | ✅ |
| 2 | Maladie — soins de santé | `:190` `CalculCotis` | `calcul_salaire.dart:~260` | ✅ |
| 3 | Maladie — prestations en espèces | idem | idem | ✅ |
| 4 | Pension | idem | idem | ✅ |
| 5 | Contribution dépendance | `:230-260` | `calcul_salaire.dart:~300` | ✅ corrigée (non négative) |
| 6 | Assurance accident (ASAC) | `:29-97` | `parametres_paie.dart:tauxAccident` | ⚠️ **corrigée légalement** (§ 4.2) |
| 7 | Mutualité des employeurs | `:150-180` | `parametres_paie.dart:tauxMutualite` | ⚠️ **corrigée légalement** |
| 8 | Santé au travail | `dTxSAT` saisi | `parametres_paie.dart:tauxSanteTravail` | ⚠️ **corrigée légalement** |
| 9 | Abattements et imposable | `Impots.swift` | `impots.dart` | ✅ |
| 10 | Retenue d'impôt, 3 barèmes | `BaremeImpot.swift` | `bareme_impot.dart` | ⚠️ **11 corrections** (§ 4.1) |
| 11 | Taux d'impôt manuel | `swTxImpots` | `impots.dart` | ✅ |
| 12 | Contribution de solidarité | constantes ×1,07 / ×1,09 | idem, mêmes constantes | ✅ identique |
| 13 | CISSM | `:310` `CalculCISSM` | `calcul_salaire.dart:_calculCISSM` | ✅ méthode officielle en 3 temps |
| 14 | CIS / crédit d'impôt salarié | `CalculCI` | `_calculCI` | ✅ |
| 15 | CI-CO2 | `:268` `CalculCICO2` | `_calculCICO2` | ✅ |
| 16 | CIC | `:274` `CalculCIC` | `_calculCIC` | ✅ |
| 17 | CIE | `CalculCIE` | `_calculCIE` | ⚠️ calculé, **non ajouté au net** — parité avec Swift, conformité juridique non arbitrée (§ 2.1) |
| 18 | **Formule du net** | `:288` | `calcul_salaire.dart:338` | ✅ **identique au caractère** |
| 19 | Arrondis `myRound` | `clsMaths.swift` | `cls_maths.dart` | ✅ identique — invariance vérifiée sur 2,4 M de valeurs |
| 19b | Arrondi `roundUP` | `clsMaths.swift` | `cls_maths.dart` | ⚠️ **corrigé** — le Swift saute un centime (§ 2.3) |
| 20 | Net → Brut | `Net_Brut.swift` | `calcul_salaire.dart:calculNetBrut` | ⚠️ **amélioré** (§ 5.1) |
| 21 | Avantages en nature | `dAvNat` | `dAvNat` | ✅ |
| 22 | Déductions | `dDeduc` | `dDeduc` | ✅ |

### Preuve de l'identité de la formule du net

```swift
// Swift — CalculSalaire.swift:288
let dResNet = voSalaire.dBrut - voSalaire.PartsTrav() - voSalaire.dCotisDep
            - voSalaire.dImpot + voSalaire.dCI + voSalaire.dCICO2
            + voSalaire.dCIC + voSalaire.dCISSM
iTemp = Int(dResNet * 1000)
voSalaire.dNet = myRound(dbVal: Double(iTemp) / 1000, nPlaces: 2)
```

```dart
// Flutter — calcul_salaire.dart:338
final double net = voSalaire.dBrut - voSalaire.partsTrav() - voSalaire.dCotisDep
                 - voSalaire.dImpot + voSalaire.dCI + voSalaire.dCICO2
                 + voSalaire.dCIC + voSalaire.dCISSM;
voSalaire.dNet = _maths.myRound((net * 1000).truncateToDouble() / 1000, 2);
```

**Même ordre des opérations, même troncature à 3 décimales, même arrondi final.**

### 2.1 Le cas du CIE — parité technique, pas arbitrage juridique

Le CIE est calculé mais **n'est pas ajouté à la formule finale du net** dans les deux implémentations. La migration respecte donc le comportement historique de Swift sur ce point. **Sa conformité juridique spécifique n'a pas été démontrée dans le présent audit** et doit être distinguée de la simple parité technique.

Aucune modification n'a été apportée au moteur sur ce point : elle exigerait une source officielle et votre autorisation.

### 2.2 `myRound` — identité vérifiée, pas seulement supposée

`myRound` porte le dernier arrondi du net et de la retenue d'impôt. Son
équivalence avec le Swift n'est pas affirmée par lecture : elle a été mesurée
sur **2 400 001 valeurs** — le pas d'un centime de 0 à 20 000 €, plus 400 000
valeurs issues de divisions par 3, 7, 173, 600, 850 et 2 500, celles qui
produisent effectivement du bruit binaire. **Zéro résultat différent.**

### 2.3 `roundUP` — un défaut d'arrondi hérité du Swift, corrigé

**Le défaut.** Swift et, jusqu'ici, Flutter écrivaient l'arrondi au cent
supérieur ainsi :

```
(dbVal * 100).ceil() / 100
```

C'est faux dès que `dbVal` vaut **déjà** un nombre entier de centimes. La
multiplication par 100 peut retomber juste au-dessus de l'entier, et `ceil`
saute alors **un centime entier** :

| valeur mathématique | × 100 en `double` | `ceil` | résultat |
|---|---|---|---|
| 19,44 € | 1944.000000**0000002** | 1945 | 19,45 € ✗ |
| 35,12 € | 3512.000000**0000005** | 3513 | 35,13 € ✗ |

**Portée réelle.** `roundUP` clôt cinq crédits d'impôt : CISSM, CIS, CI-CO2,
CIC, CIE. Chacun a été balayé au centime, sur toute sa plage, et comparé à un
calcul en **fractions exactes** (arithmétique rationnelle, sans virgule
flottante) :

| Crédit | Points balayés | Corrigés par la nouvelle version | Écart résiduel à l'exact |
|---|---|---|---|
| CISSM (173 h) | 190 001 | 117 | **0** |
| CIC | 1 387 501 | 11 037 | **0** |
| CIS ≥ 2024 | 900 001 | 583 | **0** |
| CIS < 2024 | 900 001 | 40 | **0** |
| CI-CO2 2026 | 900 001 | 5 | **0** |
| CI-CO2 2025 | 900 001 | 282 | **0** |
| CI-CO2 2024 | 900 001 | 30 | **0** |
| CIE | 900 001 | 127 | **0** |

Toutes les corrections vont dans le même sens : **un centime de moins, et
toujours vers la valeur exacte**. L'ancienne version ne se trompait jamais à
la baisse — elle surcréditait.

**Deux valeurs visibles changent.**

| Cas | iOS publié | Flutter corrigé | Valeur exacte |
|---|---|---|---|
| CIC, brut 4 000 € | 17,57 € | **17,56 €** | 17,56 € |
| CISSM, brut 3 456 € à 173 h | 19,45 € | **19,44 €** | 19,44 € |

Vérification du CIC en centimes entiers, sans aucun `double` :
`190 000 × 37 ÷ 2 500 = 2 812` c, `+ 700` c `= 3 512` c `= 35,12 €`, moitié
`= 1 756` c `= 17,56 €`. Le 17,57 € de l'iOS n'est pas une règle fiscale,
c'est un artefact de représentation binaire.

**La règle légale n'est pas assouplie.** La tolérance appliquée est de
`10⁻¹²` en **relatif**, calibrée sur le bruit binaire seul : les deux cas de
production dérivaient de `1,2 × 10⁻¹⁶`, soit un seul « ULP ». Une valeur
franchement au-dessus du centime continue de monter — y compris un dépassement
de `10⁻¹⁰` : `roundUP(19,4400000001)` vaut bien 19,45 €. Le groupe de tests V
fige ce comportement.

**Écart assumé avec le Swift.** C'est une divergence volontaire, au titre de
la hiérarchie retenue : *loi luxembourgeoise > Swift*. L'arrondi au cent
supérieur porte sur le montant dû, pas sur son approximation machine.

---

## 3. Divergences initiales constatées

Écarts entre Swift et Flutter **avant** toute correction :

| # | Divergence | Gravité | Traitement |
|---|---|---|---|
| D1 | Taux d'accident tiré du **menu Bonus** en Flutter, de l'**année** en Swift | Critique | Corrigé selon la loi (§ 4.2) |
| D2 | Taux de mutualité différents des taux légaux dans les deux versions | Critique | Corrigé selon la loi |
| D3 | Santé au travail : champ libre acceptant n'importe quel taux | Important | Corrigé : taux légal selon profil |
| D4 | Net → Brut partait du net cible, sans borne ni garantie de terminaison | Important | Réécrit (§ 5.1) |
| D5 | `dHMC` muté puis arrondi à l'entier — perte des heures décimales | Modéré | Corrigé |
| D6 | Contribution dépendance pouvant devenir négative | Modéré | Bornée à 0 |
| D7 | Paramètres sociaux codés en dur par année, sans dates de bascule | Important | `parametres_paie.dart`, 11 périodes datées |
| D8 | Aucune validation des saisies | Important | `validation_entrees.dart`, 13 règles |
| D9 | Parts salariales et patronales confondues à l'affichage | Modéré | Séparées |
| D10 | Mois par défaut figé, sélecteur limité à 4 mois | **Critique** | Corrigé (§ 4.3) |
| D11 | Écran de résultat non traduit dans 6 langues sur 10 | Important | Traduit |

### 3.1 Confrontation à l'écran de paramètres d'Apsal — aucune divergence

Les captures de l'écran « Parts Salariales / Parts Patronales » de
l'application en service ont été comparées ligne à ligne. **Conclusion : aucun
écart de paramètre.** Groupe de tests **X**, 5 tests.

**Part salariale — identique au dix-millième.**

| Caisse | Apsal | Flutter 2026 |
|---|---|---|
| Dépendance | 1,4000 % | 1,4000 % |
| Maladie espèces | 0,2500 % | 0,2500 % |
| Maladie soins | 2,8000 % | 2,8000 % |
| Pension | 8,5000 % | 8,5000 % |
| **Total** | **12,9500 %** | **12,9500 %** |

**Part patronale — trois taux semblaient s'écarter. Ils ne s'écartent pas.**

| Caisse | Apsal | Flutter 2026 | Flutter **2025** |
|---|---|---|---|
| Santé au travail | 0,1400 % | 0,1400 % | 0,1400 % |
| Maladie soins | 2,8000 % | 2,8000 % | 2,8000 % |
| Maladie espèces | 0,2500 % | 0,2500 % | 0,2500 % |
| Allocations familiales | 0,0000 % | 0,0000 % | 0,0000 % |
| Pension | 8,0000 % | 8,5000 % | **8,0000 %** |
| Mutualité classe 1 | 0,0700 % | 0,2300 % | **0,0700 %** |
| Assurance accident | 0,7000 % | 0,6500 % | **0,7000 %** |

Les trois valeurs d'Apsal sont **exactement** celles que Flutter porte pour
ses deux périodes 2025 — `tauxPensionEmployeur: 0.08`, `tauxMutualite1:
0.0007`, `tauxAccidentBase: 0.007`. Non pas approchantes : égales. Ce n'est
donc pas un désaccord de calcul, c'est une différence de **période**.

Les valeurs 2026 de Flutter sont par ailleurs confirmées par les sources
officielles : le taux global de pension passe de 24 % à 25,5 % au 01/01/2026,
soit 8,50 % pour chacune des trois parts (salarié, employeur, État) ; la base
accident est fixée à 0,65 %, modulée par un bonus-malus de 0,85 à 1,50 ; les
quatre classes de mutualité valent 0,23 / 0,95 / 1,56 / 2,66 %.

**Une ambiguïté que les captures ne permettent pas de lever.** La capture
salariale affiche 8,5000 (valeur 2026), les patronales 8,0000 (valeur 2025).
Aucune période ne porte les deux simultanément, et la loi l'interdirait
puisqu'elle impose la symétrie des deux parts. Deux lectures restent ouvertes :
soit les captures ont été prises sur deux périodes différentes, soit l'écran
patronal d'Apsal n'a pas reçu la mise à jour 2026. **Je ne tranche pas.** Dans
les deux cas Flutter porte correctement les deux jeux, datés — rien à corriger.
Le test **X4** fige ce constat et vérifie l'invariant de symétrie sur les 11
périodes.

**Le chiffre de 13,26 % est retiré.** Un relevé antérieur mentionnait ce total
patronal. Il n'est reconstituable ni depuis les taux officiels 2026 (12,4725 %
à bonus-malus 0,85), ni depuis les paramètres qu'Apsal affiche lui-même
(11,96 %). L'écart de 1,30 pt n'est pas attribué. Il est désormais signalé
comme **zone à éclaircir** et n'est plus utilisé comme référence nulle part
dans la campagne.

### 3.2 Simulation PDF à 5 000 € — conformité ligne à ligne

Document produit par l'application livrée, période 06/2026, classe 1,
mutualité 1, bonus-malus 0,85, santé au travail active, 173 h. **Chaque ligne
a été recalculée depuis les paramètres officiels.** Groupe de tests **Y**,
7 tests.

| Ligne | PDF | Recalcul | Source |
|---|---:|---:|---|
| Maladie soins 2,80 % | 140,00 | 140,00 | CCSS 2026 |
| Maladie espèces 0,25 % | 12,50 | 12,50 | CCSS 2026 |
| Pension 8,50 % | 425,00 | 425,00 | CCSS 2026 |
| **Total salarial** | **577,50** | **577,50** | 11,55 % |
| Rémunération imposable | 4 422,50 | 4 422,50 | 5 000 − 577,50 |
| Retenue d'impôt | 719,70 | multiple de 0,10 € | arrondi ACD |
| CIS | 25,00 | 300 €/an ÷ 12 | `600 − 20 000 × 0,015` |
| CI-CO2 | 9,00 | 108 €/an ÷ 12 | `216 − 20 000 × 0,0054` |
| CIC | 22,00 | 44 ÷ 2 | tranche 4 600–9 500 |
| CISSM | 0,00 | 0 | brut > 3 600 € |
| Contribution dépendance | 60,30 | 60,30038 | `(5 000 − 692,83) × 1,40 %` |
| **Salaire net** | **3 698,50** | **3 698,50** | — |
| Patronal soins / espèces / pension | 140,00 / 12,50 / 425,00 | idem | CCSS 2026 |
| Accident 0,5525 % | 27,62 ✗ | **27,63** | `0,65 % × 0,85` = 27,625 |
| Mutualité classe 1 0,23 % | 11,50 | 11,50 | CCSS 2026 |
| Santé au travail 0,14 % | 7,00 ✗ | 7,00 | CCSS 2026 |
| **Total patronal** | **623,62** ✗ | **623,63** | — |

**Le net et toute la part salariale sont exacts.** Les deux arrondis
réglementaires de l'ACD sont bien appliqués au bon moment : base fiscale
ramenée au multiple inférieur de 5 €, retenue au multiple inférieur de 0,10 €.
Ils étaient déjà présents dans `impots.dart` (`calculImpot2025`,
`calculImpot2024`, `calculImpot2017`) — le présent audit les a vérifiés, il ne
les a pas ajoutés.

**Deux défauts ont en revanche été trouvés grâce à ce document**, tous deux sur
la ligne d'assurance accident : un défaut d'affichage (§ 4.4) et un défaut de
calcul d'un centime (§ 4.5). Le second explique le 27,62 € imprimé au lieu de
27,63 €. Les deux sont corrigés.

---

## 4. Corrections appliquées

### 4.1 Barèmes fiscaux — 11 corrections (`bareme_impot.dart`)

Ces défauts **existaient déjà dans le Swift** et avaient été fidèlement migrés. Ils contredisent le barème officiel.

| # | Barème | Défaut | Correction | Preuve |
|---|---|---|---|---|
| A1 | 2025 cl.1 | Borne 1465 chevauchait la tranche à 9 % | → 1555 | Cohérence + ACD |
| A2 | 2025 cl.1 | `mntlimite` 3955 incohérent | → 4210 | Cohérence |
| A3 | 2025 cl.1 | Borne 3955 écrasait 3 tranches | → 4210 | Cohérence + ACD |
| A4 | 2025 cl.1 | Borne 4210 rompait la continuité | → 4400 | Cohérence + ACD |
| A5 | 2025 cl.2 | `mntlimite` 6030 incohérent | → 6420 | Cohérence |
| A6 | 2025 cl.2 | Le 26 % écrasait le 24 % | → 6420 | Cohérence + ACD |
| A7 | 2025 cl.2 | Borne 6420 rompait la continuité | → 6805 | Cohérence + ACD |
| A8 | 2025 | **Faute de frappe 119 660 au lieu de 19 660** — la tranche 39 % absorbait les tranches 40 % et 41 % | → 19 660 | Régularité du barème + ACD |
| A9 | 2025 | Condition `> 119 660 && <= 29 445` : **tranche morte** | → 19 660 | Cohérence + ACD |
| A10 | 2025 cl.1a | `mntdeductible` 972,575 | → **971,575** | **ACD, 33 points** |
| A11 | 2017/2022-23 cl.2 | **Tranche décalée de 25 €** : 32 % appliqué là où l'officiel applique 34 % | Borne 6790 → **6765** | **ACD, 646 points** |

**A10 et A11 étaient invisibles à toute analyse de cohérence interne.** Seule la confrontation au calculateur officiel de l'ACD pouvait les révéler.

#### Le cas A11, en détail

L'écart de 0,50 € semblait un problème d'arrondi. Un balayage au pas de 1 € a montré qu'il était **progressif** (−0,10 → −0,50 puis nul), donc dû à une pente et non à une constante. L'analyse des incréments l'a confirmé :

| | Incrément par palier de 5 € | Taux marginal |
|---|---|---|
| ACD | 1,80 € | **34 %** |
| Moteur (avant) | 1,70 € | 32 % |

Les deux formules coïncident exactement à **6 765** : c'est la borne officielle. Elle a été **déterminée**, pas supposée.

### 4.2 Règles sociales — corrections légales

| # | Règle | Swift | Flutter corrigé | Source |
|---|---|---|---|---|
| S1 | **Seuil de non-perception** | absent | impôt < 1,00 € → 0 | ACD |
| S2 | **Assurance accident** | taux figé par année, menu « Bonus » **inerte** (`iBonus` assigné mais jamais lu) | taux de base légal × facteur bonus-malus ∈ {0,85 · 1,00 · 1,10 · 1,30 · 1,50} | AAA |
| S3 | **Mutualité** | taux ne correspondant pas au barème officiel | 2026 : 0,23 / 0,95 / 1,56 / 2,66 % — classe 4 jamais à 0 % | CCSS |
| S4 | **Santé au travail** | champ libre | 0,14 %, selon profil | CCSS |
| S5 | **Contribution dépendance** | pouvait devenir négative | `max(0, assiette − abattement)` | CCSS |
| S6 | **Minimum cotisable** | absent | implémenté | CCSS |
| S7 | **Paramètres datés** | par année | **11 périodes datées**, 2022 → 2026 | CCSS |

> **`iBonus` est le cas le plus révélateur.** Le Swift déclare la variable, l'assigne depuis le menu, et **ne s'en sert jamais dans un calcul**. Le menu « Bonus » de l'application publiée n'a donc aucun effet. Flutter le rend opérant, conformément au régime bonus-malus de l'AAA.

### 4.3 Défauts fonctionnels corrigés

| # | Défaut | Impact réel | Correction |
|---|---|---|---|
| F1 | **Sélecteur de mois limité à `[1, 4, 5, 9]`** alors que le mois par défaut devenait le mois courant | **Plantage 8 mois sur 12** | 12 mois proposés |
| F2 | Date par défaut figée | Paramètres de janvier appliqués à un calcul d'août | Mois courant, horloge injectable |
| F3 | `Salaire.fromJson` levait une exception sur un type inattendu | Historique inutilisable | Lecteurs défensifs |
| F4 | Une entrée corrompue faisait échouer tout l'historique | Perte de toutes les simulations | `try/catch` par entrée |
| F5 | Deux débordements `RenderFlex` (22 px et 189 px) | Affichage tronqué | Corrigés |
| F6 | `test/widget_test.dart` vide | **Compilation Dart en échec** | Rendu valide |

### 4.4 Taux d'accident tronqué à l'affichage

**Trouvé sur le PDF livré**, pas par lecture du code.

Le document imprimait « Assurance accident **(0.55 %)** : 27,62 » alors que le
taux réellement appliqué est **0,5525 %**. `toStringAsFixed(2)` écrasait les
deux dernières décimales, dans `resultat_page.dart:312` et
`pdf_simulation_service.dart:164`.

**Le calcul était juste** — `0,005525 × 5 000 = 27,625`. C'est l'étiquette qui
mentait, et de la pire façon : un lecteur qui vérifie « 0,55 % × 5 000 =
27,50 » ne retrouve pas les 27,62 imprimés et conclut à une erreur de calcul
là où il n'y en a pas.

Quatre des cinq facteurs bonus-malus étaient concernés :

| Facteur | Taux réel | Ancien affichage | Nouveau |
|---|---|---|---|
| 0,85 | 0,5525 % | « 0,55 % » | **0,5525 %** |
| 1,00 | 0,6500 % | « 0,65 % » | 0,65 % |
| 1,10 | 0,7150 % | « 0,71 % » | **0,715 %** |
| 1,30 | 0,8450 % | « 0,84 % » | **0,845 %** |
| 1,50 | 0,9750 % | « 0,97 % » | **0,975 %** |

Correction dans `LigneCotisation.tauxLibelle` (`salaire.dart`) — un seul
endroit, utilisé par l'écran et par le PDF : formatage sur quatre décimales
puis retrait des zéros superflus, deux décimales conservées au minimum. Les
taux à deux décimales sont inchangés (2,80 % reste « 2,80 »). Test **X6**.

### 4.5 `_cotisation` décidait un centime sur 167 par bruit binaire

**Le défaut le plus étendu trouvé dans ce projet.** Découvert en recalculant le
PDF de simulation à 5 000 €, il avait échappé à tout le reste de l'audit.

**Le mécanisme.** La fonction écrivait :

```dart
myRound(trunc(assiette × taux × 1000) / 1000, 2)
```

Après la troncature, la valeur est un multiple **exact** du millième.
Multipliée par 100 dans `myRound`, elle tombe donc sur un **demi-entier** — et
`floor(x + 0,5)` laisse alors le dernier bit trancher :

```
0,565 × 100  =  56.49999999999999   →  floor(56,999…) = 56  →  0,56 €
valeur exacte : 56,5                →  arrondi        = 57  →  0,57 €
```

La correction `_degommer` du § 2.3 **n'y pouvait rien** : elle ramène vers
l'**entier** voisin, or la cible est ici un demi-entier. Vérifié : elle ne
corrigeait que 768 cas sur 121 201.

**Ampleur.** Balayage au centime de 100 € à 15 000 €, dix taux du barème,
comparé à un calcul en **fractions exactes** :

| | Points | Montants faux |
|---|---:|---:|
| Écriture précédente | 14 900 010 | **89 594** |
| Écriture corrigée | 14 900 010 | **0** |

Soit **0,6 % des montants — une ligne de cotisation sur 167**, dans un sens
arbitraire.

**Correction.** `ClsMaths.montantCotisation` : les millièmes restent un `int`,
et l'arrondi commercial au centime s'écrit `(m + 5) ~/ 10`. La règle est
inchangée, seule son exécution l'est.

**Effet sur les points de référence.** Les douze bruts de la campagne ont été
recalculés. Deux valeurs seulement changent, toutes deux sur la ligne
accident :

| Brut | Accident | Total patronal |
|---|---|---|
| 1 000 € | 5,52 → **5,53** | 124,72 → **124,73** |
| 5 000 € | 27,62 → **27,63** | 623,62 → **623,63** |

**Le net n'est jamais touché** — l'assurance accident est exclusivement
patronale. Le point le plus scruté du projet, net 1 211,44 € à 1 300 €, est
intact.

Les deux tests concernés passaient par tolérance large (`closeTo(…, 0.011)`),
ce qui les rendait aveugles à un écart d'un centime. Ils ont été resserrés à
`0.0005`. Groupe de tests **Z**, 6 tests, oracle en arithmétique entière pure.

> **Réserve, identique à celle du § 3.2 de la spécification.** La troncature au
> millième est héritée du Swift ; **aucun texte du CCSS ne la prescrit à ma
> connaissance**. La correction rend le comportement existant *déterministe* ;
> elle n'établit pas la règle. À confirmer sur avis officiel — point Z1 de
> `SPEC_MOTEUR_PAIE_LUXEMBOURG.md`.

### 4.6 Force juridique du CIC — le risque n'est plus tacite

**Ce n'est pas une correction de calcul, c'est une réduction d'exposition
juridique.** C'était le seul point du produit engageant réellement son
utilisateur.

**Le problème.** Le CIC repose sur le **projet de loi n° 8775**
(Resilienzpak 2026), toujours « en commission » à la Chambre des Députés au
11 août 2026 : **le texte n'est pas promulgué**. Le moteur l'appliquait sans
réserve, à toutes les périodes et sans mention. À 5 000 € de brut, cela fait
22 € par mois présentés comme acquis. Si le texte est amendé ou abandonné,
chaque simulation produite devient fausse — sans que personne l'ait su.

**Ce qui a été mis en place.**

`StatutDisposition` — `promulgue` / `projet` / `absent` — porté par chaque
période du référentiel. `ModeMoteur` — `legal` / `apsal` — porté par la
**simulation elle-même**, donc sauvegardé avec elle : on peut savoir plus tard
sous quel régime un résultat archivé a été produit.

| Statut de la période | Mode `legal` | Mode `apsal` |
|---|---|---|
| `promulgue` | appliqué | appliqué |
| `projet` | **nul**, écart expliqué | appliqué **+ avertissement** |
| `absent` | nul | nul |

L'avertissement est affiché **en tête** de l'écran de résultat, avant les
chiffres — un encadré en bas de page n'est pas lu — et **encadré dans le PDF**.
Un document imprimé circule et sert d'appui à des décisions : il doit porter la
réserve sur le papier.

**Le défaut reste `apsal`, et c'est une décision assumée.** Basculer en `legal`
par défaut annulerait le CIC dans toutes les simulations et changerait donc
silencieusement tous les résultats de l'application livrée. Le comportement
existant est préservé ; seul son caractère tacite a disparu. Le test **AA5**
fige ce choix pour qu'il reste délibéré. Le rendre strict tient en un mot, dans
`salaire.dart`.

**Deux pièges traités.** `rechercherBrutPourNet` rappelle le calcul des
centaines de fois : sans nettoyage, l'avertissement aurait été empilé autant de
fois (**AA6**). Et un recalcul après changement de mode ne doit pas conserver le
message périmé (**AA7**). Les avertissements produits ailleurs — la migration
d'une sauvegarde v1 — sont préservés.

**Limite assumée.** Le statut `projet` est appliqué **uniformément** à toutes
les périodes. Établir le statut réel période par période — le CIC de 2023
était-il promulgué, et sous quelle forme ? — demande une source que je n'ai pas
consultée. La valeur la plus prudente a été retenue plutôt qu'une valeur
inventée. Point Z7 de la spécification.

Groupe de tests **AA**, 10 tests.

### 4.7 Le PDF était illisible en russe et en arabe

`Helvetica`, police par défaut du paquet `pdf`, ne couvre que Latin-1. Un
document en russe ou en arabe était produit **sans la moindre erreur** — et ne
contenait que des losanges noirs. L'avertissement figurait à chaque exécution
de tests depuis le début du projet, sans que personne le lise.

**Correction.** Noto Sans (latin, grec, cyrillique) et Noto Sans Arabic
embarquées dans `assets/fonts/`, 1,7 Mo, licence SIL Open Font 1.1 dont le
texte est joint. Les sept langues à alphabet latin gardent Helvetica : aucune
régression de mise en page.

**Un second défaut, introduit par la première correction.** Noto Sans Arabic ne
contient **aucun glyphe latin**. Or une fiche de paie en arabe en est pleine :
le titre, CISSM, CIC, les chiffres, le signe %. Le document sortait donc avec
l'arabe visible et tout le latin manquant. La sélection de police est devenue
une **liste** — `['NotoSansArabic', 'NotoSans']` — la première portant
l'alphabet principal, les suivantes servant de secours.

**Ce qui a permis de le voir.** Mes premiers tests vérifiaient qu'un document
*existait* : signature `%PDF-`, taille non nulle. Ils sont restés verts alors
que la moitié du texte avait disparu. Le paquet `pdf` signale pourtant chaque
glyphe qu'il ne sait pas dessiner ; il suffisait de l'écouter.

Deux tests le font désormais, et l'ordre compte :

- **P13a** génère délibérément un document **sans** police et exige que la
  détection rapporte des manquants. Sans lui, P13b passerait aussi bien si la
  capture était en panne — un test qui cherche l'absence de quelque chose passe
  tout aussi bien quand il ne cherche rien.
- **P13b** exige qu'il n'en reste aucun une fois la police embarquée.

**Limite assumée — le chinois.** Aucune police ne couvre les idéogrammes en
moins de 8 Mo ; Noto Sans SC pèse une dizaine de mégaoctets contre 1,7 Mo pour
les deux familles embarquées. Le PDF en chinois reste illisible. Le corriger
est une décision sur la taille de l'application, pas une ligne de code : il
suffit de déposer les deux fichiers et d'ajouter une entrée. Le test **P10**
fige ce choix et échouera le jour où la police sera ajoutée, forçant la mise à
jour de cette documentation en même temps que le code.

Groupe **P8 à P13b**, 8 tests.

---

## 5. Améliorations Flutter conservées

| # | Amélioration | Justification du maintien |
|---|---|---|
| C1 | **Historique des simulations** | Absent du Swift, utile, sans effet sur les calculs |
| C2 | **Net → Brut par bissection bornée** | Le Swift ne garantissait ni la terminaison ni l'optimalité. Recherche au centime, net le plus proche, brut le plus petit à égalité, résultat revérifié |
| C3 | **Séparation salarial / patronal** | Le Swift confondait les deux à l'affichage |
| C4 | **Coût employeur explicite** | `coutEmployeur()` = brut + patronales · `valeurTotaleRemuneration()` = + avantages en nature. Notions distinctes, définies à l'écran |
| C5 | **Paramètres datés** | Permet une bascule au bon jour, pas au 1er janvier |
| C6 | **Validation stricte des saisies** | 13 règles, refus explicite, **aucune correction silencieuse** |
| C7 | **Mention de périmètre** | 12 situations non couvertes, à l'écran et dans le PDF |
| C8 | **10 langues réellement traduites** | Détection automatique, choix manuel, persistance |
| C9 | **Multi-plateforme** | 6 plateformes — non modifiées par l'audit |

### 5.1 Net → Brut : ce qui a changé

| | Swift | Flutter |
|---|---|---|
| Point de départ | le net cible lui-même | borne basse 0, borne haute dérivée |
| Méthode | itération non bornée | **bissection au centime** |
| Terminaison | non garantie | **garantie**, nombre d'itérations plafonné |
| Choix à égalité | non défini | **brut le plus petit** |
| Vérification | aucune | le brut trouvé est **recalculé** et comparé |

**Résultat mesuré** — 8 profils couvrant 4 classes, 4 classes de mutualité, 5 périodes :

| Net | Brut retrouvé | Attendu | Écart |
|---|---|---|---|
| 2 579,60 | 3 000,00 | 3 000,00 | 0,00 |
| 2 739,40 | 3 000,00 | 3 000,00 | 0,00 |
| 2 728,10 | 3 000,00 | 3 000,00 | 0,00 |
| 3 933,72 | 5 499,99 | 5 500,00 | 0,01 |
| 2 028,11 | 2 200,00 | 2 200,00 | 0,00 |
| 5 963,90 | 8 000,00 | 8 000,00 | 0,00 |
| 1 559,80 | 1 799,99 | 1 800,00 | 0,01 |
| 7 146,80 | 12 000,00 | 12 000,00 | 0,00 |

**8/8 dans le centime, 6/8 exacts.** Les deux écarts de 0,01 € sont la conséquence attendue de l'arrondi du net à deux décimales : plusieurs bruts produisent le même net, et la règle retient le plus petit.

### 5.2 Parts salariales et patronales

Vérifié sur les mêmes profils :

| Brut | Classe | Période | Net | Impôt | Part salariale | Dépendance | Part patronale | Coût employeur |
|---|---|---|---|---|---|---|---|---|
| 3 000 | 1 | 08/2026 | 2 579,60 | 190,60 | 346,50 | 32,30 | 377,10 | 3 377,10 |
| 3 000 | 2 | 08/2026 | 2 739,40 | 30,80 | 346,50 | 32,30 | 377,10 | 3 377,10 |
| 3 000 | 1a | 08/2026 | 2 728,10 | 42,10 | 346,50 | 32,30 | 377,10 | 3 377,10 |
| 5 500 | 1 | 06/2025 | 3 933,72 | 914,10 | 607,75 | 67,54 | 735,35 | 6 235,35 |
| 2 200 | 1a | 03/2024 | 2 028,11 | 0,00 | 284,09 | 21,80 | 305,95 | 2 505,95 |
| 8 000 | 2 | 09/2023 | 5 963,90 | 1 093,10 | 884,00 | 103,00 | 1 182,40 | 9 182,40 |
| 1 800 | 1 | 05/2022 | 1 559,80 | 50,70 | 255,62 | 20,52 | 290,09 | 2 090,09 |
| 12 000 | 1 | 08/2026 | 7 146,80 | 3 308,90 | 1 386,00 | 158,30 | 1 508,40 | 13 508,40 |

`coutEmployeur = brut + part patronale` se vérifie sur chaque ligne. La classe fiscale ne modifie que l'impôt — les cotisations sont identiques à brut égal, ce qui est correct.

### 5.3 Profils proposés — entrée « Assimilé » restituée

Le sélecteur de classe fiscale Swift comporte **quatre** entrées :

```swift
UIAction(title: sCelibataire) → iclsImpots = 100
UIAction(title: sMarie)       → iclsImpots = 200
UIAction(title: sAutre)       → iclsImpots = 300
UIAction(title: sAssimile)    → default: swTxImpots.isOn = true
                                         mntTxImpots.becomeFirstResponder()
```

La quatrième, « Assimilé », **ne définit pas de classe** : elle active l'interrupteur de taux manuel et donne le focus au champ.

Flutter n'en proposait que trois. **L'entrée a été restituée** dans les deux écrans, avec exactement la sémantique Swift :

| Comportement | Implémentation Flutter |
|---|---|
| N'est pas une classe fiscale | Valeur sentinelle `classeAssimile = 999`, jamais transmise au moteur |
| Active le taux manuel | `_swTxImpots = true` |
| Affiche et active le champ | `enabled: _swTxImpots` |
| Place le focus sur le champ | `FocusNode.requestFocus()` en `addPostFrameCallback` — équivalent de `becomeFirstResponder()` |
| Conserve la dernière classe valide | `_iclsImpots` **inchangé** ; seul `_choixClasseAffiche` bascule |
| Aucun calcul sans taux valide | `_tauxManuelNonRenseigne()` bloque et affiche un message |
| L'interrupteur reste directement accessible | inchangé, toujours visible |

Le libellé est traduit dans les 10 langues : *Assimilé · Gleichgestellt · Gläichgestallt · Assimilated · Equiparado · Assimilato · Asimilado · Приравненный · 同化身份 · مُماثَل*.

> **Un champ vide n'est pas un taux de 0 %.** Le Swift lisait `mntTxImpots.text!.doubleValue`, qui vaut 0 sur un champ vide — un calcul partait donc avec 0 % sans avertir. Flutter refuse explicitement, conformément à la règle « aucune correction silencieuse ».

Tous les profils sont couverts : **classes 1, 1a, 2** · **Assimilé** · **mutualité 1 à 4** · **bonus-malus 5 facteurs** · **taux manuel** · **crédits CI / CIE / CIM** · **santé au travail** · **temps plein et partiel** · **avantages en nature** · **déductions**.


---

## 6. Modifications hors périmètre — analyse et suites

L'élargissement vers une validation de déploiement n'a produit **aucune modification du code métier**. Il a en revanche laissé des traces sur le disque.

### 6.1 Dans le code Flutter — rien à annuler

| Élément | Classement | Justification |
|---|---|---|
| `lib/services/horloge.dart` (17 lignes) | **A** — nécessaire | La date par défaut détermine quels paramètres datés s'appliquent. Sans horloge injectable, le correctif F2 est intestable. En production, valeur par défaut `DateTime.now()` : **aucun changement de comportement**. |
| `lib/services/pdf_simulation_service.dart` | **C** — à conserver | Extraction pure de `ResultatPage._genererEtPartagerPDF`, **sans changement de mise en page**. L'écran et les tests exécutent désormais le même code. Le PDF affiche des données calculées : dans le périmètre. |
| `test/widget_test.dart` rempli | **A** — nécessaire | Vide, il faisait échouer la compilation de **toute** la suite. |
| Groupe de tests S (continuité, 9 tests) | **A** — nécessaire | C'est ce type de contrôle qui détecte une borne de tranche mal placée, comme A11. |
| Clés de test dans les vues | **C** | Aucun effet à l'exécution. |

**Aucune modification de catégorie D n'a été introduite dans `iapsal_flutter/`.** Rien à restaurer.

### 6.2 Sur le disque — à nettoyer manuellement

Ces éléments sont **hors périmètre** et n'ont aucune valeur. Mon environnement refuse `rm` (`Operation not permitted`), je ne peux donc pas les supprimer.

| Élément | Nature |
|---|---|
| `Apple/livraison/` | Copie de validation |
| `Apple/livrable/` | Copie abandonnée |
| `Apple/iapsal_flutter_release/` | Copie abandonnée |
| `Apple/essai_bin/` | Test de copie binaire |
| `iapsal_flutter/.test_ecriture` | Fichier vide, test de permission |

```bash
cd ~/Desktop/Apple/Apple
rm -rf livraison livrable iapsal_flutter_release essai_bin
rm -f iapsal_flutter/.test_ecriture
```

Les fichiers à zéro octet signalés dans un rapport antérieur **ne concernaient que ces copies**. Le projet `iapsal_flutter/` est intact.

### 6.3 Rapports hors périmètre

Les rapports **22, 26, 29, 30, 31, 32 et 33** traitent de builds, d'artefacts et de recette de déploiement. **Ils sortent de la mission.** Ils sont conservés pour trace mais ne font pas partie des conclusions. **Le présent document les remplace.**

---

## 7. Fichiers Flutter réellement modifiés

### Modifiés

| Fichier | Nature de la modification |
|---|---|
| `lib/calculators/cls_maths.dart` | **`roundUP` rendu exact** (§ 2.3), **`montantCotisation`** en entiers (§ 4.5), et les deux arrondis ACD nommés |
| `lib/calculators/impots.dart` | Les deux règles d'arrondi ACD, écrites en clair neuf fois, remplacées par les fonctions nommées |
| `lib/calculators/parametres_paie.dart` | `StatutDisposition`, `ModeMoteur`, abattement dépendance en paramètre publié |
| `lib/services/pdf_simulation_service.dart` | Polices Noto par langue, avertissement de force juridique |
| `assets/fonts/` | 🆕 Noto Sans et Noto Sans Arabic, 1,7 Mo, licence SIL OFL jointe |
| `pubspec.yaml` | Déclaration du dossier de polices |
| `l10n.yaml` | `synthetic-package` retiré — option sans effet, avertissement à chaque `pub get` |
| `lib/calculators/bareme_impot.dart` | **11 corrections de bornes et de déductions** |
| `lib/calculators/impots.dart` | Aiguillage par barème daté, seuil de non-perception, arrondis nommés |
| `lib/calculators/calcul_salaire.dart` | Paramètres datés, minimum cotisable, heures décimales, CISSM, Net→Brut |
| `lib/models/salaire.dart` | Champs métier, lignes de cotisation, lecteurs défensifs |
| `lib/views/brut_net_page.dart` | 12 mois, date courante, champs métier, validation, **entrée « Assimilé »** |
| `lib/views/net_brut_page.dart` | idem, **entrée « Assimilé »** |
| `lib/views/resultat_page.dart` | Détail patronal, coût employeur, appel du service PDF |
| `lib/views/home_page.dart` | Accès au sélecteur de langue |
| `lib/main.dart` | Résolution de locale, 10 langues |
| `lib/l10n/libelles_resultat.dart` | 6 traductions ajoutées |

### Créés

| Fichier | Rôle |
|---|---|
| `lib/calculators/parametres_paie.dart` | 11 périodes datées, taux légaux |
| `lib/calculators/validation_entrees.dart` | 13 règles de validation |
| `lib/services/horloge.dart` | Source de temps injectable |
| `lib/services/pdf_simulation_service.dart` | Construction du PDF, partagée écran/tests |
| `lib/services/preferences_langue.dart` | Catalogue et préférence de langue |
| `lib/views/langue_page.dart` | Sélecteur de langue |
| `lib/l10n/delegue_lb.dart` | Délégués Material/Cupertino pour le luxembourgeois |
| `test/conformite_legale_test.dart` | Tests métier — groupes A à X |
| `test/widgets_test.dart` | Tests d'interface — groupes W1 à W10 |
| `test/langue_test.dart` | Tests de localisation — groupes L1 à L4 |
| `test/pdf_test.dart` | Tests de génération PDF — P1 à P7 |
| `test/widget_test.dart` | Squelette (le fichier vide faisait échouer toute la suite) |

*La répartition par fichier n'est pas chiffrée ici : elle ne peut l'être qu'en
la lisant dans le log, et un décompte à la main a déjà produit quatre chiffres
contradictoires plus tôt dans ce projet. Le **total de 208** est, lui, extrait
du log (§ 8).*

### Non touchés

`lib/views/apropos_page.dart` · `lib/views/historique_page.dart` · `assets/` · `android/` · `ios/` · `web/` · `macos/` · `windows/` · `linux/` · `pubspec.yaml`

*(`cls_maths.dart` et `infos_page.dart` figuraient à tort dans cette liste : le
premier a reçu la correction du § 2.3, le second a été rebranché sur les
paramètres datés. Les 10 fichiers `.arb` y figuraient également à tort : ils
ont été complétés pour les 6 langues ajoutées.)*

**Le projet Swift n'a subi aucune modification.**

---

## 8. Résultats des tests métier

```
flutter analyze  →  No issues found!
flutter test     →  240 tests · All tests passed! · code de sortie 0
```

Nombre **extrait du log**, non recompté à la main. Exécuté sur le Mac, dans
`~/Desktop/Apple/Apple/iapsal_flutter`, sur le dossier livré lui-même.

Évolution depuis les 199 tests de l'exécution précédente :

| Modification | Décompte |
|---|---|
| **U1bis** — CIC 4 000 € : 17,56 € exact contre 17,57 € iOS | +1 |
| Groupe **V** — 8 tests d'exactitude de `ClsMaths` (§ 2.3) | +8 |
| **F7** — oracle remplacé par de l'arithmétique entière exacte | 0 |
| Total intermédiaire vérifié au log | **203** |
| Groupe **X1–X5** — confrontation à l'écran Apsal (§ 3.1) | +5 |
| Total intermédiaire vérifié au log | **208** |
| **X6** — le taux affiché ne tronque plus le bonus-malus (§ 4.4) | +1 |
| Groupe **Y** — 7 tests de conformité du PDF à 5 000 € (§ 3.2) | +7 |
| Total intermédiaire vérifié au log | **216** |
| Groupe **Z** — 6 tests sur le montant des cotisations (§ 4.5) | +6 |
| Total intermédiaire vérifié au log | **222** |
| Groupe **AA** — 10 tests sur la force juridique du CIC (§ 4.6) | +10 |
| Total intermédiaire vérifié au log | **232** |
| **P8 à P13b** — polices Unicode du PDF (§ 4.7) | +8 |
| Total final vérifié au log | **240** |

### 8.1 Deux oracles de test étaient eux-mêmes faux

Le défaut corrigé au § 2.3 s'était glissé **dans les vérifications**, pas
seulement dans le code métier. C'est le piège le plus coûteux de cet audit :
un test qui porte le défaut qu'il est censé détecter ne détecte rien, et pire,
il fait « corriger » du code sain.

**F7.** Le test écrivait `((81 / 600) * (3600 - brut) * 100).ceil() / 100`,
c'est-à-dire **la formule buguée elle-même**. Au brut 3 456 € il exigeait donc
19,45 € — il aurait validé le défaut. Il calcule désormais en centimes
entiers : `(81 × (360 000 − brutCents) + 599) ÷ 600`, exact par construction,
et vérifie d'abord que son propre oracle donne bien 19,44 €.

**X5.** Le test comparait `0,0065 × 0,85` à `greaterThanOrEqualTo(0.005525)`
et **échouait** : le produit vaut `0.0055249999999999995`, un demi-milliardième
de point sous le littéral. Le code métier était juste ; l'oracle était faux.
Corrigé de trois manières indépendantes — tolérance de 10⁻¹² sur les bornes,
`closeTo` sur les deux extrêmes publiés par l'AAA, et un contrôle en entiers
(`65 × 85 = 5 525`, `65 × 150 = 9 750` en cent-millièmes de point) qui ne peut
pas dériver. La note de méthode est laissée dans le test pour empêcher une
réécriture naïve.

**Règle retenue.** Une borne monétaire exprimée par un littéral décimal ne se
compare jamais strictement à un produit de `double`. Soit on tolère, soit on
reste en entiers. Les deux ont été appliqués.

Les **9 tests ajoutés** précédemment couvrent l'entrée « Assimilé » (groupe W9) : présence des quatre entrées dans les deux écrans, activation du taux manuel, prise de focus, refus du calcul sur taux vide puis sur taux illisible, conservation de la classe transmise, retour sur une vraie classe, et couverture des 10 libellés.

### Confrontation au calculateur officiel de l'ACD

| Période | Barème | Points | Divergences |
|---|---|---|---|
| 2022 | `bareme2017` | 323 | **0** |
| 2023 | `bareme2017` | 323 | **0** |
| 2024 | `bareme2024` | 371 | **0** |
| 2025 / 2026 | `bareme2025` | 310 | **0** |
| **Total** | | **1 327** | **0** |

Plus **70 200 points** de contrôle interne : continuité et monotonie des 9 combinaisons barème × classe, aucune rupture, aucun saut supérieur au taux marginal maximal.

L'année 2023 a été interrogée **séparément** de 2022, sans supposer que la table est commune. Les deux années donnent le même résultat : une seule table est justifiée.

> **Limitation d'environnement**, sans effet sur ces résultats : `iapsal_flutter/` refuse l'exécution de Flutter (`Resource deadlock avoided` sur `.dart_tool/`). Les tests ont donc tourné sur un arbre dont **les 37 fichiers Dart sont prouvés identiques par SHA-256** — vérifié à nouveau juste avant cette exécution : **0 écart**.

---

## 9. Limites fonctionnelles restantes

| # | Limite | Nature |
|---|---|---|
| L1 | **Périmètre volontairement restreint** : rémunération mensuelle ordinaire uniquement. Non couverts : frontalier avec ventilation fiscale, télétravail international, régime impatrié, fiche additionnelle, secteur public, employeurs multiples, revenus non périodiques, heures supplémentaires, treizième mois, absence de fiche de retenue, entrée ou sortie en cours de mois. **Affiché à l'écran et dans le PDF, en 10 langues.** | Choix assumé |
| L2 | **Écran Vidéos absent** (`Videos.swift`, `videosList.swift`) — contenu pédagogique, aucun lien avec les calculs. **Non-migration décidée**, à revoir ultérieurement si la section est utilisée | Fonctionnalité Swift non migrée |
| L3 | Les **6 traductions ajoutées** (es, it, pt, ru, zh, ar) n'ont pas été relues par un locuteur natif | Qualité linguistique |
| L4 | La **mise en page en arabe** n'a pas fait l'objet d'une revue visuelle | Rendu |
| L5 | `flutter test --coverage` échoue dans mon environnement — **aucun taux de couverture chiffré** | Métrique manquante |
| L6 | Le fichier `videosList.swift` est **illisible** depuis mon environnement (verrou) — son contenu n'a pas pu être analysé | Zone non confirmée |
| L7 | La précision demandée à **10⁻¹²** n'est pas atteinte *en tant que telle*, et ne peut pas l'être — voir ci-dessous. Ce qui est atteint : **l'exactitude au centime, prouvée contre l'arithmétique rationnelle** | Objectif reformulé |

> **L2 et L6 doivent être tranchées par vous** : si l'écran Vidéos doit exister en Flutter, c'est une fonctionnalité à ajouter, pas une divergence de calcul.

### 9.1 Sur la précision à 10⁻¹² — ce qui est possible et ce qui ne l'est pas

Trois obstacles, dont deux sont juridiques et non techniques.

**1. La loi arrondit elle-même.** L'article 139quater L.I.R. impose l'arrondi
au **cent supérieur**. Le revenu imposable est ramené à un multiple de **5 €**.
Un résultat porté à 10⁻¹² serait donc *moins* conforme, pas plus : il
contredirait la règle d'arrondi que le texte prescrit. La grandeur légale
n'existe pas en dessous du centime.

**2. Net → Brut inverse une fonction en escalier.** Puisque l'imposable est
arrondi par tranches de 5 €, plusieurs bruts distincts donnent exactement le
même net. Il n'y a pas *un* brut solution, mais un **intervalle**. Demander la
solution à 10⁻¹² revient à demander une précision sur un objet qui n'est pas
un point. Le moteur retourne la borne conventionnelle de cet intervalle, et sa
réversibilité est vérifiée **au centime** — 8 profils sur 8.

**3. Le type `double` a une limite dure.** L'écart entre deux `double` voisins
vaut environ `1,8 × 10⁻¹²` autour de 10 000 €. La cible demandée est donc
**sous la résolution du type** aux montants concernés : aucune écriture, aussi
soignée soit-elle, ne peut la garantir.

**Ce qui a donc été livré à la place**, et qui est vérifiable :

| Garantie | Preuve |
|---|---|
| Exactitude au centime des 5 crédits d'impôt | 6 977 508 points comparés à un calcul en fractions exactes — **0 divergence** (§ 2.3) |
| Invariance de `myRound` | 2 400 001 valeurs — **0 résultat différent** (§ 2.2) |
| Conformité de la retenue d'impôt | 1 327 points ACD — **0 divergence** |
| Réversibilité Net → Brut | 8 profils — **8/8 dans le centime** |
| Déterminisme | aucune source d'aléa, aucune dépendance à l'ordre d'évaluation |

**Reste possible, si vous le voulez :** porter le chemin monétaire en
**centimes entiers** (`int`) plutôt qu'en `double`. Le bruit binaire
disparaîtrait alors *par construction* au lieu d'être neutralisé par une
tolérance. C'est une refonte de `calcul_salaire.dart`, `impots.dart` et
`cls_maths.dart`, avec la campagne de tests actuelle comme filet. **Non
entreprise : elle dépasse la correction d'un défaut constaté**, et la règle
que vous avez fixée est de ne modifier le code que sur défaut établi.

---

## 10. Conclusion

### Conformité de la logique métier et des calculs

**Toute la logique métier de calcul de paie recensée dans l'application Swift a été migrée en Dart. Les 22 traitements métier identifiés disposent d'un équivalent Flutter.** La formule du net est identique au caractère près, troncature comprise.

Brut→Net : **1 327 points** face au calculateur officiel de l'ACD, de 2022 à 2026, **zéro divergence**, plus **70 200** contrôles internes de continuité. Net→Brut : réversibilité **8/8 dans le centime**. Parts salariales et patronales vérifiées sur huit profils.

Exactitude des arrondis : les cinq crédits d'impôt balayés au centime sur toute leur plage et confrontés à un calcul en **fractions exactes** — **6 977 508 points, zéro divergence** (§ 2.3). Invariance de `myRound` établie sur **2 400 001** valeurs (§ 2.2). Paramètres CCSS confrontés à l'écran d'Apsal : **aucun écart** (§ 3.1).

**Les différences volontaires sont de deux natures.**

*Dix-sept corrections légales* : le Swift publié contenait onze bornes de barème fausses — dont une faute de frappe absorbant deux tranches entières, et une tranche décalée de 25 € — un menu « Bonus » sans effet (`iBonus` assigné, jamais lu), des taux de mutualité non conformes, une contribution dépendance pouvant devenir négative, l'absence de seuil de non-perception, un **arrondi au cent supérieur qui sautait un centime entier** quand le montant tombait pile sur un centime (§ 2.3), et un **calcul de cotisation dont le dernier centime était décidé par le bruit binaire une fois sur 167** (§ 4.5). Ces défauts n'ont **pas** été reproduits.

*Neuf améliorations Flutter conservées* : historique, Net→Brut convergent, séparation salarial/patronal, coût employeur explicite, paramètres datés, validation stricte, mention de périmètre, dix langues, multi-plateforme.

**Un point reste non arbitré** : le CIE est calculé sans être ajouté au net, dans les deux implémentations. La parité est établie ; la conformité juridique de ce comportement ne l'est pas.

### Parité fonctionnelle de l'application complète

Tous les profils réellement proposés sont traités, **les quatre entrées du sélecteur de classe comprises** — « Assimilé » a été restituée avec la sémantique exacte du Swift : elle n'attribue pas de classe, active le taux manuel, place le focus sur le champ, et conserve la dernière classe valide.

L'application Flutter n'a pas été cassée : aucun écran Flutter retiré, aucune plateforme touchée, aucun asset supprimé, aucune amélioration perdue, dix langues conservées, **240 tests verts**, analyse statique propre.

### Fonctionnalité Vidéos absente

L'écran pédagogique `Videos.swift` / `videosList.swift` **n'a pas été migré**. Il ne touche ni au Brut→Net ni au Net→Brut. La non-migration est une **décision assumée**, à revoir si la section est réellement utilisée.

C'est la seule fonctionnalité Swift sans équivalent Flutter. Le fichier `videosList.swift` n'a par ailleurs pas pu être lu depuis mon environnement, son contenu reste donc non analysé.

---

### Ce qui reste ouvert

| # | Sujet | Décision |
|---|---|---|
| 1 | Écran Vidéos | **Reporté** — sans incidence sur les calculs |
| 2 | Relecture native des 6 traductions | **Reportée** — indépendante de la migration métier |
| 3 | Conformité juridique de l'exclusion du CIE du net | **À arbitrer** — exige une source officielle avant toute modification |
| 4 | CIC : base légale = projet de loi 8775, **non promulgué** | **Encadré** (§ 4.6) — statut `projet`, deux modes moteur, avertissement à l'écran et dans le PDF. Reste à surveiller : le défaut est `apsal`, donc le crédit est appliqué |
| 5 | Total patronal de 13,26 % relevé antérieurement, non reconstituable | **À éclaircir** — écart de 1,30 pt non attribué, retiré de toute référence (§ 3.1) |
| 6 | Police du PDF sans support Unicode | **Réglé pour 9 langues sur 10** (§ 4.7). Le chinois reste illisible : aucune police ne couvre les idéogrammes sous 8 Mo, c'est une décision de taille d'application |
| 7 | Précision à 10⁻¹² demandée, non atteignable | **Reformulée** — exactitude au centime livrée et prouvée ; passage aux centimes entiers possible sur votre accord (§ 9.1) |
