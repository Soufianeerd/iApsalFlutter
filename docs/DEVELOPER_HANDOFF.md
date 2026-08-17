# 📘 iApsal — Developer Handoff (Dossier de Reprise Développeur)

**Date :** 13 août 2026
**Projet :** iApsal (Simulateur de paie luxembourgeois)
**Stack :** Dart / Flutter

Ce document est le **dossier de transmission complet** (Developer Handoff) destiné à tout développeur ou équipe technique reprenant le projet iApsal. Il centralise, synthétise et indexe l'intégralité du savoir technique, architectural et réglementaire du projet.

---

## 📑 Sommaire

1. [Le Produit en bref](#1-le-produit-en-bref)
2. [Philosophie et Principes Fondamentaux](#2-philosophie-et-principes-fondamentaux)
3. [Architecture et Organisation du Code](#3-architecture-et-organisation-du-code)
4. [Le Moteur de Calcul (Core Engine)](#4-le-moteur-de-calcul-core-engine)
5. [Processus de Reprise (Onboarding)](#5-processus-de-reprise-onboarding)
6. [Maintenance Réglementaire](#6-maintenance-réglementaire)
7. [Défauts Corrigés (Migration Swift → Flutter)](#7-défauts-corrigés-migration-swift--flutter)
8. [Publication et Blocages Restants](#8-publication-et-blocages-restants)
9. [Limitations Connues et Futures Évolutions](#9-limitations-connues-et-futures-évolutions)
10. [Index de la Documentation Complémentaire](#10-index-de-la-documentation-complémentaire)

---

## 1. Le Produit en bref

iApsal est un **simulateur professionnel** de calcul de paie au Luxembourg. 
Il répond à une question précise : **pour un brut donné, un mois donné et une situation donnée, que reste-t-il au salarié (Net) et combien coûte-t-il à l'employeur (Coût employeur) ?** Il est capable de calculer le salaire net à partir du brut, mais aussi de trouver le salaire brut exact correspondant à un net désiré.

**Ce qu'il n'est pas :** Un logiciel de gestion de paie. Il ne gère ni l'identité des salariés, ni la génération de bulletins légaux, ni les déclarations étatiques. 

---

## 2. Philosophie et Principes Fondamentaux

Le projet repose sur 5 règles absolues, nées de la résolution de bugs historiques de l'ancienne application iOS :

1. **La loi prime sur tout :** En cas de doute, la source officielle luxembourgeoise (CCSS, ACD, Legilux) a toujours raison. L'application existante (iOS ou Apsal) ne sert pas de vérité absolue si elle contredit la loi.
2. **Pas de valeurs par défaut silencieuses :** Si une valeur ou un barème est inconnu pour une date donnée, la fonction retourne `null` ou déclenche une erreur explicite. L'application préfère s'arrêter ou refuser un calcul que de calculer faux en silence.
3. **Arithmétique entière stricte :** Les calculs (notamment dans les tests) utilisent des centimes en entiers (`int`) pour éviter les erreurs d'arrondis liés aux flottants (`double`). Un centime d'écart n'est pas une "approximation", c'est une anomalie.
4. **Le temps est une dimension explicite :** Chaque paramètre réglementaire (taux, plafond, barème, crédit d'impôt) est attaché à des dates de validité. Il n'y a pas de variables globales écrasées à chaque nouvelle année.
5. **Transparence de l'interface (WYSIWYG) :** Le taux ou le paramètre affiché à l'écran DOIT être exactement celui appliqué dans le moteur. (Règle issue du constat que l'ancienne app affichait un taux mais en utilisait un autre).

---

## 3. Architecture et Organisation du Code

L'application est structurée pour séparer totalement la logique métier (le moteur) de l'interface graphique (Flutter).

```
lib/
├── main.dart                    # Point d'entrée, initialisation locale, thème
│
├── calculators/                 # 🧠 MOTEUR DE CALCUL (Pure Dart, sans Flutter)
│   ├── calcul_salaire.dart      # Orchestration centrale (Brut→Net et Net→Brut)
│   ├── parametres_paie.dart     # Référentiel daté (taux, bornes, indices)
│   ├── impots.dart              # Logique de retenue fiscale
│   ├── bareme_impot.dart        # Grilles par millésimes
│   ├── fiche_retenue.dart       # Modes de fiches et abattements
│   └── cls_maths.dart           # Outils d'arrondis réglementaires
│
├── models/                      # Modèles de données
│   └── salaire.dart             # Entrées utilisateurs et Résultats (avec lignes de décompte)
│
├── services/                    # Services transverses
│   ├── pdf_simulation_service.dart # Génération PDF (package: pdf et printing)
│   └── preferences_langue.dart  # Stockage local (package: shared_preferences)
│
├── views/                       # 📱 INTERFACE UTILISATEUR (Flutter)
│   ├── home_page.dart           # Navigation principale
│   ├── brut_net_page.dart       # Formulaire de saisie Brut→Net
│   └── resultat_page.dart       # Écran de restitution des données calculées
│
└── l10n/                        # Fichiers de localisation (ARB) - 10 langues
```

**Règle d'or architecturale :** Le dossier `calculators/` ne doit **jamais** importer `package:flutter`. C'est du code Dart pur, ultra-testable, qui pourrait être extrait dans un package indépendant ou exécuté sur un serveur backend.

---

## 4. Le Moteur de Calcul (Core Engine)

Le flux de calcul Brut → Net s'effectue en 13 étapes déterministes (voir `PAYROLL_ENGINE.md` pour le détail) :

1. **Validation :** Rejet des saisies incohérentes.
2. **Période réglementaire :** Détermination du référentiel applicable selon la date.
3. **Décomposition :** Séparation des composants (base, avantages, etc.).
4. **Assiettes :** Ventilation sur la matrice CCSS (42 cellules).
5. **Cotisations Salariales :** Santé, pension.
6. **Cotisations Patronales :** Accident (avec bonus-malus), mutualité, santé au travail.
7. **Dépendance :** Application de l'abattement spécifique.
8. **Semi-net.**
9. **Abattements :** Application des déductions (ex: AMVP).
10. **Base imposable :** Arrondi au multiple inférieur de 5 €.
11. **Retenue fiscale :** Arrondi au multiple inférieur de 0,10 €.
12. **Crédits d'impôt :** Application des crédits (CIS, CI-CO2, CISSM, CIC) avec arrondi au cent supérieur.
13. **Net & Coût employeur.**

### Le calcul Net → Brut
Il n'existe pas de moteur mathématique inversé. Pour trouver le Brut à partir d'un Net, le moteur réalise une **dichotomie au centime près** en appelant le calcul Brut → Net en boucle. Cela garantit mathématiquement qu'il n'y aura jamais de désaccord entre les deux flux.

---

## 5. Processus de Reprise (Onboarding)

### Installation
Prérequis : Flutter (SDK `^3.10.1`), Xcode (macOS/iOS), Android Studio.

```bash
git clone https://github.com/Soufianeerd/iApsalFlutter.git
cd iApsalFlutter
flutter pub get
```

### Le filet de sécurité (Tests)
Avant toute modification de code, exécutez la suite de tests (622 tests).
```bash
flutter test
```
Si les tests échouent, le problème vient de votre environnement ou d'un défaut non encore géré. Ne modifiez pas le code métier sans avoir un environnement où tous les tests passent. Les tests intègrent plus de 1300 points de contrôle issus de l'ACD (Administration des Contributions Directes).

### Scripts de validation
Le projet utilise un script de validation globale strict avant chaque livraison :
```bash
./scripts/final_validation.sh
```

---

## 6. Maintenance Réglementaire

Le projet est conçu pour être maintenu chaque année sans modifier la logique profonde.

- **Nouveau taux ou nouvelle année CCSS :**
  - Trouver les chiffres sur la page "Paramètres sociaux" du CCSS.
  - Ajouter une entrée en tête de `_table` dans `ReferentielParametres` (dans `parametres_paie.dart`), en veillant à bien fermer la date (`dateFin`) de la période précédente.
  - **Important :** Mettre à jour la matrice dans `parametres_ccss_test.dart` manuellement (double transcription) pour valider l'exactitude.
- **Nouveau barème fiscal :**
  - Ajouter le barème dans `bareme_impot.dart`.
- **Nouveau crédit d'impôt :**
  - Créer une classe référentielle datée, définir ses bornes de validité temporelles, sa force juridique (promulguée ou projet de loi), et la connecter dans l'orchestrateur.

---

## 7. Défauts Corrigés (Migration Swift → Flutter)

La migration n'a pas été une simple copie. Trente-deux (32) bugs historiques de l'application Swift ont été corrigés. Exemples majeurs :
- **Décalage de la mutualité :** Les classes de mutualité patronale étaient décalées (la classe 1 payait le taux de la 2, et la 4 ne payait rien du tout).
- **Bonus/Malus ignoré :** Le sélecteur à l'écran n'avait aucun impact sur le moteur.
- **Crédits d'impôts versés à tort :** Le Crédit d'Impôt Conjoncturel (CIC) était versé en continu sur des périodes non légales.
- **Taux obsolètes :** Certains taux patronaux n'avaient pas été mis à jour dans le code Swift depuis 2019.

Voir le fichier `MIGRATION_FIXES.md` pour le registre complet des anomalies (et pourquoi la version Flutter calcule "plus juste" que l'ancienne app).

---

## 8. Publication et Blocages Restants

Le code est **prêt pour la production** (`READY_WITH_EXTERNAL_BLOCKERS`). Les seuls éléments bloquants restants sont d'ordre administratif :

1. **Application ID :** L'ID actuel est `com.example.iapsal_flutter` (rejeté par les stores). Doit être modifié (ex: `lu.entreprise.iapsal`).
2. **Signature Android :** Nécessite la création d'un fichier `key.properties` et d'un Keystore de production (à ne surtout pas versionner sur Git).
3. **Comptes développeurs :** Apple Developer Program et Google Play Console à connecter.

---

## 9. Limitations Connues et Futures Évolutions

- **CIM (Crédit d'Impôt Monoparental) :** Le bouton existe, mais le calcul n'est pas fait (il dépend de revenus annuels et d'allocations non saisies). Évolution recommandée : ajouter un champ de saisie manuel pour le montant.
- **PDF Chinois :** Le rendu PDF est blanc car la police CJK (16Mo) n'a pas été incluse pour des raisons de poids.
- **Traductions :** 6 langues sur 10 nécessitent la relecture par un locuteur natif (générées automatiquement pour le moment).
- **Cas complexes refusés :** Les travailleurs frontaliers avec ventilation fiscale, le secteur public, et les entrées/sorties en cours de mois sont intentionnellement bloqués par le validateur pour éviter de fournir des calculs approximatifs. (Détails dans `KNOWN_LIMITATIONS.md`).

---

## 10. Index de la Documentation Complémentaire

Toute la documentation se trouve dans le dossier `/docs` :

| Fichier | Description |
|---|---|
| [`ONBOARDING.md`](ONBOARDING.md) | Guide rapide pour être opérationnel en une demi-journée. |
| [`PAYROLL_ENGINE.md`](PAYROLL_ENGINE.md) | Explication détaillée, mathématique et sourcée des 13 étapes du moteur. |
| [`PROJECT_MANAGER_HANDOFF.md`](PROJECT_MANAGER_HANDOFF.md) | Bilan non-technique, état des lieux de la migration et des risques. |
| [`MIGRATION_FIXES.md`](MIGRATION_FIXES.md) | Registre des 32 anomalies trouvées dans l'ancien code Swift et corrigées. |
| [`REGULATORY_COMPLIANCE_MATRIX.md`](REGULATORY_COMPLIANCE_MATRIX.md) | La matrice des règles, leurs sources légales et statuts. |
| [`TESTING_STRATEGY.md`](TESTING_STRATEGY.md) | Stratégie des tests (oracles officiels de l'ACD). |
| [`UI_TO_ENGINE_TRACEABILITY.md`](UI_TO_ENGINE_TRACEABILITY.md) | Cartographie reliant chaque bouton UI à son impact dans le moteur. |
| [`PLATFORM_SUPPORT_MATRIX.md`](PLATFORM_SUPPORT_MATRIX.md) | État de compilation (Android, Web, iOS, macOS, etc.). |
| [`CALCULATION_PARITY_MATRIX.md`](CALCULATION_PARITY_MATRIX.md) | Matrice de parité des calculs entre Swift, Flutter et officiel. |
| [`KNOWN_LIMITATIONS.md`](KNOWN_LIMITATIONS.md) | Liste exhaustive des cas non gérés et pourquoi ils sont bloqués. |
| [`RELEASE_READINESS.md`](RELEASE_READINESS.md) | Check-list avant publication sur les stores (App Store / Play Store). |

**Note Finale :** Les erreurs trouvées dans le passé étaient toutes silencieuses. Ce projet a été reconstruit pour **hurler** en cas d'erreur ou d'incohérence, et pour refuser de deviner des montants légaux. Conservez cette exigence !
