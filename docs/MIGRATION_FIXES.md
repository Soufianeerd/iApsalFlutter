# Registre des correctifs de migration

**13 août 2026**

Chaque anomalie découverte pendant la migration, avec sa preuve et sa
correction. Une entrée n'est close que si elle cite une source officielle ou
une démonstration reproductible, et qu'un test la verrouille.

## Comment lire ce registre

`Swift` désigne l'application iOS en service. **Ce n'est pas une référence.**
C'est la version antérieure du même produit, et la migration a consisté en
partie à découvrir où elle se trompait.

L'ordre de priorité appliqué à chaque arbitrage :

```
1. Loi ou règlement luxembourgeois en vigueur
2. Publication officielle ACD / CCSS
3. Exemple chiffré officiel
4. Comportement Apsal
5. Swift historique
```

## Gravité

| Niveau | Définition |
|---|---|
| **Critique** | montant faux sur une fiche ordinaire |
| **Important** | montant faux dans un cas identifiable |
| **Modéré** | cas limite, ou risque juridique sans erreur de calcul |
| **Mineur** | affichage, sans effet sur un montant |

---

## Vue d'ensemble

| ID | Gravité | Objet | Statut |
|---|---|---|---|
| `CIC_ENABLED_WRONG_PERIODS` | Critique | CIC versé de 2022 à 2026 sans interruption | corrigé |
| `CIC_2023_DIVISION_ERROR` | Critique | barème 2023 divisé par deux | corrigé |
| `MUTUALITY_INDEX_OFFSET` | Critique | chaque classe paie le taux de la suivante | non reproduit |
| `MUTUALITY_CLASS4_ZERO` | Critique | classe 4 : mutualité nulle | non reproduit |
| `BAREME_FISCAL_11_BORNES` | Critique | onze bornes de barème fausses | corrigé |
| `COTISATION_BRUIT_BINAIRE` | Critique | dernier centime décidé par le flottant | corrigé |
| `ROUNDUP_SAUT_CENTIME` | Important | un centime de trop sur les montants pile | corrigé |
| `SAT_011_VS_014` | Important | santé au travail figée à 0,11 % | corrigé |
| `BONUS_FIELD_UNUSED` | Important | bonus-malus lu, jamais appliqué | corrigé |
| `MUTU4_2_67_VS_2_66` | Important | mutualité classe 4 à 2,67 % | jamais introduit |
| `PLAFOND_SECU_13856_65` | Important | plafond calculé au lieu d'être lu | jamais introduit |
| `CISSM_PLAFOND_70` | Important | CISSM plafonné au montant 2024 | corrigé |
| `CISSM_CALENDRIER_MOIS` | Important | normalisation sur les jours ouvrés | corrigé |
| `MUTUALITE_ASSIETTE_AVNAT` | Important | avantages en nature dans l'assiette mutualité | corrigé |
| `ASAC_FIELD_UNUSED` | Modéré | taux accident saisissable et ignoré | corrigé |
| `SAT_FIELD_UNUSED` | Modéré | taux santé au travail saisissable et ignoré | corrigé |
| `CIM_SWITCH_DEAD` | Modéré | interrupteur CIM sans effet | corrigé |
| `CIE_SWITCH_DEAD` | Modéré | interrupteur CIE sans effet | corrigé |
| `HEURES_CONTRACTUELLES_DEAD` | Modéré | champ d'heures inopérant et trompeur | corrigé |
| `CIC_RISQUE_JURIDIQUE` | Modéré | crédit non promulgué versé en silence | corrigé |
| `CIE_JAMAIS_AJOUTE_AU_NET` | Critique | crédit énergie calculé puis perdu | corrigé |
| `CIE_FENETRE_2022_ABSENTE` | Important | juillet-décembre 2022 non traité | corrigé |
| `CIE_BORNES_APPROCHEES` | Modéré | bornes 79 / 8 333 au lieu de 78 / 8 334 | corrigé |
| `DEPENDANCE_PRORATA_SYSTEMATIQUE` | Important | abattement proratisé au-delà de 150 h | non reproduit |
| `PLAFOND_2022_2023_FAUX` | Important | quatre échéances ignorées | non reproduit |
| `MUTUALITE_2024_2025_PERIMEE` | Important | taux 2023 reconduits en 2024 | non reproduit |
| `BAREME_SWIFT_PLAGES_INCOHERENTES` | Critique | conditions qui se chevauchent et s'écrasent | non reproduit |
| `ROUNDUP_DECPLACE_IGNORE` | Mineur | paramètre de précision inopérant | non reproduit |
| `NET_TO_GROSS_INCREMENTAL` | Important | solveur sans retour arrière | remplacé |
| `PARTS_PATRONALES_OBJETS_PARTAGES` | Modéré | mêmes champs des deux côtés | non reproduit |
| `PDF_RUSSE_ARABE` | Modéré | PDF illisible en deux langues | corrigé |
| `TAUX_ACCIDENT_AFFICHE` | Mineur | 0,55 % affiché pour 0,5525 % | corrigé |

---

## Crédit d'impôt conjoncturel

### `CIC_ENABLED_WRONG_PERIODS` — Critique

| | |
|---|---|
| **Flutter, avant** | `ParametresPaie.cicStatut` valait `projet` par défaut, sur les onze périodes. Le CIC était versé de janvier 2022 à décembre 2026, sans interruption. |
| **Swift** | conditionne à `iAnnee == 2023 && iMois >= 6`, puis à `iAnnee == 2026 && iMois >= 6`. |
| **Officiel** | deux dispositifs distincts et bornés : loi du 5 juillet 2023 pour l'année 2023 ; projet n° 8775 du 01/06/2026 au 31/12/2026. Rien entre les deux. |
| **Impact** | jusqu'à 27,13 € par mois accordés en 2022, 2024, 2025 et de janvier à mai 2026. Sur un net mensuel de 2 500 €, une erreur d'environ 1 %. |
| **Correction** | `lib/calculators/credit_impot_conjoncturel.dart` — `ReferentielCic` porte les fenêtres, `cicStatut` a été retiré de `ParametresPaie`. |
| **Tests** | `test/cic_temporel_test.dart`, groupe `CIC_PERIOD` (11 tests) |

Origine de l'erreur : le premier corpus Swift fourni ne contenait pas la
fonction `CalculCIC_2026`. Son bloc CIC se limitait à `if iAnnee < 2024`, ce
qui ne pouvait rien produire en 2026 — alors que l'application affichait bien
un crédit à cette date. La conclusion tirée, « appliqué sans condition
d'année », était cohérente avec les éléments disponibles et fausse. Un corpus
plus récent a livré `CalculCIC_2026` et tranché.

**Ce que cela enseigne :** une inférence tirée d'un corpus incomplet doit être
étiquetée comme telle, et non consolidée en valeur par défaut du modèle. Le
défaut n'était pas l'inférence, c'était sa promotion en réglage global.

### `CIC_2023_DIVISION_ERROR` — Critique

| | |
|---|---|
| **Flutter, avant** | `roundUP(CalculCIC(brut) / 2, 2)` en toute période, y compris 2023. |
| **Officiel** | le barème 2023 est le barème **plein** : plafond 54,25 €/mois. La division par deux appartient au projet 8775, pour 2026 seulement. |
| **Impact** | 22 € versés au lieu de 44 € sur un brut de 5 000 € en 2023. |
| **Correction** | deux barèmes séparés, `BaremeCic.plein2023` et `BaremeCic.demi2026`. |
| **Tests** | `CIC_2023_OFFICIAL` (15 points de barème), `CIC_LEGACY_2023_MONTANT` |

Écart supplémentaire, assumé : l'application iOS ne verse rien pour janvier à
mai 2023. L'ACD prévoit la bonification rétroactive des mois de janvier à
juillet 2023, au plus tard fin août 2023. Le comportement iOS prive le
salarié de cinq mois de crédit ; il n'est pas reproduit
(`CIC_LEGACY_2023_MOIS_1_A_5`).

### `CIC_RISQUE_JURIDIQUE` — Modéré

Le crédit 2026 repose sur le projet n° 8775, « en commission » à la Chambre
des Députés au 13 août 2026. L'application iOS le verse sans mention.

Le moteur distingue désormais deux modes. `ModeMoteur.legal` n'applique que
les textes promulgués et explique l'écart ; `ModeMoteur.apsal`, qui reste le
défaut pour ne pas changer les résultats livrés, applique le projet **et
l'affiche** — bandeau à l'écran et mention sur le PDF.

Tests : `CIC_MODE` (4 tests).

---

## Mutualité des employeurs

### `MUTUALITY_INDEX_OFFSET` — Critique, non reproduit

`Salaire.swift:27` déclare `iMutualite = 1` ; `Brut_Net.swift:857-863` y écrit
1 à 4. La variable est à base 1. Or `CalculSalaire.swift:207` écrit :

```swift
switch (voSalaire.iMutualite + 1) {
```

Chaque classe lit donc le taux de la suivante :

| Classe choisie | Taux appliqué par l'iOS | Taux dû (CCSS 2026) |
|---|---|---|
| 1 | 0,95 % | 0,23 % |
| 2 | 1,56 % | 0,95 % |
| 3 | 2,66 % | 1,56 % |
| 4 | **0 %** | 2,66 % |

Sur 3 000 € en classe 1 : 28,50 € facturés au lieu de 6,90 €.

C'est ce décalage qui explique intégralement l'écart de coût patronal relevé
entre les deux applications — 397,80 € contre 374,18 € :

```
84,00  maladie soins        (identique)
 7,50  maladie espèces      (identique)
255,00 pension              (identique)
 28,50 mutualité            ← classe 2 lue au lieu de la classe 1
 19,50 accident             ← bonus-malus 0,85 non appliqué
  3,30 santé au travail     ← 0,11 % au lieu de 0,14 %
─────
397,80
```

Le moteur Flutter indexe directement, sans décalage. Tests : `MUTU_REG_01` à
`MUTU_REG_04`, `LEGACY_01`, `LEGACY_03`.

### `MUTUALITY_CLASS4_ZERO` — Critique, non reproduit

Corollaire du précédent : `iMutualite + 1 == 5` ne correspond à aucun `case`,
le `default` est vide, et `txMutu` conserve sa valeur d'initialisation. **La
classe la plus lourdement taxée ne paie rien.**

Le moteur Flutter refuse une classe hors barème plutôt que de retourner zéro :
`tauxMutualite()` rend `null`, la validation rejette la saisie avec un message
explicite. Tests : `MUTU_REG_05`, `LEGACY_02`.

### `MUTU4_2_67_VS_2_66` — Important, jamais introduit

Le corpus Swift récent porte `Mutu4 = 0.0267` pour 2026. Le CCSS publie
**2,66 %**. Le référentiel Flutter porte 0,0266 depuis l'origine ; le test
`CC1` le verrouille.

### `MUTUALITE_ASSIETTE_AVNAT` — Important

La matrice CCSS « éléments à déclarer et assiettes de cotisation » exclut les
avantages en nature de l'assiette de mutualité, alors qu'ils entrent dans les
assiettes maladie et pension. Le calcul initial les incluait partout.

Corrigé par `ComposantsRemuneration` et `MatriceAssiettesCcss`, qui construit
sept assiettes indépendantes à partir des 42 cellules publiées.

---

## Assurance accident

### `BONUS_FIELD_UNUSED` — Important

`Brut_Net.swift:644` renseigne `loSalaire.iBonus`. Le mot `Bonus` n'apparaît
nulle part dans `CalculSalaire.swift` : **le menu est décoratif.**

La note du CCSS sous la table des taux est pourtant impérative : « Le taux de
cotisation unique est multiplié par un facteur bonus-malus déterminé et
renseigné par l'Association d'assurance accident. »

Le moteur applique `tauxAccidentBase × facteurBonusMalus` et conserve le taux
exact — 0,65 % × 0,85 = **0,5525 %**, jamais arrondi à 0,55 % avant le
produit. Sur 3 000 €, l'arrondi prématuré coûterait 8 centimes par mois.

Tests : `ACC_BONUS_085` à `ACC_BONUS_150`, `ACC_BONUS_PRECISION`.

### `ASAC_FIELD_UNUSED` — Modéré

L'écran iOS propose un champ « Ass. Accident » éditable. `dTxASAC` n'est lu
par aucun calcul.

Côté Flutter, le champ est en lecture seule et alimenté par le référentiel de
la période. Un taux légal n'est pas une préférence.

### `TAUX_ACCIDENT_AFFICHE` — Mineur

Le taux effectif s'affichait arrondi à deux décimales, soit « 0,55 % » pour
0,5525 %. Le montant était juste, l'affichage induisait en erreur. Le
formatage préserve désormais les décimales significatives.

---

## Santé au travail

### `SAT_011_VS_014` — Important

`CalculSalaire.swift:28` : `let SAT: Double = 0.0011`. La constante est
déclarée **hors du `switch` par millésime** : le taux de 0,11 %, en vigueur
jusqu'en 2019, s'applique encore en 2026. Le CCSS publie 0,14 % depuis 2020.

Sur 3 000 €, 3,30 € au lieu de 4,20 €.

L'écran iOS affiche pourtant « 0.14 » — la valeur correcte, que le moteur
ignore. Tests : `SAT_2026`, `SAT_NON_ASSUJETTI`.

### `SAT_FIELD_UNUSED` — Modéré

Même cause que `ASAC_FIELD_UNUSED` : `dTxSAT` est saisi, jamais lu.

---

## Plafond cotisable

### `PLAFOND_SECU_13856_65` — Important, jamais introduit

Le corpus Swift récent porte `PlafondSecu = 13856.65` à partir de juin 2026.
Le CCSS publie **13 856,63 €**.

L'écart vient d'un raccourci : 2 771,33 × 5 = 13 856,65. Mais le maximum
cotisable vaut cinq fois le SSM **non arrondi**, et l'arrondi au centime
intervient une fois sur le SSM et une fois sur le plafond, jamais en cascade.

Le référentiel Flutter lit la valeur publiée. Deux tests l'entourent :
`CC2` compare chaque échéance à la table publiée, et `CC2y` fera échouer toute
tentative future de remplacer la valeur par un calcul.

---

## Barème fiscal et arithmétique

### `BAREME_FISCAL_11_BORNES` — Critique

Onze bornes du barème de retenue étaient fausses, dont une faute de frappe qui
absorbait deux tranches entières et une tranche décalée de 25 €.

Vérification : 1 327 points du calculateur officiel de l'ACD, millésimes 2022
à 2026, **zéro écart**.

### `COTISATION_BRUIT_BINAIRE` — Critique

`myRound(trunc(assiette × taux × 1000) / 1000, 2)` laissait la représentation
binaire décider du dernier centime : **89 594 écarts sur 14 900 010
combinaisons**, soit une ligne sur 167.

Exemple : 0,565 × 100 vaut 56,49999999999999 en virgule flottante ; la
troncature donne 56 au lieu de 57.

`ClsMaths.montantCotisation` travaille désormais en millièmes entiers.

### `ROUNDUP_SAUT_CENTIME` — Important

`roundUP` ajoutait un centime aux montants tombant exactement sur un centime.
Corrigé par la normalisation `_degommer`, tolérance relative de 10⁻¹².

---

## CISSM

### `CISSM_PLAFOND_70` et `CISSM_CALENDRIER_MOIS` — Important

Trois écarts cumulés dans l'application iOS, tous en défaveur du salarié :

1. plafond de **70 €** — montant de l'année d'imposition 2024 — au lieu de
   81 € (art. 139*quater* L.I.R. en vigueur au 01/01/2026) ;
2. normalisation du brut sur les **jours ouvrés du mois** (176 h en juin 2026)
   au lieu de la mensualisation à 173 h ;
3. troncature du brut fictif à l'euro.

Sur 3 000 € en juin 2026 : l'iOS calcule un fictif de 3 052 € et verse 63,94 €
là où la loi en prévoit 81,00 €.

Les trois exemples chiffrés publiés par l'ACD tombent au centime avec la
méthode retenue — 81,00 / 58,68 / 40,50 — et avec aucune des trois variantes
iOS.

---

## Interface

### `CIM_SWITCH_DEAD`, `CIE_SWITCH_DEAD`, `HEURES_CONTRACTUELLES_DEAD` — Modéré

Trois contrôles sans effet, détaillés dans
[`UI_TO_ENGINE_TRACEABILITY.md`](UI_TO_ENGINE_TRACEABILITY.md). Le troisième
portait le texte d'aide « Sert à proratiser le minimum cotisable » alors que
la proratisation utilise un autre champ.

Tous retirés. Le test `UI_RATE_01` interdit désormais qu'un taux affiché
diverge du taux appliqué : les dix lignes du décompte sont recalculées depuis
l'assiette et le taux montrés à l'écran.

---

## PDF

### `PDF_RUSSE_ARABE` — Modéré

La police par défaut du moteur PDF ne couvre ni le cyrillique ni l'arabe : le
document se générait, mais sans glyphes.

Noto Sans et Noto Sans Arabic sont embarquées, avec chaînes de repli — l'arabe
ne contenant aucun caractère latin, un repli est nécessaire pour les chiffres
et les unités. Neuf langues sur dix sont lisibles ; le chinois reste
[une limitation connue](KNOWN_LIMITATIONS.md).

---

## Anomalies volontairement conservées

| Comportement | Raison |
|---|---|
| Troncature des cotisations au millième | Héritée du Swift, origine non documentée. **Effet prouvé nul** : 4,5 M de combinaisons testées, zéro écart avec un arrondi direct — l'arrondi au centime ne dépend que du chiffre des millièmes, que la troncature conserve. Conservée plutôt que retirée sans nécessité. |
| CIE calculé mais non ajouté au net | Parité Apsal. Aucune source consultée ne tranche. Reste en question ouverte. |
| Défaut du moteur en `ModeMoteur.apsal` | Basculer en `legal` changerait tous les résultats livrés. C'est une décision de responsabilité, pas un choix technique. |

---

## Crédit d'impôt énergie

### `CIE_JAMAIS_AJOUTE_AU_NET` — Critique

`CalculSalaire.swift` calcule bien le crédit, puis la formule finale l'oublie :

```swift
if voSalaire.iAnnee == 2023 && voSalaire.iMois < 4 {
    voSalaire.dCIE = CalculCIE(dMntBrut: ...)
}
...
let dResNet = dBrut - PartsTrav() - dCotisDep - dImpot
              + dCI + dCICO2 + dCIC + dCISSM      // dCIE absent
```

Le montant est calculé, stocké, affiché — et perdu. Ce n'est pas un champ
mort : c'est un crédit légal, article 154*septies* L.I.R., qui n'arrive pas
au salarié. **84 € par mois** au plein tarif.

La version Flutter reproduisait le même oubli. `dCIE` entre désormais dans la
somme du net. Test : `CIE_NET_01`.

### `CIE_FENETRE_2022_ABSENTE` — Important

Le dispositif couvre **deux** fenêtres : juillet à décembre 2022, puis janvier
à mars 2023. Le Swift ne teste que `iAnnee == 2023 && iMois < 4` : six mois de
2022 ne produisaient aucun crédit.

Corrigé par `ReferentielCie`. Tests : `CIE_2022_JUL_ACTIVE`,
`CIE_2022_DEC_ACTIVE`.

### `CIE_BORNES_APPROCHEES` — Modéré

L'implémentation portait `brut < 79` et `brut > 8333`, là où les bornes
officielles sont **78** et **8 334**. Le barème est continu à ses jonctions ;
les bornes approchées y créaient une marche.

Tests : `CIE_BORNE_77.99`, `CIE_BORNE_78.00`, `CIE_BORNE_8334.00`,
`CIE_CONTINUITE`.

---

## Assurance dépendance

### `DEPENDANCE_PRORATA_SYSTEMATIQUE` — Important, non reproduit

Le Swift prorate toujours : `dDeducDep = dDeducDep * dHMC / 173`.

Le CCSS ne prévoit la proratisation **que si les heures déclarées sont
inférieures à 150**. À 150 heures et au-delà, l'abattement est intégral.

L'écart joue contre le salarié : à 160 heures, l'iOS ampute l'abattement de
7 %, augmente l'assiette de dépendance, et la cotisation avec.

| Heures | iOS | Officiel |
|---|---|---|
| 149 | prorata | prorata |
| 150 | prorata | **intégral** |
| 160 | prorata | **intégral** |
| 172 | prorata | **intégral** |
| 173 | intégral | intégral |

Le moteur Flutter applique le seuil depuis l'origine — `BUG_FIXED_FROM_SWIFT`.
Tests : groupe `DEP_150H`.

---

## Paramètres historiques

### `PLAFOND_2022_2023_FAUX` — Important, non reproduit

Le Swift retient **10 355,50 €** pour toute l'année 2022, quand le CCSS publie
11 284,77 € en janvier et 11 566,88 € en avril.

Pour 2023, son `switch` n'a que deux cas utiles :

```swift
case 4:  PlafondSecu = 12541.18
case 9:  PlafondSecu = 12854.64
default: PlafondSecu = 12854.64
```

Janvier, février, mars, mai, juin, juillet et août 2023 reçoivent donc tous
12 854,64 €, au lieu de 11 936,98 € puis 12 235,34 € puis 12 541,18 €. Sur les
hauts salaires, l'écart d'assiette est réel.

Le référentiel Flutter porte les onze échéances publiées. Test : `CC2`.

### `MUTUALITE_2024_2025_PERIMEE` — Important, non reproduit

| Année | Classe | Swift | CCSS |
|---|---|---|---|
| 2024 | 1 | 0,72 % | **0,01 %** |
| 2024 | 2 | 1,22 % | **0,01 %** |
| 2024 | 3 | 1,76 % | **0,42 %** |
| 2024 | 4 | 2,84 % | **1,36 %** |
| 2025 | 1 | 0,70 % | **0,07 %** |

2024 reconduit purement 2023. Or la Mutualité y a divisé la classe 1 par
soixante-douze. Le `0,70 %` de 2025 est un décalage de décimale sur `0,07 %`.

Ces valeurs surprennent, et c'est le piège : un référentiel qui reconduit
l'année précédente « parce que la nouvelle valeur semble absurde » manque
exactement ce genre de décision.

---

## Barème fiscal Swift

### `BAREME_SWIFT_PLAGES_INCOHERENTES` — Critique, non reproduit

`BaremeImpot.swift` enchaîne des `if` **indépendants**, non des `else if` :
plusieurs blocs peuvent s'exécuter et s'écraser successivement.

Classe 1, millésime 2025 :

- les plages `1370 – 1555` et `1465 – 1735` se chevauchent ;
- `4015 – 4210` porte `mntlimite = 3955` ;
- `3955 – 4400` porte `mntlimite = 4210` ;
- une plage suivante repart de `4210`.

Classe 2 :

- `6040 – 6420` porte `mntlimite = 6030` ;
- `9100 – 119660`, puis `119660 – 29445` — **borne supérieure inférieure à la
  borne inférieure**, condition jamais vraie.

**Conséquence mesurée.** Sur un brut de 4 575 € en juin 2026, la base
imposable vaut 4 045 € et tombe dans le recouvrement `4015-4210` /
`3955-4400` : l'application iOS retient **574,90 €** au lieu de **578,40 €**.
Elle sous-impose de 3,50 € sur toute la plage.

Le recouvrement produit en outre une **décroissance** de l'impôt : à 4 015 €
de base l'iOS retient 530,55 €, à 4 020 € il retient 528,38 €. Gagner 5 € de
plus fait payer 2 € de moins.

La démonstration ne sort pas du fichier Swift. Un barème progressif est continu
à ses bornes, et

```
4210 × 0,34 − 834,625 = 596,775
4210 × 0,36 − 918,825 = 596,775
```

Les deux tranches se raccordent exactement en 4 210 : c'est là que celle à
36 % commence, pas à 3 955.

Aucune correction n'a été dérivée de ce fichier. Les barèmes Flutter sont
validés contre le référentiel publié par l'ACD et confrontés à 1 327 points de
son calculateur officiel.

**Verrouillage.** `test/bareme_monotonie_test.dart` vérifie désormais trois
propriétés qu'un barème progressif possède nécessairement, sans connaître
aucune valeur attendue : croissance, absence de saut supérieur au taux
marginal maximal, et non-recouvrement des tranches. Ces tests auraient détecté
les onze bornes fausses et ce chevauchement.

---

## Défauts d'API

### `ROUNDUP_DECPLACE_IGNORE` — Mineur

```swift
func RoundUP(dbVal:Double, Decplace:Int) -> Double {
    return ceil(dbVal * 100)/100
}
```

`Decplace` n'est pas utilisé : la fonction force deux décimales. Tous les
appels historiques passent `2`, donc **aucun impact observé** —
`LEGACY_DEFECT_NO_OBSERVED_IMPACT`.

`ClsMaths.roundUP` honore son paramètre.

### `NET_TO_GROSS_INCREMENTAL` — Important, remplacé

`Calcul.swift` cherche le brut par incréments décroissants, de 100 000 € à
0,001 €, dans une boucle `while (dNet < NetRecherche)` **sans retour arrière**.
Dès que le net atteint la cible, la boucle sort : le résultat dépend de
l'échelle des pas, et rien ne garantit que le brut retenu soit le plus proche.

Le Net → Brut Flutter encadre par doublement, puis dichotomie au centime,
compare les deux candidats voisins et **revérifie son résultat**. Il n'a pas
de barème propre : `grossToNet` est sa seule source de vérité.

`LEGACY_NET_TO_GROSS_ALGORITHM_REPLACED`. La boucle Swift n'est jamais
utilisée comme oracle.

### `PARTS_PATRONALES_OBJETS_PARTAGES` — Modéré, non reproduit

```swift
func PartsPtronales() -> Double {
    return dCotisCMS + dCotisCME + dCotisCMP      // champs SALARIÉS
         + dCotisSecuPatr + dCotisMutuPatr
         + dCotisASACPatr + dCotisSATPatr
}
```

Les trois premiers termes sont les champs calculés côté salarié, et
`dCotisSecuPatr` reste à zéro. Tant que les taux coïncident — ce qui est le
cas au Luxembourg pour maladie et pension — le total reste juste. Le jour où
ils divergeraient, la structure ne pourrait plus l'exprimer.

Le modèle Flutter porte six champs patronaux distincts. Tests : groupe
`EMPLOYER_SEPARATION`.
