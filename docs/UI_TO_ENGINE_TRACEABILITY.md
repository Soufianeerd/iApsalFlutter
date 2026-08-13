# Traçabilité interface → moteur

**13 août 2026**

Un simulateur de paie n'a le droit d'afficher aucun contrôle qui ne fasse
rien. Une case à cocher inerte n'est pas un détail cosmétique : l'utilisateur
la manipule, constate que le résultat ne bouge pas, et en conclut que le
calcul est faux — ou pire, ne le constate pas.

Ce document suit **chaque entrée utilisateur** jusqu'à son effet sur un
montant. Tout champ qui n'arrive pas au bout a été supprimé ou requalifié.

## Statuts

| Statut | Signification |
|---|---|
| `ACTIVE` | l'entrée modifie un montant du résultat |
| `DISPLAY_ONLY` | affichée, non modifiable, dérivée du référentiel |
| `BUG_FIXED` | active, après correction d'un défaut hérité de l'application iOS |
| `UNUSED_REMOVED` | retirée : elle n'avait aucun effet |
| `DEPRECATED` | conservée pour relire une sauvegarde ancienne, hors calcul |

---

## Entrées actives

| Champ affiché | Variable de page | Champ du modèle | Consommé par | Statut |
|---|---|---|---|---|
| Année | `_iAnnee` | `iAnnee`, `datePaie` | sélection de la période réglementaire | `ACTIVE` |
| Mois | `_iMoisCalcul` | `iMois`, `datePaie` | période, fenêtre du CIC | `ACTIVE` |
| Salaire brut | `_brutController` | `dBrut` | toutes les assiettes | `ACTIVE` |
| HMC | `_hmcController` | `dHMC` | CISSM, abattement dépendance, minimum cotisable | `ACTIVE` |
| Avantage en nature | contrôleur dédié | `dAvNat` | assiettes, selon la matrice CCSS | `ACTIVE` |
| Déductions | contrôleur dédié | `dDeduc` | base imposable | `ACTIVE` |
| Classe d'impôt | `_iclsImpots` | `iclasse` | barème de retenue | `ACTIVE` |
| Taux manuel | `_swTxImpots` | `swTxImpots` | remplace le barème | `ACTIVE` |
| Taux (%) | contrôleur dédié | `dTxImpot` | retenue, si taux manuel | `ACTIVE` |
| Crédit d'impôt (CIS) | `_bCalculCI` | `bCalculCI` | CIS, CI-CO2, CIC | `ACTIVE` |
| Mutualité — classe | `_iclsMutu` | `iMutualite` | taux de mutualité patronale | `BUG_FIXED` |
| Bonus-malus | `_facteurBonusMalus` | `facteurBonusMalus` | taux accident effectif | `BUG_FIXED` |
| Santé au travail | `_santeAuTravail` | `santeAuTravailApplicable` | cotisation santé au travail | `ACTIVE` |
| Temps plein / partiel | `_typeTemps` | `typeTempsTravail` | proratisation du minimum cotisable | `ACTIVE` |
| Mois complet | `_moisComplet` | `moisComplet` | refus explicite si décoché | `ACTIVE` |
| Rémunération non périodique | `_revenuNonPeriodique` | `remunerationNonPeriodiquePresente` | refus explicite si coché | `ACTIVE` |
| Appliquer le minimum cotisable | `_minimumCotisable` | `minimumCotisableApplicable` | plancher des assiettes | `ACTIVE` |
| Nouvel affilié Mutualité | `_nouvelAffilieMutu` | `nouvelAffilieMutualite` | force la classe 2 | `ACTIVE` |

Les deux entrées `BUG_FIXED` méritent un mot : dans l'application iOS, elles
étaient lues par l'écran et **jamais** par le calcul. Voir
[`MIGRATION_FIXES.md`](MIGRATION_FIXES.md), défauts `MUTUALITY_INDEX_OFFSET`
et `BONUS_FIELD_UNUSED`.

Le test `UI_RATE_01` de `test/regressions_swift_test.dart` interdit
structurellement le retour du problème : pour les dix lignes du décompte, il
recalcule le montant à partir de l'assiette et du taux **affichés**, et exige
l'égalité au centime. Un taux montré à l'écran qui différerait du taux
appliqué ferait tomber le test.

---

## Affichage seul

| Champ affiché | Origine | Pourquoi il n'est pas saisissable |
|---|---|---|
| Ass. accident — taux de base | `ParametresPaie.tauxAccidentBase` | Taux légal de la période. Le laisser saisir permettrait un calcul non conforme, et c'est précisément ce que faisait l'écran iOS : le champ y était éditable, et le moteur l'ignorait. |
| Période réglementaire | `ParametresPaie.libellePeriode` | Déduite de la date de paie. |

---

## Entrées supprimées

Quatre contrôles ont été retirés. Aucun n'avait d'effet, ni dans l'application
iOS, ni dans la version Flutter qui l'avait fidèlement recopiée.

### `Crédit d'impôt (CIM)` — `UNUSED_REMOVED`

Interrupteur présent sur les deux écrans. La valeur atteignait
`Salaire.bCalculCIM`, que le moteur ne lit jamais. `dCIM` restait à zéro, donc
la ligne « CIM » du résultat ne s'affichait jamais.

Côté iOS, même situation : `Brut_Net.swift` porte un `swCIM` et un
`bCalculCIM`, mais `CalculSalaire.swift` n'affecte jamais `dCIM`.

Le crédit d'impôt monoparental (art. 154*ter* L.I.R.) est un dispositif réel.
Il n'est pas implémenté ici, et aucune formule officielle n'a été transcrite.
Afficher un interrupteur laissait croire le contraire. Les champs
`bCalculCIM` et `dCIM` restent dans le modèle pour que les sauvegardes
existantes se relisent, et l'affichage conditionnel `if (dCIM > 0)` est
conservé : le jour où le crédit sera calculé, il apparaîtra sans autre
modification.

### `Crédit d'impôt (CIE)` — `UNUSED_REMOVED`

Interrupteur affiché pour les années ≤ 2023. La variable `_bCalculCIE` était
locale à la page et **n'était jamais transférée au modèle**. Le moteur calcule
le CIE de sa propre initiative pour janvier à mars 2023, sans consulter
personne.

Il n'y avait donc rien à décider : l'interrupteur proposait un choix qui
n'existe pas.

### `Heures contractuelles mensuelles` — `UNUSED_REMOVED`

Champ affiché en temps partiel, avec pour texte d'aide « Sert à proratiser le
minimum cotisable ».

**C'était faux.** La proratisation utilise `dHMC`, les heures déclarées ; le
CCSS prorate le minimum sur les heures déclarées rapportées à 173. La valeur
saisie était transmise au modèle, validée, sérialisée — et ignorée par tous
les calculs.

Deux champs d'heures dont un inopérant, l'inopérant portant le libellé
décrivant le rôle de l'autre : la suppression était la seule issue honnête.

---

## Champs de modèle retirés

Vestiges du portage Swift, sans lecture ni écriture utile :

| Champ | Origine | Constat |
|---|---|---|
| `iCotis` | `Salaire.swift` | déclaré, jamais lu |
| `iTxImpot` | `Salaire.swift` | déclaré, jamais lu |
| `dCotisSurprime` | `Salaire.swift` | déclaré, jamais lu |
| `dImpotEQBT` | impôt d'équilibrage budgétaire temporaire, supprimé en 2017 | déclaré, jamais lu |
| `dCotisSecuPatr` | `Salaire.swift` | remis à zéro deux fois, jamais alimenté — l'original Swift a le même défaut, toutes ses affectations étant en commentaire |
| `dTxSAT`, `dTxASAC` | saisies de taux de l'écran iOS | sérialisés, jamais lus par le moteur |

### `iBonus` — `DEPRECATED`, conservé

Ancien index du menu « Bonus » de l'application iOS. Il n'a jamais agi sur le
taux d'accident, là-bas pas plus qu'ici.

Il est conservé pour une seule raison : reconstituer un `facteurBonusMalus`
plausible en relisant une sauvegarde produite avant l'introduction du facteur.
Cette reconstitution est explicitement signalée à l'utilisateur au
rechargement — voir `FacteurBonusMalus.migrerIndexBonusV1`.

---

## Décalages d'index

Le défaut `switch (iMutualite + 1)` de l'application iOS a motivé une
recherche systématique de la même faute sur toutes les sélections métier du
code Flutter : classes fiscales, classes de mutualité, facteurs bonus-malus,
mois, années, langues, tableaux de taux, barèmes.

**Aucun autre décalage n'a été trouvé.** Les seules occurrences de `+ 1` en
dehors des boucles sont les boutons d'incrément d'année, où l'opération est
son propre sens.

Les mappings restants sont explicites plutôt qu'arithmétiques :

| Sélection | Mécanisme | Garde |
|---|---|---|
| Classe de mutualité | `switch` 1→4 sur la valeur, sans décalage | `tauxMutualite()` retourne `null` hors barème ; la validation refuse |
| Facteur bonus-malus | valeur `double` transportée telle quelle | `FacteurBonusMalus.estValide` exige une correspondance exacte au barème |
| Classe d'impôt | code numérique (100, 110, 200…) | barème indexé par code |
| Période réglementaire | recherche par date, pas par index | `pourDate()` retourne `null` hors couverture |

Le principe commun : **aucune sélection ne se traduit par un décalage
arithmétique dans un tableau**, et aucune valeur inconnue ne se replie
silencieusement sur zéro.

---

## Vérification

```bash
flutter test test/regressions_swift_test.dart
```

Groupes concernés : `MUTU_REG`, `LEGACY_SWIFT_MUTUALITY_OFFSET`, `ACC_BONUS`,
`SAT`, `UI_RATE`.
