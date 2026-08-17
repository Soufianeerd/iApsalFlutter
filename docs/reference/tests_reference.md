# Dictionnaire du Code : Les Tests (`test/`)

Le dossier `test/` est sans doute la partie la plus critique du projet iApsal. La philosophie du projet est claire : le code n'a d'intérêt que s'il peut prouver qu'il est conforme à la loi luxembourgeoise. Il contient 622 tests.

## La Stratégie de Test

Contrairement à des tests unitaires classiques qui s'assurent que la fonction `A` appelle la fonction `B`, les tests d'iApsal sont des **Oracles**.
Le moteur de calcul n'est pas testé par rapport à lui-même, il est testé par rapport à des exemples chiffrés **publiés par les administrations luxembourgeoises (ACD, CCSS, Legilux)**.

### Règle d'or des tests (Arithmétique entière)
Pour éviter qu'un test ne réussisse par "coïncidence arithmétique", les attendus dans les tests sont souvent écrits avec des entiers multipliés (ex: `(277133 * 28) / 1000`) plutôt qu'en flottants (`2771.33 * 0.028`), car l'erreur de flottant masque les centimes perdus (voir `ONBOARDING.md`).

---

## Les Fichiers de Tests

### 1. `conformite_legale_test.dart`
C'est le fichier maître de la vérification légale.
*   **Que teste-t-il ?** Il teste la conformité générale du moteur face au calculateur officiel de l'ACD (Administration des Contributions Directes).
*   **Couverture** : Plus de 1300 points de contrôle. Il vérifie des dizaines de profils (Classe 1, 1a, 2), pour différents bruts, à travers différents millésimes.

### 2. `parametres_ccss_test.dart`
*   **Que teste-t-il ?** La "Double Transcription".
*   Il contient une seconde copie de la table CCSS, écrite de manière complètement indépendante du référentiel principal (`parametres_paie.dart`). Le test compare cette transcription avec le référentiel utilisé par le moteur. S'ils divergent, cela signifie qu'il y a eu une erreur humaine lors de la mise à jour des taux annuels. C'est le garde-fou absolu.

### 3. `bareme_monotonie_test.dart`
*   **Que teste-t-il ?** Les "Propriétés Structurelles".
*   Il ne compare l'impôt à aucun oracle. Il vérifie mathématiquement que la fonction d'impôt est monotone : l'impôt doit toujours être croissant si le salaire croît, il ne doit jamais sauter de plus que le taux marginal, et ne doit jamais dépasser 50%. Cela permet de détecter les "trous" dans le barème fiscal (ex: une tranche écrasée par erreur).

### 4. `regressions_swift_test.dart`
*   **Que teste-t-il ?** Les erreurs du passé.
*   Ce fichier verrouille les corrections apportées par rapport à l'ancienne application Swift (iOS). Par exemple, il contient un test vérifiant que la classe de Mutualité 4 n'a pas un taux de 0% (comme c'était le cas sur iOS).

### 5. `composants_remuneration_test.dart`
*   Vérifie que la matrice Élément × Branche (les 7 assiettes) ventile correctement les bruts et les avantages en nature.

### 6. Autres fichiers de crédits d'impôt
*   `cic_temporel_test.dart` : Vérifie que le CIC n'est versé que pendant ses fenêtres légales.
*   `credit_impot_energie_test.dart` : Vérifie le CIE.
*   `annualisation_credits_test.dart` : Reproduit au centime près les exemples de la Circulaire 154 *quater*.

### 7. Tests UI et Services
*   `pdf_test.dart` : Vérifie que la génération du PDF s'exécute correctement et que les polices Noto Sans couvrent bien le russe et l'arabe sans faire disparaître le latin.
*   `langue_test.dart` : Teste le changement de locale.
*   `widgets_test.dart` : Tests d'intégration et de présence des contrôles dans Flutter (vérifie que si on modifie une valeur à l'écran, elle est bien répercutée dans le moteur).
