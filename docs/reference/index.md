# 📚 iApsal — Dictionnaire Exhaustif du Code

Bienvenue dans le dictionnaire de code de l'application iApsal.
Cette documentation vient en complément du dossier de reprise développeur (`DEVELOPER_HANDOFF.md`) et du guide de prise en main (`ONBOARDING.md`). 

Son but est de documenter l'architecture et l'usage de **chaque fichier et de chaque dossier** du projet, afin que tout nouveau développeur puisse comprendre la cartographie du code sans avoir à ouvrir chaque fichier.

## Index de la Documentation

La documentation a été découpée par domaine technique pour correspondre à l'arborescence du projet Flutter :

1. [🧠 Moteur de Calcul (`lib/calculators/`)](calculators_reference.md)
   * Le cœur du métier (Pur Dart) : l'orchestrateur, le référentiel des taux, les règles mathématiques et fiscales, la gestion des crédits d'impôt.
2. [📱 Interface Utilisateur (`lib/views/`)](views_reference.md)
   * L'architecture de l'UI Flutter, la philosophie WYSIWYG, le state management, les formulaires et les pages de restitution.
3. [📦 Modèles et Services (`lib/models/`, `lib/services/`)](models_and_services_reference.md)
   * L'objet d'état unique `Salaire`, la génération de PDF (avec polices exotiques) et les outils d'infrastructure.
4. [🛡️ Les Tests (Oracles) (`test/`)](tests_reference.md)
   * La stratégie unique de tests du projet : Oracles administratifs, arithmétique entière, monotonie fiscale et double transcription.

---
> [!NOTE]
> Cette cartographie complète garantit qu'il n'y a plus de "magie" ou de "boîte noire" dans le projet iApsal. Chaque module est isolé et sourcé réglementairement.
