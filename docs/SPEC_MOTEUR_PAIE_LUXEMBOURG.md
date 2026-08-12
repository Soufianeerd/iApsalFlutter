# Spécification technique — moteur de paie luxembourgeois iApsal

**Version 2 · 11 août 2026**

> **Étapes 1 à 5 réalisées.** `flutter analyze` sans remarque, **240 tests
> verts**. Voir § 4.5, § 4.6 et § 4.7 de
> `AUDIT_FINAL_MIGRATION_SWIFT_FLUTTER.md`. Restent les étapes 6 à 10 du § 9 —
> celles qui changent la nature du produit ou demandent des sources non
> consultées.

Ce document est une spécification, pas un rapport d'audit. L'audit reste
`AUDIT_FINAL_MIGRATION_SWIFT_FLUTTER.md`, dont les constats sont ici tenus
pour acquis et non répétés.

---

## 0. Définition retenue de « précision maximale »

La cible **n'est pas** un résultat à 10⁻²⁶ de centime. Le droit luxembourgeois
arrondit lui-même à plusieurs étapes ; une précision interne poussée serait
détruite trois lignes plus loin par un arrondi réglementaire.

La définition retenue est :

> **Aucune erreur de virgule flottante en interne, arrondis légaux appliqués
> exactement au bon moment, et résultat final identique au centime que produit
> l'application littérale des textes.**

Trois conséquences directes, qui structurent tout le reste :

1. Toute grandeur monétaire doit être **exacte** jusqu'à l'arrondi légal qui la
   clôt. En pratique : entiers ou rationnels, jamais `double`.
2. Chaque arrondi doit être une **fonction nommée**, correspondant à une règle
   citée. Pas de `.round()` générique.
3. Un test dont l'oracle est écrit en `double` ne prouve rien. Les oracles se
   écrivent en entiers ou en fractions.

---

## 1. Défaut prioritaire — `_cotisation` ✅ **CORRIGÉ**

**C'est le point le plus important de ce document.** Il a été découvert en
recalculant le PDF de simulation à 5 000 €, et il n'était pas connu de l'audit.

> **État : corrigé et validé.** `ClsMaths.montantCotisation` remplace
> l'écriture fautive. Un groupe **Z** de 6 tests à oracle entier le couvre. Deux points de référence ont bougé — accident 5,52 → 5,53 €
> à 1 000 €, 27,62 → 27,63 € à 5 000 € — le net n'a pas bougé.
> La section ci-dessous est conservée telle quelle : elle documente le défaut
> et sa mesure.

### 1.1 Le code fautif

`lib/calculators/calcul_salaire.dart` :

```dart
double _cotisation(double assiette, double taux) {
  if (assiette <= 0 || taux <= 0) return 0.0;
  final double brut = assiette * taux * 1000;
  return _maths.myRound(brut.truncateToDouble() / 1000, 2);
}
```

La valeur est tronquée au **millième**, puis arrondie au **centime**. Après la
troncature, elle est donc un multiple exact de 0,001. Multipliée par 100 dans
`myRound`, elle tombe sur un **demi-entier** — et c'est là que tout casse.

### 1.2 Dissection d'un cas réel

Assurance accident à 0,5525 %, assiette 102,27 € :

```
102,27 × 0,005525 × 1000  =  565.0417499999999
troncature                =  565            →  0,565 €
0,565 × 100               =  56.49999999999999      ← devrait valoir 56,5
floor(56.4999… + 0,5)     =  56             →  0,56 €
valeur exacte             =  113/200 = 0,565 → arrondi commercial : 0,57 €
```

Le résultat est faux d'un centime. Et la correction `_degommer` du § 2.3 de
l'audit **ne s'y applique pas** : elle ramène une valeur vers l'entier voisin,
or ici la valeur vise un demi-entier.

### 1.3 Ampleur mesurée

Balayage au centime de 100 € à 15 000 €, pour dix taux du barème, comparé à un
calcul en **fractions exactes** :

| Taux | Écarts (version actuelle) | Écarts (correction proposée) |
|---|---:|---:|
| Accident 0,5525 % | 10 317 | **0** |
| Accident 0,7150 % | 7 944 | **0** |
| Accident 0,6500 % | 8 959 | **0** |
| Maladie soins 2,80 % | 8 141 | **0** |
| Maladie espèces 0,25 % | 9 213 | **0** |
| Pension 8,50 % | 10 072 | **0** |
| Dépendance 1,40 % | 8 127 | **0** |
| Mutualité classe 1 0,23 % | 7 927 | **0** |
| Mutualité classe 4 2,66 % | 8 657 | **0** |
| Santé au travail 0,14 % | 10 237 | **0** |
| **Total** | **89 594** sur 14 900 010 | **0** |

Soit **environ 0,6 % des montants**, c'est-à-dire **une ligne de cotisation sur
167**. Le sens de l'erreur est arbitraire : il dépend du bit de poids faible,
pas d'une règle.

### 1.4 Le cas est visible dans le PDF livré

Ligne « Assurance accident » à 5 000 € :

```
0,0065 × 0,85             =  0.0055249999999999995     ← sous 0,005525
5 000 × ce taux × 1000    =  27624.999999999996
troncature                =  27624   →  27,624 €  →  27,62 €
valeur exacte             =  27,625 €              →  27,63 €
```

Le PDF affiche **27,62 €**. La valeur exacte est **27,63 €**. Le total patronal
imprimé, 623,62 €, devrait être 623,63 €.

### 1.5 Correction proposée

Rester en **millièmes entiers** de bout en bout :

```dart
double _cotisation(double assiette, double taux) {
  if (assiette <= 0 || taux <= 0) return 0.0;
  // millièmes, entier — la troncature légale s'opère ici, sur une valeur
  // débarrassée du bruit binaire
  final int milliemes = _degommer(assiette * taux * 1000).truncateToDouble().toInt();
  // arrondi commercial au centime, exact : (m + 5) ÷ 10
  return ((milliemes + 5) ~/ 10) / 100;
}
```

**Zéro divergence sur les 14 900 010 points balayés.**

> **Réserve à lever avant d'appliquer.** La troncature au millième vient du
> Swift d'origine ; je n'ai trouvé aucun texte du CCSS qui la prescrive. La
> correction ci-dessus conserve ce comportement et se borne à le rendre
> déterministe. Si le CCSS prescrit en réalité un arrondi direct au centime
> sans passage par le millième, c'est cette règle-là qu'il faut coder, et le
> § 3.2 devient à revoir. **À confirmer sur source officielle.**

---

## 2. État vérifié du moteur actuel

Ce qui est **déjà conforme** et ne doit pas être refait :

| Élément | État | Preuve |
|---|---|---|
| Référentiel daté, 11 périodes | ✅ | aucun taux n'est une constante globale |
| Base fiscale au multiple inférieur de 5 € | ✅ | `impots.dart`, les trois barèmes |
| Retenue au multiple inférieur de 0,10 € | ✅ | idem |
| Accident stocké en base × facteur | ✅ | `tauxAccident(facteur)` |
| Assiette dépendance non plafonnée, abattue | ✅ | `_abattementDependance` |
| Abattement proratisé sous 150 h sur 173 h | ✅ | idem |
| Assiette espèces sur le numéraire seul | ✅ | `assietteEspeces` |
| Minimum cotisable proratisé aux heures | ✅ | `_minimumCotisable` |
| Heures décimales conservées | ✅ | pas d'arrondi à l'heure |
| CISSM : 81 €, 173 h, proratisation | ✅ | 3 exemples ACD reproduits |
| Net → Brut appelle le même `grossToNet` | ✅ | `rechercherBrutPourNet` |
| Net → Brut discret au centime | ✅ | dichotomie sur entiers de centimes |
| Net → Brut revérifié après convergence | ✅ | étape 4 de la recherche |
| Arrondi au cent supérieur exact | ✅ | corrigé, § 2.3 de l'audit |
| 240 tests, `analyze` propre | ✅ | log du 11/08/2026 |

**L'architecture recommandée est donc déjà en place à 80 %.** Ce qui manque
est listé au § 6.

---

## 3. Règles d'arrondi — à nommer explicitement

Aucune de ces opérations ne doit s'écrire `value.round()`.

| Fonction | Règle | Où elle s'applique | Source |
|---|---|---|---|
| `floorToFiveEuros(x)` | multiple inférieur de 5 € | base imposable, avant barème | ACD |
| `floorToTenCents(x)` | multiple inférieur de 0,10 € | retenue d'impôt | ACD |
| `ceilToCent(x)` | cent supérieur | CISSM, CIS, CI-CO2, CIC | art. 139quater L.I.R. et textes crédits |
| `floorToEuro(x)` | euro inférieur | brut annuel présumé du CIS | ACD |
| `roundHalfUpToCent(x)` | commercial, 0,5 monte | cotisations CCSS | à confirmer (§ 1.5) |
| `truncToMille(x)` | troncature au millième | cotisations, avant arrondi | héritée du Swift, **non sourcée** |

> **État au 11/08/2026.** `planchierCinqEuros`, `planchierDixCentimes` et
> `montantCotisation` (troncature au millième + arrondi commercial) sont en
> place dans `ClsMaths` et utilisées par `impots.dart` et `calcul_salaire.dart`.
> `ceilToCent` existe sous le nom `roundUP`. Seul `floorToEuro` reste à écrire :
> il ne servira qu'à la régularisation annuelle du CIS, étape 10.

### 3.1 Écriture exacte de chacune

En centimes entiers, `c` = montant × 100 arrondi à l'entier depuis une valeur
exacte :

```
floorToFiveEuros : (c ÷ 500) × 500                    [division entière]
floorToTenCents  : (c ÷ 10) × 10
ceilToCent       : déjà en centimes — rien à faire
floorToEuro      : (c ÷ 100) × 100
roundHalfUpToCent: depuis les millièmes m : (m + 5) ÷ 10
```

Toutes en division entière, donc exactes. Aucune ne doit passer par un `double`.

### 3.2 Point ouvert

`truncToMille` n'est **pas sourcée**. Elle vient du Swift. Trois hypothèses,
qu'il faut départager sur texte officiel :

1. Le CCSS prescrit effectivement un calcul au millième puis arrondi au centime.
2. Le CCSS prescrit un arrondi direct au centime, et la troncature Swift est un
   artefact d'implémentation.
3. Le CCSS ne prescrit rien par ligne et n'arrondit que l'assiette globale.

**Tant que ce point n'est pas tranché, la correction du § 1.5 est la bonne :**
elle rend déterministe le comportement existant sans en changer la règle.

---

## 4. Référentiel de paramètres

### 4.1 Structure imposée

Aucun taux ne doit exister hors d'une période. Chaque paramètre porte :

```
value          valeur exacte, en fraction ou en entier d'unité
validFrom      date d'entrée en vigueur
validUntil     date de fin, nulle si toujours applicable
legalSource    publication (CCSS avis, ACD, RGD…)
legalArticle   article ou référence précise
roundingRule   fonction d'arrondi associée
calculationBase assiette à laquelle il s'applique
status         enacted | proposed | historical
```

Les taux doivent être stockés en **fractions exactes**, non en flottants :

| Taux | À stocker | Pas |
|---|---|---|
| Accident 0,85 | `5525 / 1 000 000` | `0.005525` |
| CIC tranche 3 | `37 / 2500` | `0.0148` |
| CISSM dégressivité | `81 / 600` | `0.135` |
| Mutualité classe 1 | `23 / 10 000` | `0.0023` |

### 4.2 Jeu applicable au 01/06/2026

| Paramètre | Valeur | Vérifié |
|---|---|---|
| Indice | 992,24 | ✅ dans le code |
| SSM non qualifié | 2 771,33 € | ✅ |
| Minimum cotisable | 2 771,33 € | ✅ |
| Maximum cotisable | 13 856,63 € | ✅ |
| Abattement dépendance | 692,83 € | ⚠️ voir § 4.4 |
| Maladie soins — salarié | 2,80 % | ✅ |
| Maladie espèces — salarié | 0,25 % | ✅ |
| Pension — salarié | 8,50 % | ✅ |
| Dépendance | 1,40 % | ✅ |
| Maladie soins — employeur | 2,80 % | ✅ |
| Maladie espèces — employeur | 0,25 % | ✅ |
| Pension — employeur | 8,50 % | ✅ |
| Accident — base | 0,65 % | ✅ |
| Mutualité classes 1 à 4 | 0,23 / 0,95 / 1,56 / 2,66 % | ✅ |
| Santé au travail | 0,14 % | ✅ |
| CISSM maximum | 81 € | ✅ |
| CIS maximum | 600 €/an | ✅ |
| CI-CO2 maximum | 216 €/an | ✅ |
| Barème fiscal | tarif du 01/01/2025 | ✅ |
| CIC | projet 8775, **non promulgué** | ⚠️ § 6.5 |

### 4.3 Jeu 2025 — à conserver, pas à écraser

Les captures de l'écran de paramètres d'Apsal correspondent à ce jeu :
pension employeur 8,00 %, accident base 0,70 %, mutualité classe 1 0,07 %.
Ces valeurs sont **déjà dans le référentiel** et doivent y rester.

### 4.4 Abattement dépendance — risque latent

Le code calcule `SSM / 4 = 692,8325` puis arrondit au centime, ce qui donne
**692,83 €**, la valeur publiée. Le résultat est donc juste — **par
coïncidence arithmétique**, non par construction.

Si le CCSS publie un jour une valeur qui n'est pas exactement `SSM / 4`
arrondi, le moteur divergera silencieusement. L'abattement doit devenir un
**paramètre publié versionné**, avec le calcul `SSM / 4` conservé seulement en
contrôle de cohérence.

---

## 5. Chaîne de calcul Brut → Net — ordre normatif

Une seule fonction canonique. Le Net → Brut l'appelle, il ne la duplique pas.

```
 1. Charger le référentiel applicable à la date de paie
 2. Qualifier chaque élément de rémunération
      périodique / non périodique / avantage en nature
      heures supplémentaires : base et majoration séparées
      exonéré / imposable
 3. Construire chaque assiette CCSS
      soins, pension       : brut social, minimé et plafonné
      espèces              : numéraire seul, minimé et plafonné
      accident, mutualité,
      santé au travail     : brut social, minimé et plafonné
      dépendance           : brut social HORS majoration heures sup.,
                             NI minimé NI plafonné, moins abattement
 4. Appliquer minimum cotisable et plafond, proratisés aux heures
 5. Calculer chaque cotisation séparément, sur son assiette
 6. Base fiscale = brut social − cotisations déductibles − déductions
      la contribution dépendance N'EST PAS déductible
 7. Appliquer les paramètres de la fiche de retenue
 8. floorToFiveEuros(base fiscale)
 9. Retenue selon le barème officiel de la période
10. floorToTenCents(retenue)
11. Crédits, chacun avec son propre arrondi au cent supérieur
      CIS, CI-CO2, CISSM, CIC si juridiquement activé
12. Contribution dépendance
13. Net = brut − cotisations salariales − dépendance − retenue + crédits
14. Cotisations patronales, chacune sur son assiette
15. Coût employeur = brut + cotisations patronales
```

**Ne jamais écrire `brut × 12,4725 %`** pour la part patronale. Le total est un
résultat, pas une formule : chaque branche a sa propre assiette et son propre
arrondi.

---

## 6. Extensions à spécifier — les cinq manques

Aucun n'est un défaut : ce sont des capacités absentes.

### 6.1 Arithmétique décimale

`double` doit disparaître du chemin monétaire : `calcul_salaire.dart`,
`impots.dart`, `cls_maths.dart`.

Deux options :

| Option | Avantage | Coût |
|---|---|---|
| **Centimes entiers (`int`)** | exact, rapide, sans dépendance | il faut choisir l'unité par grandeur (centimes, millièmes) et gérer les changements d'échelle |
| **`package:decimal`** | lisible, arithmétique exacte sur les rationnels décimaux | dépendance externe, plus lent, ne représente pas 37/2500 comme fraction |

**Recommandation : centimes entiers**, avec passage temporaire en `Rational`
pour les taux fractionnaires (37/2500, 81/600). Les 240 tests actuels servent
de filet ; ils doivent tous rester verts sans être modifiés — sauf ceux dont
l'oracle est lui-même en `double`, à réécrire en entiers **avant** la
migration, pas après.

### 6.2 Décomposition du brut par nature

`Salaire.dBrut` est aujourd'hui un scalaire. Il doit devenir une structure :

```
periodicCash            rémunération périodique en numéraire
nonPeriodicCash         primes, gratifications, 13e mois
benefitsInKind          avantages en nature
overtimeBase            heures supplémentaires, rémunération normale
overtimeSupplement      majoration des heures supplémentaires
exemptElements          éléments exonérés
```

Conséquences directes :

- la majoration d'heures supplémentaires est **exclue de l'assiette
  dépendance** ;
- le CISSM calcule le brut fictif en proratisant la part périodique
  **mais pas** les avantages en nature ;
- les revenus non périodiques relèvent d'un barème fiscal distinct.

> Exemple ACD cité dans l'analyse transmise : salaire 1 500 € + avantage
> voiture 300 €, mi-temps → brut fictif = `(1 800 − 300) × 168/84 + 300 =
> 3 300 €`, et non `1 800 × 2 = 3 600 €`. **À vérifier sur la source ACD
> avant implémentation** — je ne l'ai pas consultée directement.

### 6.3 Modes de fiche de retenue

Aujourd'hui : une classe (1 / 1a / 2) et un interrupteur de taux manuel.
Il faut trois modes explicites :

```
TaxMode.bareme        classe + modérations portées sur la fiche
TaxMode.fixedRate     taux fixe inscrit sur la fiche
TaxMode.noTaxCard     classe 1, taux plancher
```

> Le taux plancher en l'absence de fiche est indiqué à **33 %** dans l'analyse
> transmise. **À confirmer sur Guichet.lu avant codage** — je ne l'ai pas
> vérifié.

L'entrée « Assimilé » restituée (§ 5.3 de l'audit) est un cas particulier de
`TaxMode.fixedRate` et devra y être rattachée.

### 6.4 Régularisation annuelle du CIS

Le moteur applique `formule(brut mensuel × 12) ÷ 12`. Correct pour un salaire
fixe, insuffisant dès qu'il y a des primes.

La règle attend une **rémunération annuelle présumée**, arrondie à l'euro
inférieur, avec régularisation lors des variations et à la dernière allocation
de l'année. Cela suppose de connaître l'historique de l'année, donc un modèle
multi-périodes — **changement d'échelle du produit**, à arbitrer.

### 6.5 Statut juridique du CIC ✅ **FAIT**

> **État : en place, 10 tests (groupe AA).** `StatutDisposition` sur chaque
> période, `ModeMoteur` sur la simulation — donc sauvegardé avec elle.
> Avertissement en tête de l'écran de résultat et encadré dans le PDF.
> **Le défaut reste `apsal`** : le comportement livré est préservé, mais il
> n'est plus tacite. Le rendre strict tient en un mot, dans `salaire.dart`.
> Voir § 4.6 de l'audit.

Le CIC repose sur le **projet de loi 8775**, toujours « en commission » à la
Chambre.

À mettre en place :

```
CIC_2026.status = proposed
```

et deux modes d'exécution :

```
EngineMode.legal      n'applique que les dispositions promulguées
EngineMode.apsal      reproduit le comportement de l'application publiée
```

En mode `legal`, le CIC est nul et une mention l'indique à l'écran et dans le
PDF. En mode `apsal`, il est appliqué avec un avertissement explicite.

**C'est le point le plus risqué juridiquement du produit** : verser un crédit
sur une base non promulguée engage l'utilisateur.

---

## 7. Net → Brut

L'implémentation actuelle est saine sur l'essentiel : elle appelle le même
`grossToNet`, travaille en centimes entiers, et revérifie le résultat.

Deux faiblesses restent :

### 7.1 La dichotomie suppose la monotonie

Le net n'est pas strictement croissant : les crédits créent des discontinuités
aux seuils — CISSM à 1 800 / 3 000 / 3 600 €, CIC à 1 125 / 1 250 / 2 100 /
4 600 / 9 500 €, CIS et CI-CO2 à 40 000 / 80 000 € annuels.

Procédure à spécifier :

```
1. Extraire les points de rupture du référentiel de la période
2. Découper le domaine du brut en intervalles monotones
3. Dichotomie dans chaque intervalle
4. Balayer exhaustivement les centimes de part et d'autre de chaque rupture
5. Revérifier chaque candidat par grossToNet()
```

### 7.2 La solution peut être un intervalle, pas un point

Les arrondis rendent la fonction discrète : plusieurs bruts peuvent produire
exactement le même net. L'API doit le dire, au lieu d'en choisir un en silence :

```
{ exact: true, minGross: …, maxGross: …, selectedGross: … }
```

Et si aucun brut au centime ne donne exactement le net demandé :

```
{ exact: false,
  targetNet: 2500.00,
  lower: { gross: …, net: 2499.99 },
  upper: { gross: …, net: 2500.01 } }
```

**Ne jamais retourner un brut à plus de deux décimales.** Le salaire versé et
déclaré fonctionne en centimes ; la réglementation crée volontairement une
fonction discrète.

---

## 8. Plan de tests

Chaque étape s'accompagne de ses tests, écrits **avant** la modification.

| # | Objet | Oracle |
|---|---|---|
| T1 | `_cotisation` sur 14,9 M de points | fractions exactes |
| T2 | Chaque fonction d'arrondi isolément | division entière |
| T3 | Les 3 exemples officiels CISSM | ACD |
| T4 | Retenue d'impôt, 1 327 points | calculateur ACD |
| T5 | Non-régression : les 240 tests actuels | inchangés |
| T6 | Aller-retour Brut→Net→Brut aux ruptures | `grossToNet` |
| T7 | Bornes de chaque tranche, ±1 centime | fractions exactes |
| T8 | Bascules de période aux dates charnières | référentiel |

**Règle absolue :** aucun oracle en `double`. Deux oracles se sont déjà révélés
faux dans ce projet pour cette raison (§ 8.1 de l'audit).

---

## 9. Ordre de réalisation recommandé

| Étape | Contenu | Risque | Prérequis |
|---|---|---|---|
| ~~**1**~~ | ~~Correction de `_cotisation` (§ 1.5)~~ — **fait** | — | — |
| ~~**2**~~ | ~~Réécriture des oracles de test en entiers~~ — **fait** | — | — |
| ~~**3**~~ | ~~Fonctions d'arrondi nommées (§ 3)~~ — **fait** | — | — |
| ~~**4**~~ | ~~Abattement dépendance en paramètre publié (§ 4.4)~~ — **fait** | — | — |
| ~~**5**~~ | ~~Statut `proposed` du CIC et modes moteur (§ 6.5)~~ — **fait** | — | — |
| **6** | Passage en centimes entiers (§ 6.1) | **élevé** | étapes 2 et 3 |
| **7** | Ruptures dans le Net → Brut (§ 7.1) | moyen | étape 6 |
| **8** | Décomposition du brut par nature (§ 6.2) | **élevé** | étape 6, sources ACD |
| **9** | Modes de fiche de retenue (§ 6.3) | moyen | étape 8, sources |
| **10** | Régularisation annuelle du CIS (§ 6.4) | **élevé** | modèle multi-périodes |

Les étapes 2 à 4 sont indépendantes et peuvent être faites tout de suite. Les
étapes 8 à 10 changent la nature du produit : elles ajoutent des champs de
saisie à l'écran et transforment un simulateur rapide en moteur de paie.

**Prochaine étape recommandée : la 2.** Réécrire en entiers les oracles de test
encore exprimés en `double`. Elle ne modifie aucun comportement, mais elle est
le prérequis de l'étape 6 — sans elle, la migration en centimes entiers serait
jugée par des oracles qui portent eux-mêmes le défaut qu'ils doivent détecter.
Trois oracles se sont déjà révélés faux dans ce projet pour cette raison :
F7, X5 et mon premier Z4.

---

## 10. Zones non confirmées

À ne pas coder tant qu'une source officielle n'a pas été consultée
directement. Je n'ai pas vérifié ces points moi-même.

| # | Point | Ce qu'il faut consulter |
|---|---|---|
| Z1 | Troncature au millième des cotisations | avis CCSS aux employeurs |
| Z2 | Taux plancher sans fiche de retenue (33 % ?) | Guichet.lu, retenue sur salaires |
| Z3 | Seuil de 3 000 € des revenus non périodiques pour le CISSM | ACD, exemples CISSM |
| Z4 | Non-annualisation des avantages en nature dans le brut fictif | ACD, exemples CISSM |
| Z5 | 1,70 % prestations familiales — employeurs publics | avis CCSS |
| Z6 | Exclusion de la majoration d'heures sup. de l'assiette dépendance | ACD, calcul rémunération |
| Z7 | Statut du projet de loi 8775 | Chambre des Députés, dossier 8775 |
| Z8 | Valeur publiée de l'abattement dépendance par période | CCSS, assiettes de cotisation |

---

## 11. Ce que ce document ne traite pas

- La police Unicode du PDF (ru, zh, ar illisibles) — sans lien avec le calcul.
- L'écran Vidéos, non migré.
- La relecture native des six traductions ajoutées.
- Le déploiement et les identifiants d'application.
