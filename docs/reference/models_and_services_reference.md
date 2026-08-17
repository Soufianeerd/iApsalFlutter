# Dictionnaire du Code : Modèles et Services (`lib/models/`, `lib/services/`)

## Modèles (`lib/models/`)

### 1. `salaire.dart`
C'est l'unique modèle du projet, mais il est central. La classe `Salaire` est le **seul objet d'état muté** lors du calcul. Elle sert à la fois d'entrée (inputs de l'utilisateur) et de sortie (résultats calculés et historique).

#### Champs d'entrée principaux :
*   `iAnnee`, `iMois`, `datePaie` : Déterminent le référentiel légal applicable.
*   `dHMC` : Heures Mensuelles de Contrat (ex: 173.0).
*   `dBrut` : Salaire Brut de base.
*   `iclasse`, `dTxImpot`, `swTxImpots` : Configuration fiscale.
*   `iMutualite`, `facteurBonusMalus`, `santeAuTravailApplicable` : Configuration patronale.
*   `typeTempsTravail`, `moisComplet`, `minimumCotisableApplicable` : Gestion des proratisations (ex: plancher du salaire minimum).

#### Champs de sortie principaux :
*   `dNet`, `dimposable`.
*   Toutes les cotisations salariales (`dCotisCMS`, `dCotisCME`, `dCotisCMP`, `dCotisDep`).
*   Toutes les cotisations patronales (`dCotisSoinsPatr`, `dCotisASACPatr`, etc.).
*   `dCoutTotPatr` (Coût Employeur).
*   `lignes` : Une liste d'objets `LigneCotisation` qui permet d'afficher le décompte ligne par ligne avec les taux exacts appliqués.

#### Sérialisation (Sauvegarde) :
*   `toJson()` / `fromJson()` : Permet d'enregistrer l'objet complet dans le stockage local (SharedPreferences).
*   **Migration** : La méthode `fromJson()` implémente une logique défensive pour supporter les sauvegardes de la version 1 de l'application (ex: migration de l'index de menu Bonus, gestion des types inattendus).

---

## Services (`lib/services/`)

Les services gèrent les interactions avec les API externes ou le système (système de fichiers, horloge, impression).

### 1. `pdf_simulation_service.dart`
Génère le document PDF récapitulatif d'une simulation.
*   **Moteur** : Utilise le package `pdf` (pour générer les octets en pur Dart) et `printing` (pour ouvrir la boîte de dialogue de partage de l'OS).
*   **Gestion des Polices (Très important)** : La police Helvetica par défaut du PDF ne gère que le latin (Latin-1). Le service télécharge à la volée des polices **Noto Sans** depuis les assets (`assets/fonts/`) pour pouvoir imprimer les PDF en Russe (Cyrillique) et en Arabe. Il gère même les *fallbacks* (ex: Arabe + Latin).
*   **Assainissement** : Une méthode `assainir()` remplace les caractères typographiques complexes (tirets cadratins, apostrophes courbes) qui font planter le rendu PDF de base.
*   **Synchronisation des tests** : L'injection des dépendances (ex: le thème) permet de tester la génération PDF dans la suite de tests sans invoquer l'interface graphique.

### 2. `preferences_langue.dart`
*   Encapsule l'appel à `SharedPreferences` pour sauvegarder et relire la langue choisie par l'utilisateur (code pays à deux lettres : `fr`, `en`, `de`, etc.).
*   Si aucune langue n'est sauvegardée, l'application se rabat sur la locale de l'OS (géré dans `main.dart`).

### 3. `horloge.dart`
*   Service minimaliste servant d'**Horloge Injectable**.
*   Au lieu d'utiliser `DateTime.now()` en dur dans les écrans (ce qui empêcherait de tester correctement l'application en changeant la date virtuellement), l'application utilise une fonction `Horloge`. Dans les tests unitaires, on peut ainsi figer le temps.
