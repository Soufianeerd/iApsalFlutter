# iApsal

Simulateur de paie luxembourgeois. Calcule le salaire net à partir du brut, le
brut à partir du net, et détaille les cotisations salariales, la fiscalité et
le coût employeur selon les paramètres officiels datés.

---

## Sommaire

- [Présentation](#présentation)
- [Objectifs de la migration](#objectifs-de-la-migration)
- [Fonctionnalités](#fonctionnalités)
- [Stack technique](#stack-technique)
- [Architecture](#architecture)
- [Moteur de calcul](#moteur-de-calcul)
- [Flux Brut → Net](#flux-brut--net)
- [Flux Net → Brut](#flux-net--brut)
- [Référentiels réglementaires](#référentiels-réglementaires)
- [Sources officielles](#sources-officielles)
- [Modes du moteur](#modes-du-moteur)
- [Cross-platform](#cross-platform)
- [Installation](#installation)
- [Lancement](#lancement)
- [Tests](#tests)
- [Compilations](#compilations)
- [PDF et polices](#pdf-et-polices)
- [Structure des fichiers](#structure-des-fichiers)
- [Procédures de maintenance](#procédures-de-maintenance)
- [Sécurité](#sécurité)
- [Publication](#publication)
- [Limitations connues](#limitations-connues)
- [Documentation complémentaire](#documentation-complémentaire)
- [Historique de migration](#historique-de-migration)

---

## Présentation

### Le produit

iApsal est un **simulateur professionnel**, pas un logiciel de paie. Il répond
à une question précise : pour un brut donné, un mois donné et une situation
donnée, que reste-t-il au salarié et combien coûte-t-il à l'employeur ?

Il ne gère ni les salariés, ni les bulletins, ni les déclarations. Ce
périmètre est délibéré et se retrouve dans les
[limitations connues](docs/KNOWN_LIMITATIONS.md).

### L'origine

L'application existait en **Swift, pour iOS uniquement**. Un langage, un
système, une équipe capable d'y toucher. La logique de calcul y était répartie
entre un fichier de 800 lignes et les contrôleurs d'écran, avec des constantes
réglementaires codées en dur par année.

### La migration

Le projet a été porté sur **Dart / Flutter** : une base de code unique,
plusieurs plateformes cibles, un moteur de calcul centralisé, des paramètres
réglementaires versionnés par date, et une couverture de tests confrontée à
des exemples chiffrés publiés par les administrations luxembourgeoises.

---

## Objectifs de la migration

| Objectif | Résultat |
|---|---|
| Sortir d'une cible unique | Android et Web produits ; quatre autres cibles configurées |
| Base de code unique | un seul moteur, partagé par les deux sens de calcul |
| Maintenabilité | calculs isolés de l'interface, paramètres en référentiel daté |
| Tests automatisés | suite complète, adossée à des oracles officiels |
| Conformité réglementaire | chaque règle porte sa source et son statut juridique |

La migration n'a pas été une transposition. Reprendre les calculs ligne à
ligne a mis au jour des anomalies que l'application iOS porte toujours —
elles sont recensées dans [`MIGRATION_FIXES.md`](docs/MIGRATION_FIXES.md).

---

## Fonctionnalités

Seul ce qui est **réellement implémenté** figure ici.

### Calcul

- **Brut → Net** : cotisations salariales, fiscalité, crédits d'impôt, net.
- **Net → Brut** : recherche du brut produisant un net donné, par le même
  moteur, au centime.
- Avantages en nature, avec assiettes différenciées selon la matrice CCSS.
- Déductions portées par la fiche de retenue.
- Classes d'impôt 1, 1a et 2.
- Taux d'imposition manuel, en substitution du barème.
- Temps plein et temps partiel, avec proratisation du minimum cotisable.

### Cotisations sociales

- Maladie — soins de santé, part salariale et part patronale.
- Maladie — prestations en espèces.
- Assurance pension.
- Assurance dépendance, avec abattement mensuel.
- Assurance accident, taux de base **multiplié par le facteur bonus-malus**.
- Mutualité des employeurs, quatre classes, plus le régime du nouvel affilié.
- Santé au travail, selon assujettissement.
- Sept assiettes indépendantes, construites depuis la matrice officielle
  élément × branche du CCSS.
- Minimum et maximum cotisables.

### Fiscalité

- Barèmes de retenue datés, millésimes 2017 à 2026.
- Arrondis réglementaires : base au multiple inférieur de 5 €, retenue au
  multiple inférieur de 0,10 €, crédits au cent supérieur.
- **CIS** — crédit d'impôt salarié.
- **CI-CO2** — depuis 2024.
- **CISSM** — crédit d'impôt salaire social minimum, avec brut mensuel fictif.
- **CIE** — crédit d'impôt énergie, juillet-décembre 2022 et janvier-mars 2023.
- **CIC** — crédit d'impôt conjoncturel, deux dispositifs distincts et datés.
- **AMVP** — abattement de maintien dans la vie professionnelle, depuis 2026.
- Annualisation CIS / CI-CO2 sur rémunération annuelle présumée.
- Retenue en l'absence de fiche : barème de la classe 1, plancher de 33 %.
- Rémunérations non périodiques : barème séparé, daté.

### Produit

- Historique des simulations, stocké localement.
- Export PDF de la simulation.
- Dix langues, sélection automatique ou manuelle.
- Partage du document généré.
- Avertissements explicites lorsqu'une règle appliquée n'est pas promulguée.

---

## Stack technique

| Élément | Choix |
|---|---|
| Langage | Dart, SDK `^3.10.1` |
| Framework | Flutter |
| PDF | `pdf` + `printing` |
| Stockage local | `shared_preferences` |
| Localisation | `flutter_localizations` + `intl`, fichiers ARB |
| Liens externes | `url_launcher` |
| Aperçu multi-appareils | `device_preview`, **hors release uniquement** |
| Tests | `flutter_test` |

Aucune dépendance réseau. L'application fonctionne entièrement hors ligne.

---

## Architecture

```
lib/
├── main.dart                    point d'entrée, localisation, thème
│
├── calculators/                 MOTEUR — aucune dépendance à Flutter
│   ├── calcul_salaire.dart          orchestration Brut→Net et Net→Brut
│   ├── parametres_paie.dart         référentiel daté des taux et bornes
│   ├── composants_remuneration.dart matrice CCSS élément × branche
│   ├── impots.dart                  retenue d'impôt
│   ├── bareme_impot.dart            barèmes par millésime
│   ├── credit_impot_conjoncturel.dart  CIC 2023 et CIC 2026, datés
│   ├── annualisation_credits.dart   CIS / CI-CO2 annualisés
│   ├── fiche_retenue.dart           modes de fiche, AMVP, absence de fiche
│   ├── remuneration_non_periodique.dart
│   ├── validation_entrees.dart      refus explicite des saisies invalides
│   └── cls_maths.dart               arrondis réglementaires
│
├── models/
│   └── salaire.dart             entrées, résultats, lignes, sérialisation
│
├── services/
│   ├── pdf_simulation_service.dart
│   ├── preferences_langue.dart
│   └── horloge.dart             date injectable, pour des tests déterministes
│
├── views/                       INTERFACE — ne calcule rien
│   ├── home_page.dart           navigation
│   ├── brut_net_page.dart       saisie Brut → Net
│   ├── net_brut_page.dart       saisie Net → Brut
│   ├── resultat_page.dart       décompte détaillé
│   ├── historique_page.dart
│   ├── infos_page.dart
│   ├── langue_page.dart
│   └── apropos_page.dart
│
└── l10n/                        dix langues, fichiers ARB + générés
```

**Règle d'architecture :** `calculators/` n'importe rien de Flutter. Le moteur
est du Dart pur, testable sans harnais graphique, et réutilisable hors de
l'application.

---

## Moteur de calcul

| Composant | Rôle |
|---|---|
| `ReferentielParametres` | onze périodes datées, 2022 → 2026 : taux, indice, SSM, bornes |
| `ComposantsRemuneration` | décompose la rémunération et construit sept assiettes distinctes |
| `MatriceAssiettesCcss` | 42 cellules officielles : quel élément entre dans quelle branche |
| `CalculSalaire` | orchestration ; seule classe qui écrit un résultat |
| `Impots` + `BaremeImpot` | retenue selon la classe et le millésime |
| `ReferentielCic` / `BaremeCic` | crédit conjoncturel, fenêtres et barèmes |
| `MoteurAnnualisationCredits` | rémunération annuelle présumée, régularisation |
| `AbattementsFiscaux` | point d'entrée unique des abattements, AMVP compris |
| `RetenueSansFiche` | barème classe 1, plancher de 33 % |
| `ValidationEntrees` | refuse une saisie invalide plutôt que de la corriger |
| `ClsMaths` | arrondis réglementaires, en arithmétique entière |

Le détail étape par étape, avec le point d'intervention de chaque arrondi et
sa source, est dans [`PAYROLL_ENGINE.md`](docs/PAYROLL_ENGINE.md).

---

## Flux Brut → Net

```mermaid
flowchart TD
    A[Saisie : brut, date, situation] --> B{Validation}
    B -->|refus| B2[Messages explicites, aucun calcul]
    B -->|accepté| C[Période réglementaire par date]
    C --> D[Décomposition de la rémunération]
    D --> E[Sept assiettes selon la matrice CCSS]
    E --> F[Minimum et maximum cotisables]
    F --> G[Cotisations salariales]
    F --> H[Cotisations patronales]
    G --> I[Rémunération semi-nette]
    I --> J[Abattements : fiche, exemptions, AMVP]
    J --> K[Base imposable, multiple inférieur de 5 €]
    K --> L[Retenue, multiple inférieur de 0,10 €]
    L --> M[Crédits : CIS, CI-CO2, CISSM, CIC]
    E --> N[Dépendance sur assiette abattue]
    M --> O[Net]
    N --> O
    H --> P[Coût employeur]
```

## Flux Net → Brut

```mermaid
flowchart TD
    A[Net recherché] --> B{Strictement positif ?}
    B -->|non| B2[Refus explicite]
    B -->|oui| C[Encadrement par doublement]
    C --> D{Borne haute atteint la cible ?}
    D -->|non| D2[Hors domaine atteignable]
    D -->|oui| E[Dichotomie au centime]
    E --> F[Comparaison des deux candidats voisins]
    F --> G[Brut dont le net est le plus proche]
    G --> H[Recalcul Brut → Net de vérification]
    H --> I[Résultat + écart mesuré]
```

**Un seul barème.** Net → Brut n'a pas de moteur propre : il appelle
`grossToNet` en boucle. Toute correction du calcul Brut → Net se répercute
mécaniquement, et un désaccord entre les deux sens est impossible par
construction.

---

## Référentiels réglementaires

Les paramètres ne sont pas des constantes globales. Ils sont **portés par des
périodes datées**, et la période est choisie par la date de paie :

```dart
final p = ReferentielParametres.pourDate(DateTime(2026, 6, 1));
// -> indice 992,24 · SSM 2 771,33 · plafond 13 856,63 · pension 8,50 %
```

Onze périodes couvrent 2022 à 2026. Une date hors couverture retourne `null` :
aucun repli silencieux sur des valeurs approchantes.

Le même principe vaut pour les dispositifs temporaires. `ReferentielCic` porte
ses propres fenêtres de validité, indépendantes des périodes de paie — un
crédit voté pour sept mois ne se modélise pas par un drapeau attaché à une
grille de taux.

---

## Sources officielles

Par ordre de priorité, et c'est cet ordre qui tranche tout désaccord :

```
1. Loi ou règlement luxembourgeois en vigueur
2. Publication officielle ACD / CCSS
3. Exemple chiffré officiel
4. Comportement de l'application Apsal
5. Application Swift historique
```

| Organisme | Usage |
|---|---|
| [CCSS](https://ccss.public.lu) | taux de cotisation, indice, SSM, bornes, matrice des assiettes |
| [ACD](https://impotsdirects.public.lu) | barèmes de retenue, crédits d'impôt, circulaires, exemples chiffrés |
| [Legilux](https://legilux.public.lu) | textes promulgués, Mémorial |
| [Guichet.lu](https://guichet.public.lu) | règles administratives |
| [Chambre des Députés](https://chd.lu) | **statut des projets uniquement**, jamais comme source de règle |

Aucun blog, aucun simulateur privé n'est utilisé comme source.

Le détail — quelle règle, quel texte, quel statut — est dans
[`REGULATORY_COMPLIANCE_MATRIX.md`](docs/REGULATORY_COMPLIANCE_MATRIX.md).

---

## Modes du moteur

Une application de paie ne peut pas traiter de la même façon un texte
promulgué et un texte en discussion.

| Mode | Comportement |
|---|---|
| `ModeMoteur.legal` | n'applique que les dispositions promulguées, et **explique** chaque écart |
| `ModeMoteur.apsal` | applique aussi les projets, avec un avertissement visible à l'écran et sur le PDF |

Le défaut est `apsal`, pour ne pas modifier les résultats déjà livrés. C'est
une décision de responsabilité, pas un choix technique — elle est portée au
[dossier de transmission](docs/PROJECT_MANAGER_HANDOFF.md).

Concrètement, en août 2026, le mode ne déplace qu'une chose : le crédit
conjoncturel du projet n° 8775.

---

## Cross-platform

**Ce que Flutter sait cibler et ce qu'iApsal a réellement produit sont deux
choses différentes.** Le tableau ne dit que la seconde.

État **mesuré** le 13 août 2026 (`scripts/final_validation.sh`).

| Plateforme | Projet configuré | Compilé | Artefact | Statut |
|---|---|---|---|---|
| Android — AAB | oui | **oui** | 46,0 Mo | signature de production à fournir |
| Android — APK | oui | **oui** | 57,8 Mo | — |
| Web | oui | **oui** | `build/web` | prêt |
| macOS | oui | non | — | Xcode incomplet |
| iOS | oui | non tenté | — | Xcode, CocoaPods et compte Apple requis |
| Windows | oui | non tenté | — | machine Windows requise |
| Linux | oui | non tenté | — | machine Linux requise |

Détail et conditions de déblocage :
[`PLATFORM_SUPPORT_MATRIX.md`](docs/PLATFORM_SUPPORT_MATRIX.md).

---

## Installation

### Prérequis

- Flutter, canal stable, avec Dart `^3.10.1`
- Android Studio ou le SDK Android pour la cible Android
- Xcode complet et CocoaPods pour iOS et macOS
- Un navigateur pour la cible Web

```bash
git clone https://github.com/Soufianeerd/iApsalFlutter.git
cd iApsalFlutter
flutter pub get
flutter doctor -v
```

## Lancement

```bash
flutter run                     # appareil par défaut
flutter run -d chrome           # web
flutter run -d macos            # macOS
flutter run --release           # sans l'aperçu multi-appareils
```

## Tests

```bash
flutter test                                        # tout
flutter test test/parametres_ccss_test.dart         # un fichier
flutter test --coverage                             # avec couverture
flutter test --name 'MUTU_REG'                      # un groupe
```

### Familles de tests

| Fichier | Objet |
|---|---|
| `conformite_legale_test.dart` | conformité générale, oracles officiels, groupes A → AD |
| `parametres_ccss_test.dart` | transcription indépendante de la table CCSS |
| `cic_temporel_test.dart` | fenêtres du CIC et barèmes 2023 / 2026 |
| `regressions_swift_test.dart` | défauts iOS corrigés, verrouillés |
| `composants_remuneration_test.dart` | matrice élément × branche |
| `annualisation_credits_test.dart` | circulaire 154*quater*, exemples reproduits |
| `fiche_retenue_test.dart` | modes de fiche, AMVP, absence de fiche |
| `remuneration_non_periodique_test.dart` | barème non périodique |
| `pdf_test.dart` | génération, polices, langues |
| `langue_test.dart` | sélection et persistance de la langue |
| `widgets_test.dart` | présence et comportement des contrôles |

La stratégie et la liste des oracles :
[`TESTING_STRATEGY.md`](docs/TESTING_STRATEGY.md).

## Compilations

```bash
flutter build appbundle --release     # Google Play
flutter build apk --release
flutter build web --release
flutter build macos --release
flutter build ipa --release           # Xcode complet + compte Apple requis
```

Validation complète en une commande :

```bash
./scripts/final_validation.sh
```

Le script sépare la validation du code — bloquante — des compilations et des
contrôles de signature, qui ne le sont pas : ne pas disposer de Xcode n'est
pas un défaut du code.

---

## PDF et polices

Le moteur PDF n'embarque par défaut aucune police couvrant le cyrillique,
l'arabe ou les idéogrammes. Un document généré dans ces langues se crée sans
erreur, et sort vide de glyphes — un échec silencieux.

| Langue | Police | État |
|---|---|---|
| fr, en, de, es, it, pt, lb | Helvetica intégrée | lisible |
| ru | Noto Sans | lisible |
| ar | Noto Sans Arabic + Noto Sans en repli | lisible |
| zh | — | **non lisible**, voir les limitations |

L'arabe exige une chaîne de repli : la police arabe ne contient aucun
caractère latin, et les chiffres et unités du document en utilisent.

Polices dans `assets/fonts/`, licence SIL Open Font, `OFL.txt` inclus.

---

## Structure des fichiers

| Dossier | Contenu |
|---|---|
| `lib/` | code de l'application |
| `test/` | tests automatisés |
| `docs/` | documentation technique et réglementaire |
| `scripts/` | validation de livraison |
| `assets/fonts/` | polices Noto pour le PDF |
| `android/`, `ios/`, `web/`, `macos/`, `windows/`, `linux/` | projets de plateforme |

---

## Procédures de maintenance

### Ajouter une année réglementaire

1. Relever les valeurs sur la page « Paramètres sociaux » du CCSS : taux,
   indice, SSM, minimum et maximum cotisables, pour **chaque échéance** de
   l'année — il y en a souvent plusieurs.
2. Ajouter une entrée `ParametresPaie` en tête de `_table`, la plus récente
   d'abord, et borner `dateFin` de l'entrée précédente.
3. Ajouter la ligne correspondante dans `tableTauxCcss` et l'échéance dans
   `tableEcheancesCcss` de `test/parametres_ccss_test.dart`. **Cette seconde
   transcription est le contrôle** : ne pas la copier depuis le référentiel.
4. Mettre à jour le compte attendu dans `CC2z`.
5. Ajouter le barème fiscal du millésime si l'ACD en publie un nouveau.
6. `flutter test`.

### Modifier un taux

Ne jamais modifier une valeur parce qu'elle surprend. Le taux de mutualité de
la classe 1 est passé de 0,72 % en 2023 à 0,01 % en 2024 puis 0,07 % en
2025 : ces valeurs sont publiées.

1. Vérifier sur la source officielle.
2. Modifier `ReferentielParametres` **et** la transcription du test.
3. Si les deux divergent, l'une des deux lectures est fausse — la trancher
   avant de continuer.

### Ajouter une langue

1. Créer `lib/l10n/app_XX.arb` à partir de `app_fr.arb`.
2. `flutter gen-l10n`.
3. Déclarer la locale dans `main.dart`.
4. Vérifier la couverture des glyphes : si l'écriture sort du latin, ajouter
   une police dans `assets/fonts/` et l'inscrire dans `famillesPourLangue`.
5. Ajouter un cas dans `pdf_test.dart`. Un PDF qui se génère n'est pas un PDF
   lisible : le test doit contrôler les glyphes, pas l'existence du fichier.

### Ajouter une règle fiscale

1. Établir ses **bornes de validité** avant sa formule.
2. Créer un référentiel daté sur le modèle de `ReferentielCic`.
3. Qualifier sa force juridique. Un projet non promulgué se déclare `projet`
   et n'est appliqué qu'en mode `apsal`, avec avertissement.
4. Renseigner `source` assez précisément pour qu'un juriste retrouve le texte.
5. Écrire la matrice temporelle avant le barème.
6. Inscrire la règle dans
   [`REGULATORY_COMPLIANCE_MATRIX.md`](docs/REGULATORY_COMPLIANCE_MATRIX.md).

### Ajouter un oracle officiel

Un oracle est un exemple chiffré publié par une administration. C'est la
preuve la plus forte disponible.

1. Transcrire l'énoncé complet en commentaire, avec sa référence et sa date.
2. Écrire l'attendu **en arithmétique entière**, jamais sous forme
   d'expression en `double` : plusieurs oracles se sont révélés faux dans ce
   projet pour cette seule raison.
3. Placer le test dans le fichier du domaine concerné.

---

## Sécurité

- Aucun secret dans le dépôt. Le keystore Android et `android/key.properties`
  doivent rester hors versionnement.
- Aucune donnée transmise à un service tiers. L'application ne fait aucun
  appel réseau.
- Les simulations sont stockées **localement**, via `shared_preferences`.
- Aucune donnée personnelle n'est collectée : le simulateur ne demande ni
  identité, ni employeur, ni numéro de sécurité sociale.

La phase 3 de `scripts/final_validation.sh` recherche les secrets versionnés
et vérifie que `key.properties` est bien ignoré.

À fournir en environnement de production : keystore Android, mot de passe du
keystore, compte Apple Developer, identifiant d'application définitif.

---

## Publication

### Android

Deux points bloquent aujourd'hui :

- `applicationId` vaut `com.example.iapsal_flutter` — Google Play refuse tout
  `com.example.*` ;
- la configuration release utilise les clés de debug.

Google Play attend un `.aab`, pas un `.apk`.

### iOS

Compte Apple Developer, Bundle Identifier enregistré dans App Store Connect,
Xcode complet et CocoaPods.

---

## Limitations connues

Voir [`KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md). En résumé : PDF
chinois, entrée ou sortie en cours de mois, rémunérations non périodiques dans
le flux principal, frontaliers avec ventilation fiscale, secteur public,
employeurs multiples.

Ces cas sont **refusés explicitement** par la validation plutôt que calculés
approximativement.

---

## Documentation complémentaire

| Document | Objet |
|---|---|
| [`PROJECT_MANAGER_HANDOFF.md`](docs/PROJECT_MANAGER_HANDOFF.md) | dossier de transmission, lisible sans connaissance du code |
| [`MIGRATION_SWIFT_TO_FLUTTER.md`](docs/MIGRATION_SWIFT_TO_FLUTTER.md) | ce qui a été migré, refactorisé, corrigé, volontairement écarté |
| [`MIGRATION_FIXES.md`](docs/MIGRATION_FIXES.md) | registre des anomalies, avec preuve et correction |
| [`LEGACY_CONSTANTS_AUDIT.md`](docs/LEGACY_CONSTANTS_AUDIT.md) | constantes Swift confrontées aux valeurs publiées |
| [`SWIFT_FUNCTION_MIGRATION_MAP.md`](docs/SWIFT_FUNCTION_MIGRATION_MAP.md) | correspondance fonction par fonction |
| [`CALCULATION_PARITY_MATRIX.md`](docs/CALCULATION_PARITY_MATRIX.md) | Swift / Apsal / Flutter / officiel, cas par cas |
| [`PAYROLL_ENGINE.md`](docs/PAYROLL_ENGINE.md) | le moteur étape par étape, arrondis compris |
| [`TAX_CREDITS_TIMELINE.md`](docs/TAX_CREDITS_TIMELINE.md) | chronologie des crédits d'impôt |
| [`REGULATORY_COMPLIANCE_MATRIX.md`](docs/REGULATORY_COMPLIANCE_MATRIX.md) | chaque règle, sa source, son statut, ses tests |
| [`UI_TO_ENGINE_TRACEABILITY.md`](docs/UI_TO_ENGINE_TRACEABILITY.md) | chaque champ affiché jusqu'à son effet |
| [`TESTING_STRATEGY.md`](docs/TESTING_STRATEGY.md) | stratégie de test et oracles |
| [`PLATFORM_SUPPORT_MATRIX.md`](docs/PLATFORM_SUPPORT_MATRIX.md) | état réel par plateforme |
| [`KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md) | limites assumées |
| [`RELEASE_READINESS.md`](docs/RELEASE_READINESS.md) | ce qui reste avant publication |
| [`open-questions.md`](docs/open-questions.md) | points non résolus |

---

## Historique de migration

| Avant — Swift / iOS | Après — Dart / Flutter |
|---|---|
| iOS uniquement | Android et Web produits, quatre cibles configurées |
| Constantes codées en dur par année | onze périodes datées, 2022 → 2026 |
| Calcul mêlé aux contrôleurs d'écran | moteur isolé, sans dépendance graphique |
| Aucun test automatisé connu | suite complète, adossée à des oracles officiels |
| Sélecteur de mois limité à quatre mois | douze mois |
| PDF illisible en russe et en arabe | neuf langues sur dix lisibles |
| Crédit non promulgué versé en silence | signalé à l'écran et sur le PDF |
| Parts salariales et patronales mêlées | séparées, avec coût employeur |
| Menu bonus-malus sans effet | facteur réellement appliqué |
| Classes de mutualité décalées d'un rang | indexation directe, classe 4 comprise |
| Champs de saisie sans effet | supprimés ou branchés, tous tracés |
