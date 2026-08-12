# Migration iApsal — Swift/iOS vers Dart/Flutter

**Dossier de transmission — 11 août 2026**

Ce document s'adresse à un lecteur qui ne lit pas de code.

---

## 1. Objectif initial

iApsal existait uniquement en **Swift, pour iOS**. Un seul système
d'exploitation, un seul langage, une seule équipe capable d'y toucher.

La migration visait une **base de code unique** utilisable sur plusieurs
plateformes, tout en conservant la logique métier historique et la précision
des calculs Brut → Net et Net → Brut.

---

## 2. Résultat

> L'application historiquement limitée à Swift/iOS a été migrée vers une base
> Dart/Flutter commune, afin d'élargir la compatibilité plateforme et de
> faciliter la maintenance.

La migration fonctionnelle est faite. Ce qui reste tient à des **décisions
d'entreprise et à des identifiants** — pas à du code.

---

## 3. Ce qui fonctionne

Calcul Brut → Net et Net → Brut, avantages en nature, déductions, trois
classes d'impôt, temps partiel, paramètres datés de 2022 à 2026, historique
des simulations, export PDF, dix langues, sélection automatique ou manuelle
de la langue.

---

## 4. Qualité

Le chiffre qui compte : **311 tests automatisés**, analyse statique sans
aucune remarque.

Mais le nombre importe moins que ce contre quoi ces tests mesurent. Le moteur
est confronté à des **exemples chiffrés publiés par les administrations
luxembourgeoises** — pas à ses propres résultats :

| Confrontation | Points | Écarts |
|---|---:|---:|
| Calculateur officiel de l'ACD, 2022 à 2026 | 1 327 | **0** |
| Exemples officiels du CISSM | 3 | **0** |
| Exemple ACD de gratification | 3 | **0** |
| Circulaire 154quater, exemple 1, mois par mois | 12 | **0** |
| Circulaire 154quater, exemple 2, mois par mois | 24 | **0** |
| Exemples CCSS d'abattement dépendance | 3 | **0** |
| Arithmétique des cotisations, en fractions exactes | 21,9 M | **0** |

---

## 5. Cross-platform

**Attention à ne pas confondre deux choses différentes** : ce que Flutter
sait faire, et ce qu'iApsal a réellement produit.

| Plateforme | Projet présent | Compilé | Statut |
|---|---|---|---|
| Android | oui | **oui**, APK 54 Mo | signature de production à fournir |
| Web | oui | **oui** | prêt |
| iOS | oui | non | Xcode incomplet, CocoaPods absent, compte Apple requis |
| macOS | oui | non testé | à vérifier |
| Windows | oui | non testé | machine Windows requise |
| Linux | oui | non testé | machine Linux requise |

Détail dans `docs/PLATFORM_SUPPORT_MATRIX.md`.

---

## 6. Ce que la migration a révélé

Reprendre les calculs ligne à ligne a mis au jour des défauts que
l'application iOS porte toujours. Ils ne viennent pas de la migration : ils
étaient là avant, invisibles.

**Onze bornes de barème fiscal fausses**, dont une faute de frappe qui
absorbait deux tranches entières et une tranche décalée de 25 €.

**Deux défauts d'arrondi.** L'un faisait sauter un centime entier quand le
montant tombait pile sur un centime. L'autre laissait le hasard binaire
décider du dernier centime **une ligne de cotisation sur 167**. Les deux sont
mesurés et corrigés.

**Un menu sans effet** — le sélecteur « Bonus » était lu mais jamais utilisé
dans le calcul.

**Des taux périmés** : mutualité, accident, santé au travail.

**Un risque juridique**, enfin : l'application versait un crédit d'impôt
fondé sur un projet de loi non promulgué, sans le dire. Il est désormais
signalé à l'écran et sur le PDF.

Chaque correction est documentée avec sa source officielle dans
`AUDIT_FINAL_MIGRATION_SWIFT_FLUTTER.md`.

---

## 7. Avant / après

| Avant — Swift | Après — Flutter |
|---|---|
| iOS uniquement | Android et Web produits, quatre autres cibles configurées |
| Paramètres codés en dur par année | 11 périodes datées, 2022 → 2026 |
| Aucun test automatisé connu | 311 tests, dont 45 oracles officiels |
| Sélecteur de mois limité à 4 mois | 12 mois |
| PDF illisible en russe et en arabe | 9 langues sur 10 lisibles |
| Crédit non promulgué versé en silence | signalé à l'écran et sur le PDF |
| Parts salariales et patronales mélangées | séparées, avec coût employeur |

---

## 8. Risques restants

| Niveau | Risque |
|---|---|
| **BLOCKER** | Identifiant d'application encore `com.example.*` — refusé par Apple et Google |
| **BLOCKER** | Signature Android en clés de debug — refusée par Google Play |
| **HIGH** | Le crédit CIC repose sur le projet de loi 8775, non promulgué |
| **MEDIUM** | PDF en chinois illisible — aucune police CJK embarquée |
| **LOW** | Six traductions non relues par un locuteur natif |

---

## 9. Décisions qui vous reviennent

1. **L'identifiant d'application.** Aujourd'hui `com.example.iapsalFlutter`,
   la valeur par défaut de Flutter. Ni Apple ni Google ne l'accepteront. Une
   forme cohérente serait `lu.<organisation>.apsal`, mais le choix engage la
   propriété du namespace : je ne le tranche pas.

2. **La clé de signature Android.** Elle doit être créée par l'entreprise et
   conservée hors du dépôt. Je n'en génère pas.

3. **Les comptes Apple Developer et Google Play.**

4. **Le mode d'exécution du CIC.** Le moteur sait fonctionner en mode strict
   — seules les dispositions promulguées — ou en compatibilité Apsal. Le
   défaut est aujourd'hui la compatibilité, pour ne pas changer les résultats
   livrés. C'est une décision de responsabilité.

5. **Le chinois dans le PDF.** Une police CJK pèse une quinzaine de
   mégaoctets. Arbitrage entre couverture et taille de l'application.

---

## 10. Recommandation

**READY_WITH_EXTERNAL_BLOCKERS.**

Le moteur de calcul et l'application sont prêts pour une démonstration et
pour des tests internes. La publication sur les stores est bloquée par des
éléments qui ne dépendent pas du code : identifiant d'application, clé de
signature, comptes développeur.
