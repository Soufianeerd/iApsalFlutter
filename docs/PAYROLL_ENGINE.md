# Le moteur de paie

**13 août 2026**

Documentation destinée au développeur qui reprendra le projet. Chaque étape
indique **pourquoi** elle existe et **d'où** vient sa règle, pas seulement sa
formule.

Point d'entrée : `CalculSalaire._calculSalaire`, dans
`lib/calculators/calcul_salaire.dart`.

---

## Principe directeur

Le moteur ne corrige jamais une entrée en silence. Une valeur invalide est
refusée avec un message ; une classe hors barème rend `null` plutôt que zéro ;
une date hors couverture rend `null` plutôt que la période la plus proche.

Un zéro silencieux se lit comme un résultat. C'est ainsi que, dans
l'application iOS, les employeurs de mutualité classe 4 se retrouvent
facturés à néant.

---

## Étape 1 — Validation

`ValidationEntrees.valider` refuse : montants non finis ou négatifs, classe
d'impôt inconnue, classe de mutualité hors 1-4, facteur bonus-malus absent du
barème légal, mois incomplet, présence de rémunération non périodique.

Le refus vide les résultats et retourne `false`. Il ne produit pas un net à
zéro qui pourrait passer pour un calcul.

## Étape 2 — Période réglementaire

`ReferentielParametres.pourDate(datePaie)` choisit parmi onze périodes datées.
Les paramètres ne changent pas au 1er janvier : il y a eu une échéance en mai
2025 et une en juin 2026.

**Source :** CCSS, « Paramètres sociaux ».

## Étape 3 — Décomposition de la rémunération

`ComposantsRemuneration` sépare le versement en six composants. Tous n'entrent
pas dans les mêmes cotisations.

**Source :** CCSS, table « Overview of elements to declare and contribution
bases » — 42 cellules transcrites dans `MatriceAssiettesCcss`.

L'exemple le plus parlant : les avantages en nature entrent dans les assiettes
maladie et pension, mais **pas** dans celle de la mutualité. Une
implémentation qui utiliserait une assiette unique se tromperait sur cette
seule ligne, discrètement.

## Étape 4 — Sept assiettes

Une par branche : maladie soins, maladie espèces, pension, accident,
mutualité, santé au travail, dépendance.

Les six premières sont bornées par le minimum et le maximum cotisables. **La
dépendance ne l'est ni par l'un ni par l'autre** — elle a son propre régime,
avec un abattement mensuel.

Le minimum est proratisé aux heures déclarées rapportées à 173 pour un temps
partiel.

## Étape 5 — Cotisations salariales

| Branche | Taux 2026 | Assiette |
|---|---|---|
| Maladie soins | 2,80 % | assiette soins |
| Maladie espèces | 0,25 % | assiette espèces |
| Pension | 8,50 % | assiette pension |

**Arrondi :** `ClsMaths.montantCotisation` — troncature au millième, puis
arrondi commercial au centime, **en arithmétique entière**.

La version antérieure écrivait `myRound(trunc(assiette × taux × 1000) / 1000, 2)`
en virgule flottante et se trompait d'un centime une fois sur 167. Exemple :
`0,565 × 100` vaut 56,49999999999999 en `double`.

## Étape 6 — Cotisations patronales

Mêmes taux que le salarié pour maladie et pension, plus :

| Branche | Taux 2026 |
|---|---|
| Accident | 0,65 % **× facteur bonus-malus** |
| Mutualité | 0,23 / 0,95 / 1,56 / 2,66 % selon la classe |
| Santé au travail | 0,14 %, si assujetti |

Le facteur bonus-malus n'est pas optionnel : la note du CCSS sous la table des
taux le rend impératif. Le taux effectif — 0,5525 % pour un bonus de 0,85 —
**n'est jamais arrondi avant le produit**.

La classe de mutualité est lue directement, sans décalage d'index.

## Étape 7 — Dépendance

Assiette brute **moins** l'abattement mensuel, puis 1,40 %.

L'abattement vaut le quart du salaire social minimum. Quand le CCSS publie la
valeur, c'est elle qui fait foi ; à défaut seulement, elle est reconstituée.
La distinction n'est pas théorique : la coïncidence entre les deux
constatée en juin 2026 est arithmétique, pas structurelle.

## Étape 8 — Rémunération semi-nette

Brut moins les cotisations salariales.

## Étape 9 — Abattements

`AbattementsFiscaux.appliquerA` est le **point d'entrée unique**. Aucun montant
n'est soustrait ailleurs dans le moteur, et chaque composante reste
identifiable : déductions de la fiche, exemptions, autres abattements, AMVP.

L'AMVP est un abattement de **revenu imposable** : il n'a aucun effet sur les
assiettes sociales.

## Étape 10 — Base imposable

**Arrondi au multiple inférieur de 5 €.**

**Source :** RGD du 9 janvier 1974.

## Étape 11 — Retenue d'impôt

Barème de la classe et du millésime, ou taux manuel si l'utilisateur en
impose un.

**Arrondi au multiple inférieur de 0,10 €.**

En l'absence de fiche : `max(barème classe 1 ; 33 % du semi-net)`. L'ordre du
`max` et de l'arrondi est indifférent — l'arrondi au dixième d'euro est
monotone croissant, donc commute avec le maximum. Le test NF07 fige
l'équivalence.

## Étape 12 — Crédits d'impôt

Chacun sous condition de date. Voir
[`TAX_CREDITS_TIMELINE.md`](TAX_CREDITS_TIMELINE.md).

**Arrondi au cent supérieur.**

Le CISSM passe par un **brut mensuel fictif** équivalent temps plein,
mensualisé à 173 h — pas au calendrier du mois.

## Étape 13 — Net et coût employeur

```
net = brut − cotisations salariales − dépendance − impôt
      + CIS + CI-CO2 + CIC + CISSM

coût employeur = brut + cotisations patronales
```

---

## Les arrondis, récapitulés

| Objet | Règle | Source |
|---|---|---|
| Cotisation | troncature au millième, arrondi commercial au centime | pratique CCSS, effet prouvé nul |
| Base imposable | multiple inférieur de 5 € | RGD 09/01/1974 |
| Retenue mensuelle | multiple inférieur de 0,10 € | RGD 09/01/1974 |
| Crédits d'impôt | cent supérieur | ACD |
| Brut annuel présumé | euro inférieur | circulaire L.I.R. 154*quater*/1 |

`ClsMaths` neutralise le bruit binaire avant toute décision d'arrondi, avec
une tolérance **relative** de 10⁻¹². Une tolérance absolue échouerait sur les
grands montants.

---

## Ce qu'il ne faut pas faire

- Réintroduire une assiette unique « pour simplifier ».
- Arrondir un taux avant de multiplier.
- Remplacer un plafond publié par un calcul.
- Attacher la validité d'un dispositif temporaire à autre chose que ses dates.
- Écrire l'attendu d'un test sous forme d'expression en `double`.
