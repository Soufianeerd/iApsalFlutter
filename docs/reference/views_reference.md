# Dictionnaire du Code : L'Interface Utilisateur (`lib/views/`)

Le dossier `lib/views/` contient l'interface utilisateur (UI) écrite en Flutter.
**Règle d'or de l'architecture :** Les vues ne font **aucun calcul métier**. Elles se contentent de récolter les saisies, de construire l'objet `Salaire`, d'appeler le moteur dans `lib/calculators/`, et d'afficher le résultat.

## Philosophie des Vues

1.  **WYSIWYG** (What You See Is What You Get) : Si l'utilisateur choisit la classe de mutualité 2 et un facteur d'accident de 1.10, ce sont *exactement* ces valeurs qui sont envoyées au moteur. Il n'y a pas de correction en arrière-plan.
2.  **Date Pilotante** : Les écrans demandent de choisir un **Mois** et une **Année**. La date générée (`DateTime(annee, mois, 1)`) détermine quel référentiel réglementaire sera appliqué par le moteur.
3.  **Localisation** : Les vues utilisent `AppLocalizations.of(context)` pour gérer les traductions. Aucune chaîne de caractères n'est écrite en dur (sauf exceptions techniques).

---

## Fichiers Principaux

### 1. `brut_net_page.dart` (Calcul Brut → Net)
C'est le formulaire principal de saisie.
*   **State Management** : Géré via un simple `StatefulWidget`. Tous les champs du formulaire modifient l'état local (`setState`).
*   **Contrôles** : L'écran gère les champs de texte avec des masques (ex: `173.00` heures par défaut).
*   **Cas spéciaux** : 
    *   **"Assimilé"** : Dans le sélecteur de classe d'impôt, l'option "Assimilé" active en réalité l'entrée manuelle du taux d'imposition (`swTxImpots = true`) et donne le focus au champ manuel.
    *   **Avertissements** : Si les entrées sont invalides (ex: Brut vide), une `AlertDialog` affiche l'erreur, bloquant l'appel au moteur.
*   **Soumission** : Le bouton "Calculer" instancie un modèle `Salaire`, l'envoie à `CalculSalaire().calculBrutNet()` et, en cas de succès, navigue vers `ResultatPage`.

### 2. `net_brut_page.dart` (Calcul Net → Brut)
Miroir de `brut_net_page.dart`, mais l'utilisateur y saisit un **Net cible**.
*   **Différence** : Le bouton de calcul appelle `CalculSalaire().rechercherBrutPourNet()`.
*   La vue est très similaire à la page Brut → Net.

### 3. `resultat_page.dart` (Restitution et Outils)
Cet écran affiche le décompte détaillé de la paie.
*   **Curseur de Simulation** : Un widget `Slider` en bas de page permet d'ajouter ou de retirer jusqu'à 5000 € au Brut et de recalculer en temps réel le nouveau Net, en appelant le moteur sans recharger la page.
*   **Sauvegarde** : Un bouton permet de nommer la simulation et de l'enregistrer dans `SharedPreferences` (JSON).
*   **Export PDF** : Un bouton permet de faire appel à `PdfSimulationService` pour générer un PDF partageable.
*   **Avertissements Légaux** : Si le moteur signale que le crédit calculé repose sur un texte non promulgué (ex: CIC 2026), un bandeau orange d'avertissement est injecté en haut de l'écran.

### 4. `historique_page.dart`
*   Lit le `SharedPreferences` pour afficher la liste des simulations sauvegardées.
*   Permet de recharger une ancienne simulation (la rouvre dans `ResultatPage`) ou de la supprimer.

### 5. `home_page.dart`
*   Point d'entrée de l'application. Affiche les boutons de navigation vers Brut→Net, Net→Brut et l'Historique.

### 6. `infos_page.dart` et `apropos_page.dart`
*   Écrans informatifs contenant les mentions légales et des informations réglementaires statiques.

### 7. `langue_page.dart`
*   Permet de forcer une langue parmi les 10 supportées, écrasant la locale du système. L'état est géré via `PreferencesLangue`.
