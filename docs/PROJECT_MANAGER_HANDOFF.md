# iApsal — Migration Swift vers Flutter

**Dossier de transmission — 13 août 2026**

Ce document s'adresse à un lecteur qui ne lit pas de code.

---

## Executive summary

L'application iApsal existait uniquement en Swift, pour iOS. Elle a été
portée sur une base Dart / Flutter unique, utilisable sur plusieurs
plateformes.

La migration fonctionnelle est terminée. Le calcul Brut → Net et Net → Brut
est en place, les paramètres luxembourgeois sont versionnés par date, le
moteur est confronté à des exemples chiffrés publiés par les administrations.

Reprendre les calculs ligne à ligne a mis au jour **trente-deux anomalies**,
dont neuf qui produisaient un montant faux sur une fiche ordinaire. La plupart
existaient déjà dans l'application iOS et y existent toujours.

Ce qui reste à faire ne relève pas du code : identifiant d'application, clé de
signature, comptes développeur.

**Recommandation : `READY_WITH_EXTERNAL_BLOCKERS`.**

---

## 1. Situation initiale

Un langage, un système d'exploitation, une équipe capable d'intervenir.

Les paramètres réglementaires — taux de cotisation, plafonds, barèmes —
étaient inscrits directement dans le code, organisés par année. Le calcul
était réparti entre un fichier central et les écrans de saisie. Aucun test
automatisé n'accompagnait le projet.

Ce n'est pas une critique de l'équipe d'origine : c'est la forme normale d'une
application qui a grandi année après année. C'est aussi la forme dans laquelle
une erreur de taux devient invisible.

## 2. Objectif

Une base de code unique, plusieurs plateformes, et des règles de calcul
vérifiables.

## 3. Résultat

> L'application historiquement limitée à Swift/iOS a été migrée vers une base
> Dart/Flutter commune, afin d'élargir la compatibilité plateforme et de
> faciliter la maintenance.

## 4. Architecture, avant et après

| | Avant | Après |
|---|---|---|
| Langage | Swift | Dart |
| Cibles | iOS | Android et Web produits ; iOS, macOS, Windows, Linux configurés |
| Calcul | mêlé aux écrans | moteur isolé, sans dépendance graphique |
| Paramètres | constantes par année | onze périodes datées, choisies par la date de paie |
| Tests | aucun connu | suite complète adossée à des exemples officiels |
| Traçabilité | — | chaque règle porte sa source et son statut juridique |

## 5. Fonctionnalités migrées

| Fonctionnalité | Statut |
|---|---|
| Brut → Net | migré |
| Net → Brut | migré, sur le même moteur |
| Cotisations salariales | migré, avec assiettes différenciées |
| Cotisations patronales | migré, **séparées** des parts salariales |
| Coût employeur | ajouté |
| Assurance dépendance et abattement | migré |
| Mutualité, quatre classes | migré, **décalage corrigé** |
| Accident et bonus-malus | migré, **facteur désormais appliqué** |
| Santé au travail | migré, **taux corrigé** |
| Classes d'impôt 1, 1a, 2 | migré |
| Taux d'imposition manuel | migré |
| Avantages en nature | migré, assiettes différenciées |
| Déductions | migré |
| Temps partiel | migré |
| CIS, CI-CO2, CISSM | migré |
| CIE | migré, **et désormais ajouté au net** |
| CIC | migré, **fenêtres corrigées** |
| AMVP | ajouté, dispositif 2026 |
| Rémunérations non périodiques | ajouté, barème séparé |
| Annualisation des crédits | ajouté |
| Historique | migré |
| Export PDF | migré, **russe et arabe corrigés** |
| Dix langues | migré |
| Crédit d'impôt monoparental | interrupteur présent, **montant non calculé** — voir la section 15 |

**Reprise du projet.** Un développeur qui n'a pas écrit ce code trouvera dans
[`ONBOARDING.md`](ONBOARDING.md) de quoi être opérationnel en une demi-journée :
les cinq règles du projet et leur raison d'être, le moteur en treize étapes, les
tâches courantes avec leurs pièges, et ce qui reste à faire.

## 6. Le moteur de calcul, en une page

Le calcul part du brut et suit un ordre imposé par la réglementation.

1. **Vérification de la saisie.** Une valeur invalide est refusée avec un
   message, jamais corrigée en silence.
2. **Choix de la période.** La date de paie détermine les taux applicables.
   Il y a eu quatre changements de paramètres depuis janvier 2022 ; l'un
   d'eux en cours d'année 2025, un autre en juin 2026.
3. **Décomposition de la rémunération.** Salaire, avantages en nature,
   heures supplémentaires n'entrent pas dans les mêmes cotisations. Le CCSS
   publie une table qui dit lesquels entrent dans lesquelles ; elle est
   transcrite intégralement.
4. **Cotisations**, salariales puis patronales, chacune sur son assiette.
5. **Rémunération semi-nette**, puis abattements.
6. **Impôt**, selon le barème de la classe et du millésime.
7. **Crédits d'impôt**, chacun sous condition de date.
8. **Net**, puis **coût employeur**.

Les arrondis ne sont pas décoratifs : la base imposable est ramenée au
multiple inférieur de 5 €, la retenue au multiple inférieur de 0,10 €, les
crédits au cent supérieur. Ces règles viennent d'un règlement grand-ducal, et
un centime d'écart signale une erreur, pas une approximation acceptable.

## 7. Qualité réglementaire

Le nombre de tests importe moins que ce contre quoi ils mesurent. Le moteur
est confronté à des **exemples chiffrés publiés par les administrations**, pas
à ses propres résultats.

| Confrontation | Points | Écarts |
|---|---:|---:|
| Calculateur officiel de l'ACD, 2022 à 2026 | 1 327 | **0** |
| Table « Paramètres sociaux » du CCSS | ~120 | **0** |
| Exemples officiels du CISSM | 3 | **0** |
| Exemple ACD de gratification | 3 | **0** |
| Circulaire 154*quater*, exemple 1 | 12 | **0** |
| Circulaire 154*quater*, exemple 2 | 24 | **0** |
| Exemples CCSS d'abattement dépendance | 3 | **0** |
| Arithmétique des cotisations, fractions exactes | 21,9 M | **0** |

Ces confrontations sont incluses dans les 622 tests de la section 10.

## 8. Anomalies découvertes pendant la migration

Elles ne viennent pas de la migration. Elles étaient là avant, invisibles.

### Les classes de mutualité étaient décalées d'un rang

L'écran propose quatre classes de cotisation patronale. Le calcul lisait
systématiquement le taux de la **classe suivante**. Un employeur en classe 1
payait le tarif de la classe 2 : 28,50 € au lieu de 6,90 € sur un salaire de
3 000 €.

**Et la classe 4 ne payait rien du tout.** Le décalage la faisait sortir du
tableau, et le calcul retenait alors zéro. L'employeur le plus lourdement
taxé était facturé à néant.

C'est ce seul défaut qui explique l'essentiel de l'écart de coût employeur
entre les deux applications.

### Le menu bonus-malus ne servait à rien

L'assurance accident se calcule sur un taux de base multiplié par un facteur
propre à l'entreprise. L'écran iOS propose ce facteur dans un menu. Le calcul
ne le lisait jamais.

Trois autres champs de saisie étaient dans le même cas : le taux d'accident,
le taux de santé au travail, et un champ d'heures dont le texte d'aide
décrivait une fonction qu'il n'avait pas.

### Un taux de cotisation figé depuis 2019

La santé au travail est passée de 0,11 % à 0,14 % en 2020. La valeur était
inscrite hors du tableau par année : elle n'a jamais changé. L'écran affichait
pourtant 0,14 — la bonne valeur, que le calcul ignorait.

### Le crédit conjoncturel était versé pendant quatre ans de trop

Ce point concerne la version Flutter, pas l'iOS : le crédit était accordé de
2022 à 2026 sans interruption, alors qu'il n'existe que sur deux périodes —
l'année 2023, puis juin à décembre 2026. Jusqu'à 27 € par mois accordés sans
fondement. Corrigé.

Le même crédit était par ailleurs versé de moitié en 2023, où il est dû en
entier.

### Onze bornes de barème fiscal fausses

Dont une faute de frappe qui absorbait deux tranches entières.

### Deux défauts d'arrondi

L'un ajoutait un centime aux montants tombant pile sur un centime. L'autre
laissait le hasard de la représentation binaire décider du dernier centime
**une ligne de cotisation sur 167**. Les deux sont mesurés et corrigés.

### Des paramètres périmés

Plafond cotisable 2026 calculé au lieu d'être lu — deux centimes d'écart avec
la valeur publiée. Mutualité classe 4 à 2,67 % au lieu de 2,66 %. Taux 2024
purement reconduits de 2023, alors que la Mutualité avait divisé ses classes
par soixante-dix cette année-là.

### Un crédit d'impôt versé sur un texte non voté

L'application versait un crédit fondé sur un projet de loi, sans le dire.
C'est désormais signalé à l'écran et sur le document PDF.

Le registre complet, avec sources et tests :
[`MIGRATION_FIXES.md`](MIGRATION_FIXES.md).

## 9. Pourquoi les résultats peuvent différer de l'ancien iApsal

**Une différence avec l'application Swift n'est pas automatiquement une
régression.** Dans plusieurs cas, la migration a permis d'identifier une
anomalie historique et d'aligner la nouvelle version sur les références
officielles.

L'ordre de priorité retenu pour trancher chaque désaccord :

```
1. Loi ou règlement luxembourgeois en vigueur
2. Publication officielle ACD / CCSS
3. Exemple chiffré officiel
4. Comportement de l'application Apsal
5. Application Swift historique
```

Trois exemples concrets, sur un salaire de 3 000 € en juin 2026 :

| Poste | Ancienne app | Nouvelle app | Pourquoi |
|---|---|---|---|
| Coût employeur | 397,80 € | 374,18 € | classes de mutualité décalées, bonus-malus ignoré, santé au travail périmée |
| CISSM | 63,94 € | 81,00 € | plafond de 2024 encore appliqué ; les trois exemples publiés par l'ACD donnent la nouvelle valeur |
| Crédit conjoncturel en 2025 | 0 € | 0 € | identique — mais la version Flutter antérieure versait à tort |

Chaque écart est documenté, sourcé et verrouillé par un test.

## 10. Tests

**622 tests passent**, mesurés le 13 août 2026 par
`./scripts/final_validation.sh`. Analyse statique sans remarque.

Ce chiffre n'a d'intérêt que par ce qu'il mesure : la moitié de ces tests
confrontent le moteur à des exemples publiés par les administrations, pas à
ses propres résultats.

## 11. Cross-platform

État **mesuré** le 13 août 2026.

| Plateforme | Compilé | Artefact | Statut |
|---|---|---|---|
| Android — App Bundle | **oui** | 46,0 Mo | format attendu par Google Play ; signature de production à fournir |
| Android — APK | **oui** | 57,8 Mo | — |
| Web | **oui** | `build/web` | prêt |
| macOS | non | — | Xcode incomplet |
| iOS | non tenté | — | Xcode complet, CocoaPods et compte Apple requis |
| Windows, Linux | non tenté | — | machines correspondantes requises |

Détail dans [`PLATFORM_SUPPORT_MATRIX.md`](PLATFORM_SUPPORT_MATRIX.md).

## 12. PDF et langues

Neuf langues sur dix produisent un document lisible. Le chinois nécessite une
police d'environ 16 Mo, ce qui est un arbitrage de taille d'application plus
qu'un problème technique.

## 13. Sécurité et publication

Aucun secret dans le dépôt. Aucune donnée envoyée à un tiers. Les simulations
restent sur l'appareil.

Bloquants : identifiant `com.example.*` refusé par Apple et Google ; signature
Android en clés de debug, refusée par Google Play.

## 14. Risques restants

| Niveau | Risque |
|---|---|
| **Bloquant** | identifiant d'application encore `com.example.*` |
| **Bloquant** | signature Android en clés de debug |
| **Élevé** | le crédit conjoncturel 2026 repose sur un projet non promulgué |
| **Moyen** | PDF chinois illisible |
| **Faible** | six traductions non relues par un locuteur natif |

## 15. Décisions qui vous reviennent

1. **L'identifiant d'application.** Une forme cohérente serait
   `lu.<organisation>.apsal`, mais le choix engage la propriété du namespace.
2. **La clé de signature Android.** À créer par l'entreprise, à conserver hors
   du dépôt.
3. **Les comptes Apple Developer et Google Play.**
4. **Le mode d'exécution par défaut.** Le moteur sait fonctionner en mode
   strict — seules les dispositions promulguées — ou en compatibilité avec
   l'application existante. Le défaut est aujourd'hui la compatibilité, pour
   ne pas modifier les résultats livrés. C'est une décision de responsabilité.
5. **Le chinois dans le PDF.** Arbitrage entre couverture et taille.
6. **Le crédit d'impôt monoparental.** L'interrupteur est présent à l'écran,
   comme dans l'application iOS ; le montant n'est pas calculé, comme dans
   l'application iOS.

   La raison n'est pas un oubli. Le CIM dépend du **revenu imposable ajusté
   annuel** du contribuable et des **allocations perçues par l'enfant** — deux
   données qu'un simulateur brut → net ne connaît pas. Il n'est d'ailleurs pas
   calculé par l'employeur : l'administration le détermine et l'inscrit sur la
   fiche de retenue, que l'employeur applique.

   L'approche recommandée est donc un **champ de saisie du montant mensuel**,
   sur le modèle de l'abattement de maintien dans la vie professionnelle, déjà
   traité ainsi. Le déduire d'un revenu annuel présumé donnerait un chiffre
   faux dès qu'il y a une prime ou un changement d'employeur.

**Décision prise le 13 août 2026** — parité : le moteur **reste conforme** aux
sources officielles. Les trois écarts avec Apsal (mutualité décalée, santé au
travail périmée, chevauchement de tranches fiscales) sont assumés et
documentés.

## 16. Recommandation

**`READY_WITH_EXTERNAL_BLOCKERS`.**

Le moteur et l'application sont prêts pour une démonstration et pour une
validation interne. La publication sur les stores est bloquée par des éléments
qui ne dépendent pas du code.

## 17. Après la migration

Améliorations possibles, aucune n'étant nécessaire à la mise en service :

- crédit d'impôt monoparental ;
- entrée et sortie en cours de mois ;
- rémunérations non périodiques dans le flux principal ;
- police chinoise ;
- relecture des traductions par des locuteurs natifs ;
- compilations macOS, Windows et Linux vérifiées en intégration continue.
