# Questions ouvertes

**13 août 2026**

Uniquement les points **réellement non résolus**. Ce qui a été tranché sur
source officielle est parti dans
[`REGULATORY_COMPLIANCE_MATRIX.md`](REGULATORY_COMPLIANCE_MATRIX.md).

---

## Q1 · Barème des rémunérations non périodiques, transcription complète

| | |
|---|---|
| **Question** | La table complète du Mémorial A n° 590 du 24/12/2024 |
| **Statut** | `OFFICIAL_ADMINISTRATIVE_RULE` sur la règle, transcription **partielle** |
| **État actuel** | une cellule transcrite et testée ; `taux()` retourne `null` — jamais 0 — pour les cellules absentes |
| **Impact** | limite le champ couvert. **Ne fausse aucun calcul** : une cellule inconnue est signalée, pas devinée |
| **Action** | transcrire la table complète depuis le Mémorial |

---

## Q2 · Police CJK du PDF

| | |
|---|---|
| **Question** | Embarquer le chinois ? |
| **Statut** | décision produit, pas réglementaire |
| **Contrainte** | Noto Sans CJK SC pèse environ 15,7 Mo, contre 1,7 Mo pour les neuf autres langues réunies. Le dépôt officiel ne le publie qu'en OTF/CFF, quand `pw.Font.ttf()` attend du TrueType |
| **Impact** | PDF chinois illisible. Aucun effet sur les calculs |
| **Action** | vérifier d'abord que le paquet `pdf` accepte un OTF/CFF, avant de télécharger 16 Mo |

---

## Q3 · Crédit d'impôt monoparental

| | |
|---|---|
| **Question** | Implémenter l'article 154*ter* ? |
| **Statut** | non implémenté |
| **État actuel** | l'interrupteur qui l'annonçait a été retiré — il ne faisait rien, ni ici ni dans l'application iOS. Les champs `bCalculCIM` et `dCIM` restent au modèle, et l'affichage conditionnel est conservé |
| **Impact** | fonctionnalité absente, clairement annoncée comme telle |
| **Action** | transcrire l'art. 154*ter* depuis une source officielle, puis brancher |

---

## Questions closes depuis la version précédente

| Ancienne question | Résolution |
|---|---|
| Troncature des cotisations au millième | effet prouvé nul sur 4,5 M de combinaisons. Conservée, statut `APSAL_LEGACY_COMPAT` |
| Mécanique du plancher de 33 % | résolue : l'arrondi au dixième d'euro étant monotone, l'ordre avec le `max` est indifférent. Test `NF07` |
| Statut du CIC 2023 | résolu : loi du 5 juillet 2023, année d'imposition 2023 entière, avec bonification rétroactive de janvier à juillet. `LEGAL_CONFIRMED` |
| Matrice composant × branche | résolue : 42 cellules transcrites de la table CCSS, testées |
| Régularisation annuelle CIS / CI-CO2 | résolue : circulaire L.I.R. 154*quater*/1 du 12/03/2025, 36 points reproduits |
| CIE ajouté au net | **résolu** : art. 154*septies* L.I.R., le crédit est dû et doit être bonifié. Le Swift le calculait sans l'ajouter — corrigé, fenêtres 07-12/2022 et 01-03/2023 |
| Seuil de 150 h de l'abattement dépendance | résolu : proratisation uniquement sous 150 h. Le moteur Flutter était déjà conforme |
| Taux patronaux 2026 | résolus : table CCSS du 29/05/2026, double transcription vérifiée |
