# Dictionnaire du Code : Le Moteur de Calcul (`lib/calculators/`)

Le dossier `lib/calculators/` contient le **cœur métier de l'application**. C'est un moteur écrit en pur Dart, sans aucune dépendance à Flutter ou à l'interface graphique. Il est responsable de l'ensemble des règles fiscales, mathématiques et réglementaires du simulateur.

## Architecture Générale du Moteur

Le moteur s'organise autour d'un principe central : **le temps est explicite**. Au lieu d'avoir des constantes écrasées chaque année, l'application fonctionne par référentiels datés.

L'orchestrateur principal est `CalculSalaire`, qui exécute le calcul en **13 étapes strictes**.

---

## Fichiers Principaux

### 1. `calcul_salaire.dart` (L'Orchestrateur)
C'est le fichier central. Il contient la classe `CalculSalaire` qui expose deux méthodes clés :
*   `calculBrutNet()` : Déroule les 13 étapes du calcul (validation, détermination de la période, décomposition, assiettes, cotisations, abattements, impôts, crédits, net et coût patronal).
*   `rechercherBrutPourNet()` : Moteur inverse (Net → Brut). **Il n'y a pas d'algorithme mathématique inverse**. La méthode utilise un encadrement par doublement suivi d'une dichotomie au centime, en appelant le calcul Brut → Net en boucle (jusqu'à `maxIterations = 200`). Cela garantit qu'il n'y aura jamais d'écart entre les deux flux.

> [!TIP]
> **Arrondis** : La classe est responsable de la constitution des lignes de résultat (`_construireLignes()`), en déléguant les arrondis réglementaires stricts à `ClsMaths`.

### 2. `parametres_paie.dart` (Le Référentiel Historisé)
Définit la classe `ParametresPaie` et le `ReferentielParametres`.
*   **Contenu** : Il contient les paramètres de sécurité sociale publiés par le CCSS (taux de maladie, pension, dépendance, accident, plafonds, indices).
*   **Comportement** : Les données sont stockées dans une liste statique `_table` triée de la plus récente à la plus ancienne. L'orchestrateur appelle `ReferentielParametres.pourDate(datePaie)` pour charger le référentiel exact. S'il n'y en a pas, il retourne `null`.

### 3. `cls_maths.dart` (Les Mathématiques Légales)
Contient la classe `ClsMaths` qui implémente **les règles d'arrondi réglementaires du Luxembourg**.
*   **Pourquoi ?** En paie, l'arrondi n'est pas qu'une question d'affichage. Le code utilise l'arithmétique entière (`* 1000` et `truncateToDouble()`) pour éviter les erreurs de représentation binaire des `double`.
*   **Règles appliquées** :
    *   Montant de cotisation : arrondi commercial au centime près.
    *   Base imposable : arrondi au multiple inférieur de 5 €.
    *   Retenue fiscale : arrondi au multiple inférieur de 0,10 €.
    *   Crédits d'impôt : arrondi au cent supérieur.

### 4. `validation_entrees.dart` (Le Garde-Fou)
Contient `ValidationEntrees`. Son rôle est de valider les inputs (ex: `Salaire`) **avant** tout calcul.
*   **Philosophie** : Si une valeur est invalide (ex: un mois incomplet, ou un temps partiel sans nombre d'heures), elle est **refusée explicitement** (avec un message) plutôt que corrigée silencieusement.

---

## Composants Fiscaux et Cotisations

### 5. `composants_remuneration.dart`
*   Gère la décomposition du salaire et construit les **sept assiettes** distinctes de cotisations basées sur la matrice officielle du CCSS (42 cellules).
*   Il garantit que les avantages en nature, rémunérations de base et autres primes ne sont soumis qu'aux branches de cotisation qui les concernent réellement.

### 6. `impots.dart` & `bareme_impot.dart`
*   **`impots.dart`** : Implémente la classe `Impots`, qui gère la sélection de la classe d'impôt (1, 1a, 2) et le calcul de la retenue.
*   **`bareme_impot.dart`** : Contient les barèmes marginaux par année. Ils vérifient des propriétés structurelles strictes de monotonie pour éviter les "trous" ou les "sauts" illégaux (garanti par `bareme_monotonie_test.dart`).

### 7. `fiche_retenue.dart`
Gère les modes de fiche (principale, additionnelle) et applique les abattements spécifiques, y compris le nouvel AMVP (Abattement de Maintien dans la Vie Professionnelle) actif depuis 2026.

### 8. `remuneration_non_periodique.dart`
Calcule les impôts sur les primes et 13e mois selon un barème séparé annuel, distinct de la paie mensuelle classique.

---

## Crédits d'Impôts Spécifiques (Dispositifs Temporaires)

Les crédits d'impôts au Luxembourg sont très changeants. Ils sont gérés par des fichiers dédiés et indépendants, portant leurs propres dates de validité.

### 9. `credit_impot_conjoncturel.dart` (CIC)
*   Modélise le CIC (qui dépend de projets de loi successifs, comme en 2023 et le projet 8775 de 2026).
*   Supporte la notion de `StatutDisposition` : si le texte est à l'état de `projet`, il n'est appliqué qu'en mode `apsal` (avec un avertissement affiché) et ignoré en mode `legal`.

### 10. `credit_impot_energie.dart` (CIE)
*   Gère le CIE, applicable uniquement sur deux fenêtres spécifiques (juillet-décembre 2022 et janvier-mars 2023).

### 11. `annualisation_credits.dart`
*   Gère la régularisation et l'annualisation du CIS (Crédit d'Impôt Salarié) et du CI-CO2 (depuis 2024), en estimant la rémunération annuelle présumée.

---
> [!NOTE]
> **Pourquoi le moteur ne fait-il pas appel à Flutter ?**
> La séparation pure garantit que la logique fiscale peut être testée unitairement avec une précision absolue, et qu'elle pourrait théoriquement être déployée sur un serveur (ex: Cloud Functions) sans transporter d'interface graphique.
