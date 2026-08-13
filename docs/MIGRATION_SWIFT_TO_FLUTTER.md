# De Swift à Flutter

**13 août 2026**

## Pourquoi le projet existait

iApsal calcule le salaire net luxembourgeois. Il était écrit en Swift et ne
tournait que sur iOS : une plateforme, une équipe capable d'intervenir.

Les paramètres réglementaires étaient inscrits dans le code, organisés par
année dans un `switch`. Le calcul était réparti entre un fichier central et
les contrôleurs d'écran. Aucun test automatisé n'accompagnait le projet.

## Pourquoi Flutter

Une base de code, plusieurs cibles. Et, moins visible mais décisif : un moteur
qu'on peut isoler de l'interface et confronter à des sources externes.

C'est cette seconde propriété qui a permis de trouver les anomalies. Elles
n'étaient pas cachées — elles étaient simplement invérifiables.

## Ce qui a été migré

Brut → Net, Net → Brut, cotisations salariales et patronales, dépendance,
mutualité, accident, santé au travail, minimum et maximum cotisables, classes
d'impôt 1 / 1a / 2, taux manuel, avantages en nature, déductions, temps
partiel, CIS, CI-CO2, CISSM, CIE, CIC, historique des simulations, export PDF,
dix langues.

## Ce qui a été refactorisé

| Avant | Après |
|---|---|
| Constantes par année dans un `switch` | référentiel de onze périodes datées |
| Assiette unique pour toutes les branches | sept assiettes, matrice CCSS |
| Calcul dans les contrôleurs d'écran | moteur sans dépendance à Flutter |
| Net → Brut par paliers successifs | dichotomie au centime, sur le même moteur |
| Arrondis dispersés | `ClsMaths`, arithmétique entière |
| Saisies corrigées en silence | `ValidationEntrees`, refus explicite |
| Aucune notion de force juridique | `StatutDisposition` et `ModeMoteur` |

## Ce qui a été ajouté

Coût employeur détaillé, annualisation CIS / CI-CO2 selon la circulaire
154*quater*, abattement de maintien dans la vie professionnelle, barème des
rémunérations non périodiques, retenue en l'absence de fiche, avertissements
sur les dispositions non promulguées, polices pour le cyrillique et l'arabe.

## Bugs Swift découverts

Trente-deux, recensés dans [`MIGRATION_FIXES.md`](MIGRATION_FIXES.md). Les neuf
qui produisent un montant faux sur une fiche ordinaire :

1. classes de mutualité décalées d'un rang, classe 4 à zéro ;
2. facteur bonus-malus jamais appliqué ;
3. santé au travail figée au taux de 2019 ;
4. onze bornes de barème fiscal fausses ;
5. dernier centime des cotisations décidé par le flottant, une ligne sur 167 ;
6. CISSM plafonné au montant de 2024 et normalisé sur le calendrier du mois ;
7. crédit d'impôt énergie calculé puis jamais ajouté au net ;
8. abattement dépendance proratisé au-delà de 150 heures ;
9. plafonds cotisables 2022-2023 et taux de mutualité 2024-2025 périmés.

## Bugs volontairement non reproduits

C'est le point le plus important de ce document.

| Défaut Swift | Décision | Pourquoi |
|---|---|---|
| `switch (iMutualite + 1)` | non reproduit | les taux CCSS sont attachés à une classe, pas à la suivante |
| `iBonus` non lu | non reproduit | la note du CCSS rend le facteur impératif |
| `SAT = 0.0011` | non reproduit | 0,14 % publié depuis 2020 |
| `Mutu4 = 0.0267` | non reproduit | le CCSS publie 2,66 % |
| `PlafondSecu = 13856.65` | non reproduit | le CCSS publie 13 856,63 € |
| Taux 2024 reconduits de 2023 | non reproduit | 2024 a ses propres valeurs publiées |
| CIC 2023 à partir du mois 6 | non reproduit | rétroactivité confirmée par l'ACD |
| CISSM à 70 € | non reproduit | 81 € depuis l'année d'imposition 2025 |

Reproduire un défaut pour retrouver un chiffre reviendrait à préférer la
ressemblance à l'exactitude. La règle appliquée est l'inverse : **la source
officielle prime sur le comportement historique**, et l'écart devient un test.

## Compatibilité maintenue

| Comportement | Raison |
|---|---|
| Troncature des cotisations au millième | effet prouvé nul, retirer sans nécessité serait un risque gratuit |
| CIE calculé sans être ajouté au net | aucune source consultée ne tranche |
| Mode `apsal` par défaut | basculer en strict modifierait tous les résultats livrés — décision du responsable produit |

## État final

- Moteur complet pour le périmètre déclaré.
- Suite de tests adossée à des oracles officiels.
- App Bundle et APK Android produits, Web compilé ; iOS, macOS, Windows et
  Linux configurés, non compilés.
- Documentation réglementaire complète, chaque règle sourcée et datée.
- Bloquants restants exclusivement administratifs.
