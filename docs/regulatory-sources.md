# Registre des règles réglementaires

Chaque règle du moteur porte un statut. **Une règle `INFERENCE`,
`APSAL_LEGACY_COMPAT`, `PENDING_LEGISLATION` ou `UNCONFIRMED` n'est jamais
présentée comme une obligation légale.**

| Statut | Signification |
|---|---|
| `LEGAL_CONFIRMED` | Texte de loi ou règlement, cité |
| `OFFICIAL_ADMINISTRATIVE_RULE` | Publication d'une administration compétente (CCSS, ACD, Guichet) |
| `PENDING_LEGISLATION` | Projet ou proposition de loi, non promulgué |
| `APSAL_LEGACY_COMPAT` | Comportement hérité du Swift, sans source réglementaire trouvée |
| `INFERENCE` | Déduction raisonnée à partir d'une source, mais non écrite telle quelle |
| `UNCONFIRMED` | Ni source ni déduction solide |

---

## Règles vérifiées sur source officielle

### R-DEP-01 · Assiette de la contribution dépendance

| | |
|---|---|
| **Statut** | `OFFICIAL_ADMINISTRATIVE_RULE` |
| **Autorité** | CCSS |
| **Document** | « Assiettes de cotisation », https://ccss.public.lu/fr/assiettes-cotisation.html |
| **Consulté** | 11/08/2026 |
| **Assiette** | Identique à celle des soins de santé, **ni relevée au minimum cotisable, ni réduite au plafond**, diminuée d'un abattement |
| **Arrondi** | Cent, via la règle des cotisations |
| **Tests** | AB1, AB2, AB3, AB4 |

Texte : « L'assiette est par ailleurs réduite d'un abattement correspondant à
**un quart du salaire social minimum** pour un ouvrier non qualifié âgé de
18 ans au moins (642,73 €). L'abattement est **proratisé en fonction du nombre
d'heures déclarées par rapport à 173 heures**, si la durée du travail au
service d'un employeur est **inférieure à 150 heures** pour un mois de
calendrier. »

**Ce texte tranche un point qui était supposé.** L'abattement *est* défini
comme le quart du SSM ; la valeur publiée en est l'expression arrondie. Le
paramètre versionné avec contrôle de cohérence (`abattementDependancePublie` +
`abattementConcordeAvecQuartSSM`) est donc le design correct : la valeur
publiée fait foi, le quart du SSM la contrôle.

**Oracles officiels, repris tels quels :**

```
150 h, janvier 2024  →  abattement intégral       →  642,73 €
100 h, janvier 2024  →  100 × 642,73 / 173        →  371,52 €
100 h, juin 2026     →  100 × 692,83 / 173        →  400,48 €
```

### R-SOC-01 · Minimum cotisable et temps partiel

| | |
|---|---|
| **Statut** | `OFFICIAL_ADMINISTRATIVE_RULE` |
| **Autorité** | CCSS |
| **Document** | « Assiettes de cotisation » |
| **Consulté** | 11/08/2026 |

Texte : « En cas d'occupation à temps partiel, le minimum cotisable est réduit
proportionnellement en fonction de la durée de l'occupation partielle par
rapport à une occupation normale de **173 heures par mois**. »

Implémenté dans `_minimumCotisable`. Test O4.

### R-FISC-01 · Absence de fiche de retenue

| | |
|---|---|
| **Statut** | `OFFICIAL_ADMINISTRATIVE_RULE` |
| **Autorité** | Guichet.lu (État luxembourgeois) |
| **Document** | « Retenue d'impôt sur les salaires », https://guichet.public.lu/fr/entreprises/ressources-humaines/remuneration/fiche-retenue-impot/retenue-impot.html |
| **Dernière modification de la page** | 09/01/2025 |
| **Consulté** | 11/08/2026 |
| **Référence légale** | Loi modifiée du 4 décembre 1967 concernant l'impôt sur le revenu |
| **État dans le moteur** | **NON IMPLÉMENTÉ** — voir `open-questions.md` |

Texte : « À défaut de disposer d'une fiche valide, l'employeur est obligé
d'imposer la rémunération du salarié selon les dispositions tarifaires les plus
onéreuses, c'est-à-dire sur base de la **classe d'impôt 1**, sans que le taux
ne puisse être **inférieur à 33 %**. »

Le **principe** est confirmé. La **mécanique exacte** ne l'est pas : « le taux
ne peut être inférieur à 33 % » se lit comme un plancher appliqué au taux
effectif, donc `impôt = max(barème classe 1 ; 33 % × base)`. Cette lecture est
une `INFERENCE` et doit être vérifiée avant codage.

### R-ARR-01 · Base imposable au multiple inférieur de 5 €

| | |
|---|---|
| **Statut** | `OFFICIAL_ADMINISTRATIVE_RULE` |
| **Autorité** | ACD |
| **Implémentation** | `ClsMaths.planchierCinqEuros` |
| **Tests** | Y4, et les 1 327 points ACD |

### R-ARR-02 · Retenue au multiple inférieur de 0,10 €

| | |
|---|---|
| **Statut** | `OFFICIAL_ADMINISTRATIVE_RULE` |
| **Autorité** | ACD |
| **Implémentation** | `ClsMaths.planchierDixCentimes` |
| **Tests** | Y4 |

> **Réserve technique.** La tolérance `0,0001` de cette fonction est héritée du
> Swift. Elle est conservée telle quelle : la conformité aux 1 327 points ACD
> est établie **avec** elle.

### R-CISSM-01 · Crédit d'impôt salaire social minimum

| | |
|---|---|
| **Statut** | `LEGAL_CONFIRMED` |
| **Référence** | Art. 139quater L.I.R. |
| **Autorité** | ACD, « Exemples de calcul du CISSM » |
| **Tests** | F1 à F8 — trois exemples officiels reproduits |

---

## Règles sans source réglementaire

### R-LEG-01 · Troncature des cotisations au millième

| | |
|---|---|
| **Statut** | `APSAL_LEGACY_COMPAT` — **jamais** `LEGAL_CONFIRMED` |
| **Origine** | `clsMaths.swift`, projet Swift d'origine |
| **Recherche menée** | CCSS (paramètres sociaux, assiettes de cotisation, rémunération), Legilux, Guichet — occurrences « millième », « arrondi » |
| **Résultat** | **Aucune règle générale trouvée** imposant `cotisation → troncature à 0,001 €` |
| **Tests** | AC1, AC2 |

**Elle est cependant sans effet, et c'est démontrable.**

L'arrondi commercial au centime ne dépend que du **chiffre des millièmes** :
`0,004x` reste sous `0,005` et descend, `0,005x` l'atteint et monte. Tronquer
au millième conserve précisément ce chiffre. La troncature ne peut donc pas
changer le centime.

Vérifié sur **4 500 000 combinaisons** — neuf taux du barème, de 0,01 € à
5 000 € au centime — comparant la troncature au millième à un arrondi
commercial direct mené au dix-millième : **zéro écart**.

**Conséquence pratique.** Introduire un mode « légal » distinct pour cette
règle ajouterait de la complexité **sans changer un seul montant**. Le groupe
de tests **AC** fige l'équivalence, de sorte que la conclusion soit
revérifiée si la règle d'arrondi au centime venait à changer.

La réserve juridique reste entière ; sa portée pratique est nulle.

### R-CIC-01 · Crédit d'impôt conjoncturel

| | |
|---|---|
| **Statut** | `PENDING_LEGISLATION` |
| **Source** | Projet de loi n° 8775 (Resilienzpak 2026), Chambre des Députés |
| **État au 11/08/2026** | « Projet de loi — en commission ». **Non promulgué.** |
| **Encadrement** | `StatutDisposition.projet` + `ModeMoteur.legal` / `.apsal`, avertissement à l'écran et dans le PDF |
| **Tests** | AA1 à AA10, T, U1, U1bis |

**Limite assumée.** Le statut `projet` est appliqué **uniformément** à toutes
les périodes. Le statut réel période par période — le CIC de 2023 était-il
promulgué, sous quelle forme ? — demande une source non consultée.

---

## Méthode

Les sources autorisées, par ordre de priorité : `ccss.public.lu`,
`impotsdirects.public.lu`, `legilux.public.lu`, `guichet.public.lu`, et
`chd.lu` uniquement pour l'état d'avancement d'un projet de loi.

Aucun blog, cabinet ou simulateur privé n'est retenu comme source de vérité.
