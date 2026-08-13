# iApsal — Migration Swift vers Flutter

Support de présentation, dix pages.

---

## 1 — Contexte

iApsal calcule le salaire net luxembourgeois : du brut au net, du net au brut,
avec le détail des cotisations et le coût employeur.

Utilisé comme outil professionnel de simulation. Ce n'est pas un logiciel de
paie et cela ne l'est pas devenu.

---

## 2 — Le problème initial

- Une seule plateforme : iOS.
- Les taux et plafonds inscrits directement dans le code, année par année.
- Le calcul mêlé aux écrans de saisie.
- Aucun test automatisé.

Conséquence : une erreur de taux ne se voyait pas. Plusieurs y sont restées
des années.

---

## 3 — Pourquoi Flutter

| Critère | Apport |
|---|---|
| Cibles | une base de code, six plateformes possibles |
| Maintenance | un seul moteur à corriger, pas un par plateforme |
| Vérifiabilité | moteur isolé, testable sans interface |
| Continuité | l'équipe conserve un langage unique |

---

## 4 — Architecture, avant et après

| | Avant | Après |
|---|---|---|
| Cibles | iOS | Android et Web produits, quatre autres configurées |
| Calcul | dans les écrans | moteur isolé |
| Paramètres | constantes par année | onze périodes datées |
| Tests | aucun | suite adossée à des exemples officiels |
| Sources | implicites | chaque règle porte son texte |

---

## 5 — Fonctionnalités migrées

Brut → Net, Net → Brut, cotisations salariales et patronales, coût employeur,
dépendance, mutualité, accident, santé au travail, classes d'impôt,
avantages en nature, déductions, temps partiel, cinq crédits d'impôt,
abattement 2026, historique, PDF, dix langues.

Ajouts issus de la migration : coût employeur détaillé, annualisation des
crédits, abattement de maintien dans la vie professionnelle, barème des
rémunérations non périodiques.

---

## 6 — Qualité et réglementation

Le moteur n'est pas testé contre lui-même. Il est confronté à des **exemples
chiffrés publiés par les administrations** :

- 1 327 points du calculateur officiel de l'ACD — **zéro écart** ;
- la table des paramètres sociaux du CCSS, transcrite deux fois
  indépendamment — **zéro écart** ;
- les exemples des circulaires fiscales, reproduits mois par mois — **zéro
  écart**.

Priorité de décision : la loi, puis la publication officielle, puis l'exemple
officiel, puis l'application existante.

---

## 7 — Anomalies historiques corrigées

Trente-deux, dont neuf produisant un montant faux sur une fiche ordinaire.

- **Classes de mutualité décalées d'un rang.** La classe 1 payait le tarif de
  la classe 2 ; **la classe 4 ne payait rien**.
- **Menu bonus-malus sans effet.** Le facteur d'assurance accident n'était
  jamais appliqué.
- **Taux de santé au travail figé depuis 2019**, alors que l'écran affichait
  la valeur à jour.
- **Crédit conjoncturel versé pendant quatre années de trop**, et de moitié
  l'année où il était dû en entier.
- **Onze bornes de barème fiscal fausses.**
- **Un centime décidé par le hasard binaire une ligne sur 167.**
- **Crédit d'impôt énergie calculé, affiché, puis jamais ajouté au net.**

Une différence avec l'ancienne application n'est donc pas une régression :
c'est le plus souvent une correction.

---

## 8 — Cross-platform

| Plateforme | État |
|---|---|
| Android | **compilé** — App Bundle 46 Mo, signature de production à fournir |
| Web | **compilé** — prêt |
| iOS | configuré — Xcode et compte Apple requis |
| macOS, Windows, Linux | configurés — non compilés |

À ne pas confondre : ce que Flutter sait cibler, et ce que le projet a
réellement produit.

---

## 9 — Démonstration

Trois minutes, sur un cas réel : 3 000 € en juin 2026.

1. Le calcul et son détail.
2. L'écart avec l'ancienne application, expliqué ligne à ligne.
3. Le PDF, en français puis en arabe.

Script : [`DEMO_SCRIPT.md`](DEMO_SCRIPT.md).

---

## 10 — Conclusion et décisions

**Statut : prêt, sous réserve d'éléments externes.**

Six décisions attendues :

1. l'identifiant d'application ;
2. la clé de signature Android ;
3. les comptes Apple Developer et Google Play ;
4. le mode d'exécution par défaut — strict ou compatible ;
5. le chinois dans le PDF ;
6. l'implémentation du crédit d'impôt monoparental.

Aucune ne relève du développement.
