# Reprendre iApsal

**Guide de reprise — 13 août 2026**

Ce document s'adresse au développeur qui reprend le projet sans l'avoir écrit.
Objectif : être opérationnel en une demi-journée, et comprendre **pourquoi** le
code est comme il est avant d'y toucher.

---

## 1. Ce que fait le produit, en trois phrases

iApsal calcule le salaire net luxembourgeois à partir du brut, et l'inverse.
Il détaille les cotisations salariales, la fiscalité et le coût employeur
selon des paramètres officiels datés.

Ce n'est **pas** un logiciel de paie : ni salariés, ni bulletins, ni
déclarations. Le périmètre est délibéré, décrit dans
[`KNOWN_LIMITATIONS.md`](KNOWN_LIMITATIONS.md).

---

## 2. Démarrer

```bash
git clone https://github.com/Soufianeerd/iApsalFlutter.git
cd iApsalFlutter
flutter pub get
flutter test          # doit finir en « All tests passed »
flutter run
```

Si `flutter test` échoue avant toute modification, ne codez rien : réglez ça
d'abord. La suite est le filet de sécurité du projet.

---

## 3. Les cinq règles du projet

Elles ne sont pas stylistiques. Chacune vient d'un défaut réel.

### 3.1 La source officielle prime sur l'application existante

```
1. Loi ou règlement luxembourgeois
2. Publication officielle ACD / CCSS
3. Exemple chiffré officiel
4. Comportement de l'application Apsal
5. Application Swift historique
```

**Un écart avec Apsal n'est pas une régression.** Trente-deux anomalies ont
été trouvées dans l'application d'origine, dont neuf faussant un montant
ordinaire. Ne « corrigez » jamais le moteur pour retrouver un chiffre d'Apsal
sans avoir vérifié lequel des deux a raison.

Décision du responsable produit, août 2026 : **rester conforme**. Les écarts
avec Apsal sont assumés et documentés.

### 3.2 Aucune valeur inconnue ne se remplace par une valeur supposée

`tauxMutualite()` retourne `null` hors barème. `ReferentielParametres.pourDate()`
retourne `null` hors couverture. `BaremeNonPeriodique.taux()` retourne `null`
pour une cellule non transcrite.

Un zéro silencieux se lit comme un résultat. C'est ainsi que, dans
l'application iOS, les employeurs de mutualité classe 4 sont facturés à néant.

### 3.3 Les attendus de test s'écrivent en arithmétique entière

```dart
// FAUX : l'attendu subit le défaut qu'il prétend détecter
expect(s.dCotisCMS, closeTo(2771.33 * 0.028, 0.02));

// JUSTE : centimes entiers, taux en fraction
expect(s.dCotisCMS, closeTo(cotisationAttendue(277133, 28, 1000), 0.0005));
```

Quatre oracles se sont révélés faux dans ce projet pour cette seule raison.
La tolérance de deux centimes du premier exemple le rendait par ailleurs
**aveugle** à l'erreur d'un centime qu'il devait attraper.

### 3.4 Un dispositif temporaire porte ses propres dates

Jamais un drapeau attaché à autre chose. Voir `ReferentielCic` et
`ReferentielCie`.

Le défaut corrigé : le crédit conjoncturel était porté par un champ
`cicStatut` déclaré sur chaque période de paie, avec `projet` par défaut. Le
défaut s'appliquait aux onze périodes — le crédit était versé de 2022 à 2026
sans interruption.

### 3.5 Le taux affiché est le taux appliqué

Le test `UI_RATE_01` recalcule les dix lignes du décompte à partir de
l'assiette et du taux **montrés à l'écran**. Un écran qui afficherait un taux
et en appliquerait un autre fait tomber le test.

Dans l'application iOS, l'écran affiche 0,14 % de santé au travail et le
moteur applique 0,11 %.

---

## 4. Où se trouve quoi

```
lib/calculators/     LE MOTEUR — n'importe rien de Flutter
lib/models/          Salaire : entrées, résultats, sérialisation
lib/services/        PDF, préférences de langue, horloge injectable
lib/views/           INTERFACE — ne calcule rien
lib/l10n/            dix langues, ARB + généré
test/                13 fichiers, voir §6
docs/                documentation technique et réglementaire
scripts/             validation de livraison
```

Le moteur est du Dart pur. Il se teste sans harnais graphique et se réutilise
hors de l'application. **Ne jamais y importer `package:flutter`.**

### Fichiers à lire en premier, dans cet ordre

1. `lib/calculators/parametres_paie.dart` — le référentiel daté. Tout part de là.
2. `lib/calculators/calcul_salaire.dart` — l'orchestration, treize étapes.
3. `lib/calculators/cls_maths.dart` — les arrondis réglementaires.
4. [`PAYROLL_ENGINE.md`](PAYROLL_ENGINE.md) — les mêmes étapes, expliquées et sourcées.

---

## 5. Le moteur en treize étapes

Détail complet et sources dans [`PAYROLL_ENGINE.md`](PAYROLL_ENGINE.md).

```
 1. Validation           refus explicite, jamais de correction silencieuse
 2. Période              choisie par la date de paie, 11 périodes
 3. Décomposition        6 composants de rémunération
 4. Sept assiettes       matrice CCSS élément × branche, 42 cellules
 5. Cotisations sal.     soins, espèces, pension
 6. Cotisations patr.    + accident × bonus-malus, mutualité, santé travail
 7. Dépendance           assiette abattue, hors minimum et hors plafond
 8. Semi-net
 9. Abattements          point d'entrée unique, AMVP compris
10. Base imposable       multiple inférieur de 5 €
11. Retenue              multiple inférieur de 0,10 €
12. Crédits              chacun sous condition de date, cent supérieur
13. Net, coût employeur
```

**Net → Brut n'a pas de barème propre.** Il appelle le même moteur en boucle,
encadre par doublement, dichotomie au centime, puis revérifie. Un désaccord
entre les deux sens est impossible par construction.

---

## 6. Les tests

| Fichier | Ce qu'il protège |
|---|---|
| `conformite_legale_test.dart` | 1 327 points du calculateur ACD, groupes A→AD |
| `parametres_ccss_test.dart` | seconde transcription indépendante de la table CCSS |
| `bareme_monotonie_test.dart` | propriétés structurelles du barème fiscal |
| `regressions_swift_test.dart` | défauts iOS corrigés, verrouillés |
| `cic_temporel_test.dart` | fenêtres et barèmes du crédit conjoncturel |
| `credit_impot_energie_test.dart` | fenêtres, bornes et intégration au net du CIE |
| `composants_remuneration_test.dart` | matrice élément × branche |
| `annualisation_credits_test.dart` | circulaire 154*quater*, 36 points |
| `fiche_retenue_test.dart` | modes de fiche, AMVP, absence de fiche |
| `remuneration_non_periodique_test.dart` | barème non périodique |
| `pdf_test.dart` | génération, polices, langues |
| `langue_test.dart` | sélection et persistance |
| `widgets_test.dart` | présence et comportement des contrôles |

### Les deux mécanismes de protection à comprendre

**La double transcription.** `parametres_ccss_test.dart` contient une seconde
copie de la table CCSS, écrite indépendamment du référentiel. Si les deux
divergent, l'une des lectures est fausse. C'est le seul contrôle possible sur
des valeurs qu'aucun raisonnement ne permet de retrouver.

**Les propriétés structurelles.** `bareme_monotonie_test.dart` ne compare à
rien : il vérifie que l'impôt est croissant, ne saute pas de plus que le taux
marginal, et reste sous 50 %. Les oracles ACD sont ponctuels — entre deux
points vérifiés, une tranche peut être fausse. Ces tests couvrent l'intervalle
entier.

---

## 7. Les tâches courantes

### Ajouter un millésime réglementaire

1. Relever sur la page « Paramètres sociaux » du CCSS **chaque échéance** de
   l'année : taux, indice, SSM, minimum et maximum cotisables. Il y en a
   souvent plusieurs.
2. Ajouter un `ParametresPaie` en tête de `_table`, borner `dateFin` du
   précédent.
3. Ajouter la ligne dans `tableTauxCcss` et l'échéance dans
   `tableEcheancesCcss` de `parametres_ccss_test.dart`. **Ne pas copier depuis
   le référentiel** — c'est la seconde lecture qui fait le contrôle.
4. Mettre à jour le compte attendu dans `CC2z`.
5. `flutter test`.

**Piège.** Ne modifiez jamais un taux parce qu'il surprend. La mutualité
classe 1 est passée de 0,72 % en 2023 à **0,01 %** en 2024 puis 0,07 % en
2025. Ces valeurs sont publiées. L'application iOS a reconduit 2023 en 2024
— probablement pour cette raison.

**Le maximum cotisable ne se calcule pas.** `2 771,33 × 5 = 13 856,65`, or le
CCSS publie `13 856,63`. L'arrondi intervient une fois sur le SSM et une fois
sur le plafond, jamais en cascade. Le test `CC2y` échouera si quelqu'un
remplace la valeur lue par un produit.

### Ajouter un crédit d'impôt

1. Établir ses **bornes de validité** avant sa formule.
2. Créer un référentiel daté sur le modèle de `ReferentielCic`.
3. Qualifier sa force juridique : un texte non promulgué se déclare `projet`
   et n'est appliqué qu'en mode `apsal`, avec avertissement.
4. Renseigner `source` assez précisément pour qu'un juriste retrouve le texte.
   Un test vérifie que ce champ n'est pas vague.
5. Écrire la matrice temporelle **avant** le barème.
6. Inscrire la règle dans [`REGULATORY_COMPLIANCE_MATRIX.md`](REGULATORY_COMPLIANCE_MATRIX.md)
   et dans [`TAX_CREDITS_TIMELINE.md`](TAX_CREDITS_TIMELINE.md).

### Ajouter une langue

1. Créer `lib/l10n/app_XX.arb` depuis `app_fr.arb`, puis `flutter gen-l10n`.
2. Déclarer la locale dans `main.dart`.
3. Si l'écriture sort du latin : ajouter la police dans `assets/fonts/` et
   l'inscrire dans `famillesPourLangue`.
4. Ajouter un cas dans `pdf_test.dart`. **Un PDF qui se génère n'est pas un
   PDF lisible** : le test doit contrôler les glyphes. Le russe et l'arabe
   produisaient des documents vides sans qu'aucune erreur ne soit levée.

### Ajouter un champ d'interface

Tracez-le jusqu'à son effet sur un montant, et inscrivez-le dans
[`UI_TO_ENGINE_TRACEABILITY.md`](UI_TO_ENGINE_TRACEABILITY.md). Quatre
contrôles sans effet ont été trouvés dans ce projet, dont un dont le texte
d'aide décrivait la fonction d'un autre champ.

---

## 8. Ce qui reste à faire

| Sujet | État | Ce qu'il faut |
|---|---|---|
| **Crédit d'impôt monoparental** | interrupteur présent, montant non calculé | Le CIM dépend du revenu imposable **ajusté annuel** et des allocations de l'enfant — deux données absentes de l'écran. Il est en pratique porté par la fiche de retenue. Approche recommandée : champ de saisie du montant mensuel, sur le modèle de `AbattementMaintienVieProfessionnelle`. Source : art. 154*ter* L.I.R. |
| **Barème non périodique** | une cellule transcrite | Transcrire la table complète du Mémorial A n° 590 du 24/12/2024. `taux()` retourne `null` — jamais 0 — pour les cellules absentes : rien n'est faussé, le champ couvert est seulement limité. |
| **CIE ajouté au net** | corrigé | Reste à confirmer sur source pour les périodes antérieures à 2022. Impact nul depuis avril 2023. |
| **PDF chinois** | non couvert | Police CJK ≈ 16 Mo, distribuée en OTF/CFF quand `pw.Font.ttf()` attend du TrueType. Vérifier la compatibilité avant de télécharger. |
| **Entrée/sortie en cours de mois** | refusé explicitement | Proratisation des assiettes et du minimum non implémentée. |
| **Traductions** | 4 relues sur 10 | Allemand, espagnol, italien, portugais, russe, arabe non relus par un locuteur natif. |

Détail : [`open-questions.md`](open-questions.md).

---

## 9. Avant de publier

Quatre bloquants, tous administratifs :

1. identifiant d'application — `com.example.iapsal_flutter` est refusé par
   Apple et Google ;
2. keystore Android de production, hors dépôt ;
3. compte Apple Developer ;
4. compte Google Play.

Procédure : [`RELEASE_READINESS.md`](RELEASE_READINESS.md).

---

## 10. Validation

```bash
./scripts/final_validation.sh              # tout
./scripts/final_validation.sh --core       # analyse et tests seulement
```

Trois phases séparées : la validation du code est bloquante, les compilations
et les contrôles de signature ne le sont pas. Ne pas disposer de Xcode n'est
pas un défaut du code.

**Piège connu.** Après toute suppression de dépendance, lancez `flutter clean`
avant de conclure à une régression : le registrant de greffons web est un
fichier généré et mis en cache, qui référence encore les paquets retirés.

---

## 11. Toute la documentation

| Document | Pour qui |
|---|---|
| [`../README.md`](../README.md) | vue d'ensemble, procédures |
| [`PAYROLL_ENGINE.md`](PAYROLL_ENGINE.md) | le moteur étape par étape |
| [`MIGRATION_FIXES.md`](MIGRATION_FIXES.md) | les 32 anomalies, preuve et correction |
| [`LEGACY_CONSTANTS_AUDIT.md`](LEGACY_CONSTANTS_AUDIT.md) | constantes Swift contre valeurs publiées |
| [`SWIFT_FUNCTION_MIGRATION_MAP.md`](SWIFT_FUNCTION_MIGRATION_MAP.md) | correspondance fonction par fonction |
| [`CALCULATION_PARITY_MATRIX.md`](CALCULATION_PARITY_MATRIX.md) | Swift / Apsal / Flutter / officiel |
| [`REGULATORY_COMPLIANCE_MATRIX.md`](REGULATORY_COMPLIANCE_MATRIX.md) | chaque règle, source, statut, tests |
| [`TAX_CREDITS_TIMELINE.md`](TAX_CREDITS_TIMELINE.md) | chronologie des crédits |
| [`UI_TO_ENGINE_TRACEABILITY.md`](UI_TO_ENGINE_TRACEABILITY.md) | chaque champ jusqu'à son effet |
| [`TESTING_STRATEGY.md`](TESTING_STRATEGY.md) | stratégie et oracles |
| [`PLATFORM_SUPPORT_MATRIX.md`](PLATFORM_SUPPORT_MATRIX.md) | état réel par plateforme |
| [`KNOWN_LIMITATIONS.md`](KNOWN_LIMITATIONS.md) | limites assumées |
| [`PROJECT_MANAGER_HANDOFF.md`](PROJECT_MANAGER_HANDOFF.md) | pour un lecteur non technique |

---

## 12. Si vous ne deviez retenir qu'une chose

Les erreurs trouvées dans ce projet étaient **toutes silencieuses**. Un taux
périmé ne plante pas : il calcule faux, et sur toutes les fiches. Une tranche
de barème écrasée par une autre ne lève aucune exception : elle rend l'impôt
décroissant, et personne ne le voit.

C'est pourquoi le projet est construit autour de sources externes plutôt que
d'assertions internes, et pourquoi il refuse plutôt que de deviner.

Gardez ces deux propriétés et le reste suivra.
